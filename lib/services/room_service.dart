import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:math' as math;

import '../models/app_config.dart';
import '../models/chat_message.dart';
import '../models/equipped_id.dart';
import '../models/room_member.dart';
import '../models/room_model.dart';
import '../data/economy_catalog.dart';
import '../data/emoji_reactions.dart';
import '../models/user_profile.dart';
import 'phase2_service.dart';

class RoomJoinException implements Exception {
  const RoomJoinException(this.message, {this.kickedUntil, this.code = ''});

  final String message;
  final DateTime? kickedUntil;
  final String code;

  bool get isKickBlock => kickedUntil != null;

  /// Transient Firestore failure (contention / network blip), not a
  /// real join blocker: retrying in the background is safe and the
  /// user already inside the room must not see a join banner for it.
  bool get isTransient => RoomService.isTransientJoinCode(code);

  @override
  String toString() => message;
}

class RoomChatMutedException implements Exception {
  const RoomChatMutedException([
    this.message =
        'You are muted in this room chat. '
        'You cannot send messages until a moderator unmutes you.',
  ]);

  final String message;

  @override
  String toString() => message;
}

class RoomService {
  RoomService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  final Map<String, Future<void>> _joinInFlight = {};

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  bool get isReady => Firebase.apps.isNotEmpty;

  CollectionReference<Map<String, dynamic>> get _rooms =>
      firestore.collection('rooms');

  Stream<List<RoomModel>> roomsStream() {
    return _rooms
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => RoomModel.dedupe(
            snapshot.docs.map((doc) {
              final data = Map<String, dynamic>.from(doc.data());
              final created = data['createdAt'];
              if (created is Timestamp) data['createdAt'] = created.toDate();
              return RoomModel.fromMap(doc.id, data);
            }).toList(),
          ),
        );
  }

  Future<List<RoomModel>> searchRooms(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    if (RegExp(r'^\d+$').hasMatch(q)) {
      final byNumber = await _rooms
          .where('roomNumber', isEqualTo: q)
          .limit(10)
          .get();
      if (byNumber.docs.isNotEmpty) {
        return RoomModel.dedupe(byNumber.docs.map(_roomFromSnapshot).toList());
      }
    }
    final snapshot = await _rooms
        .where('titleLower', isGreaterThanOrEqualTo: q)
        .where('titleLower', isLessThan: '$q\uf8ff')
        .limit(30)
        .get();
    return RoomModel.dedupe(
      snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        final created = data['createdAt'];
        if (created is Timestamp) data['createdAt'] = created.toDate();
        return RoomModel.fromMap(doc.id, data);
      }).toList(),
    );
  }

  Future<RoomModel> createRoom({
    required UserProfile host,
    required String title,
    required String category,
    required bool isLocked,
    bool isVideo = false,
    String roomMode = RoomModel.modeChat,
    required int themeIndex,
  }) async {
    final cleanTitle = title.trim();
    // Double-tap / retry must not create the same room twice: if this
    // host already has a room with this name, open that one instead.
    try {
      final existing = await _rooms
          .where('hostUid', isEqualTo: host.uid)
          .where('titleLower', isEqualTo: cleanTitle.toLowerCase())
          .limit(5)
          .get();
      if (existing.docs.isNotEmpty) {
        final copies = existing.docs.map(_roomFromSnapshot).toList();
        return RoomModel.dedupe(copies).first;
      }
    } catch (_) {
      // Lookup is a guard only; creation below still works without it.
    }
    final random = math.Random.secure();
    for (var attempt = 0; attempt < 12; attempt++) {
      final ref = _rooms.doc();
      final number = '${1000000 + random.nextInt(9000000)}';
      try {
        await firestore.runTransaction((transaction) async {
          final reservation = firestore.collection('roomNumbers').doc(number);
          final reserved = await transaction.get(reservation);
          if (reserved.exists) throw StateError('room-number-taken');
          transaction.set(reservation, {
            'roomId': ref.id,
            'hostUid': host.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          transaction.set(ref, {
            'title': cleanTitle,
            'titleLower': cleanTitle.toLowerCase(),
            'roomNumber': number,
            'hostZomeoId': host.zomeoId,
            'hostUid': host.uid,
            'hostName': host.nickname,
            'hostCountry': host.country,
            'hostLevel': host.level,
            'hostLine': '${host.nickname} - $category',
            'category': category,
            'country': host.country,
            'themeIndex': themeIndex,
            'themeImageUrl': '',
            'roomMode': RoomModel.normalizeMode(roomMode),
            'micSeatCount': RoomModel.normalizeSeatCount(
              null,
              roomMode: roomMode,
              bossSeat: false,
            ),
            'bossSeat': false,
            'isVideo': false,
            'isLocked': isLocked,
            'onlineCount': 0,
            'heat': 0,
            'giftCoinsTotal': 0,
            'lastGiftTransactionId': '',
            'seatLocks': List<bool>.filled(15, false),
            'announcement':
                RoomModel.normalizeMode(roomMode) == RoomModel.modeBirthday
                ? 'Welcome to the birthday celebration!'
                : 'Welcome! Tell people what your room is about.',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
        return _roomFromSnapshot(await ref.get());
      } on StateError {
        continue;
      }
    }
    throw StateError('Could not allocate a room number. Try again.');
  }

  static String personalRoomId(String uid) => 'personal_$uid';

  static bool isPersonalRoom(String roomId, String uid) =>
      roomId == personalRoomId(uid);

  /// Delete a useless/duplicate room and free its room number.
  /// Rules allow the host (or an admin) to delete the room and the
  /// host/global manager/admin to delete the number reservation.
  /// The personal room is protected in rules and in the UI.
  Future<void> deleteRoom(RoomModel room) async {
    final batch = firestore.batch();
    batch.delete(_rooms.doc(room.id));
    if (room.roomNumber.trim().isNotEmpty) {
      batch.delete(
        firestore.collection('roomNumbers').doc(room.roomNumber.trim()),
      );
    }
    await batch.commit();
  }

  RoomModel _roomFromSnapshot(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = Map<String, dynamic>.from(snapshot.data() ?? {});
    final created = data['createdAt'];
    if (created is Timestamp) data['createdAt'] = created.toDate();
    return RoomModel.fromMap(snapshot.id, data);
  }

  /// Every user owns one personal room tied to their profile. Created
  /// idempotently under a deterministic id; the owner is the host.
  Future<RoomModel> ensurePersonalRoom(UserProfile owner) async {
    final ref = _rooms.doc(personalRoomId(owner.uid));
    final existing = await ref.get();
    if (existing.exists) {
      final room = _roomFromSnapshot(existing);
      if (room.roomNumber.isEmpty && room.hostUid == owner.uid) {
        return _backfillRoomNumber(room, owner);
      }
      return room;
    }
    final name = owner.nickname.trim().isEmpty
        ? 'Mini Voice Party user'
        : owner.nickname.trim();
    final title = "$name's Room";
    final cover = owner.avatarUrl.contains('res.cloudinary.com')
        ? owner.avatarUrl
        : '';
    final number = '${1000000 + math.Random.secure().nextInt(9000000)}';
    try {
      final batch = firestore.batch();
      batch.set(firestore.collection('roomNumbers').doc(number), {
        'roomId': ref.id,
        'hostUid': owner.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(ref, {
        'roomNumber': number,
        'hostZomeoId': owner.zomeoId,
        'title': title.length > 60 ? title.substring(0, 60) : title,
        'titleLower': (title.length > 60 ? title.substring(0, 60) : title)
            .toLowerCase(),
        'hostUid': owner.uid,
        'hostName': name,
        'hostCountry': owner.country,
        'hostLevel': owner.level,
        'hostLine': '$name - Personal',
        'category': 'Personal',
        'country': owner.country,
        'themeIndex': 6,
        'themeImageUrl': '',
        'coverUrl': cover,
        'roomMode': RoomModel.modeChat,
        'micSeatCount': 15,
        'bossSeat': false,
        'isVideo': false,
        'isLocked': false,
        'onlineCount': 0,
        'heat': 0,
        'giftCoinsTotal': 0,
        'lastGiftTransactionId': '',
        'seatLocks': List<bool>.filled(15, false),
        'announcement': 'Welcome to my personal room!',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    } catch (_) {
      // Lost a create race: the room now exists, read it back.
      final raced = await ref.get();
      if (raced.exists) return _roomFromSnapshot(raced);
      rethrow;
    }
    return _roomFromSnapshot(await ref.get());
  }

  Future<RoomModel> _backfillRoomNumber(
    RoomModel room,
    UserProfile owner,
  ) async {
    final random = math.Random.secure();
    for (var attempt = 0; attempt < 12; attempt++) {
      final number = '${1000000 + random.nextInt(9000000)}';
      try {
        await firestore.runTransaction((transaction) async {
          final roomRef = _rooms.doc(room.id);
          final current = await transaction.get(roomRef);
          if ((current.data()?['roomNumber']?.toString() ?? '').isNotEmpty) {
            return;
          }
          final reservation = firestore.collection('roomNumbers').doc(number);
          final reserved = await transaction.get(reservation);
          if (reserved.exists) throw StateError('room-number-taken');
          transaction.set(reservation, {
            'roomId': room.id,
            'hostUid': owner.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          final title = (current.data()?['title'] as String? ?? room.title)
              .trim();
          transaction.update(roomRef, {
            'roomNumber': number,
            'hostZomeoId': owner.zomeoId,
            // Legacy rooms may miss title/titleLower; the published host
            // update rule compares them, so repair in the same write or
            // every room-number/seat-lock update is permission-denied.
            if (title.isNotEmpty) 'title': title,
            if (title.isNotEmpty) 'titleLower': title.toLowerCase(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
        return _roomFromSnapshot(await _rooms.doc(room.id).get());
      } on StateError {
        continue;
      } catch (_) {
        return room;
      }
    }
    return room;
  }

  /// Host-only room-number backfill for any legacy room (personal or
  /// created before numeric ids), so the header never shows a dash.
  Future<RoomModel> backfillRoomNumberIfHost(
    RoomModel room,
    UserProfile owner,
  ) async {
    if (room.roomNumber.isNotEmpty || room.hostUid != owner.uid) return room;
    return _backfillRoomNumber(room, owner);
  }

  Future<RoomModel?> personalRoomOf(String uid) async {
    final snapshot = await _rooms.doc(personalRoomId(uid)).get();
    if (!snapshot.exists) return null;
    return _roomFromSnapshot(snapshot);
  }

  Future<void> updateRoomSettings(
    String roomId, {
    int? themeIndex,
    String? themeImageUrl,
    String? coverUrl,
    String? title,
    String? announcement,
    String? roomMode,
    int? micSeatCount,
    bool? bossSeat,
    List<bool>? seatLocks,
    bool? isLocked,
  }) {
    final data = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
    if (themeIndex != null) data['themeIndex'] = themeIndex;
    if (themeImageUrl != null) data['themeImageUrl'] = themeImageUrl;
    if (coverUrl != null) data['coverUrl'] = coverUrl;
    if (title != null) {
      data['title'] = title.trim();
      data['titleLower'] = title.trim().toLowerCase();
    }
    if (announcement != null) data['announcement'] = announcement;
    if (roomMode != null || micSeatCount != null || bossSeat != null) {
      final mode = RoomModel.normalizeMode(roomMode);
      final boss = bossSeat ?? false;
      final count = RoomModel.normalizeSeatCount(
        micSeatCount,
        roomMode: mode,
        bossSeat: boss,
      );
      data['roomMode'] = mode;
      data['micSeatCount'] = count;
      data['bossSeat'] = boss;
      data['isVideo'] = false;
      if (seatLocks != null) {
        data['seatLocks'] = normalizedSeatLocks(seatLocks, count);
      }
    } else if (seatLocks != null) {
      data['seatLocks'] = normalizedSeatLocks(seatLocks, seatLocks.length);
    }
    if (isLocked != null) data['isLocked'] = isLocked;
    return _rooms.doc(roomId).update(data);
  }

  static String safeEquippedId(String id) {
    // A legacy stored value (name/underscore variant) mirrors as
    // the catalog id, so the other phone renders the same frame
    // instead of an empty member decor field.
    final normalized = normalizeEquippedId(id);
    return EconomyCatalog.storeItemById(normalized) == null ? '' : normalized;
  }

  Future<void> joinRoom(RoomModel room, UserProfile profile) {
    final key = '${room.id}_${profile.uid}';
    final running = _joinInFlight[key];
    if (running != null) return running;
    // Retry the WHOLE join on transient codes: the first reads
    // (room/member/kicked) sit outside the transaction retry, so an
    // 'aborted' there used to surface "Could not join this room
    // right now" over a user already seated in the room.
    final future = () async {
      for (var attempt = 0; ; attempt++) {
        try {
          await _joinRoom(room, profile);
          return;
        } on RoomJoinException catch (error) {
          if (!error.isTransient || attempt >= 3) rethrow;
          await Future<void>.delayed(
            Duration(milliseconds: 400 * (attempt + 1)),
          );
        }
      }
    }();
    _joinInFlight[key] = future;
    return future.whenComplete(() => _joinInFlight.remove(key));
  }

  /// Host-only (rules enforce): make/remove a room admin. The role
  /// lives on the member doc, so it survives rejoining the room.
  Future<void> setMemberRole(String roomId, String uid, String role) async {
    await firestore
        .collection('rooms')
        .doc(roomId)
        .collection('members')
        .doc(uid)
        .update({'role': role, 'updatedAt': FieldValue.serverTimestamp()});
  }

  static const Set<String> memberCreateFields = {
    'uid',
    'zomeoId',
    'nickname',
    'country',
    'level',
    'role',
    'seatIndex',
    'muted',
    'mutedByHost',
    'online',
    'joinedAt',
    'lastSeenAt',
    'seatSinceAt',
    'equippedFrameId',
    'equippedSeatFrameId',
    'equippedMicWaveId',
    'equippedVehicleId',
    'equippedEntryId',
    'vipTier',
    'svipTier',
    'goldenId',
    'tags',
    'familyId',
    'avatarUrl',
    'avatarPreset',
    'seatRequestIndex',
    'seatInviteIndex',
    'seatInviteFromUid',
    'reactionEmoji',
    'reactionAt',
    'liveSeconds',
    'updatedAt',
  };

  static const Set<String> publishedMemberFields = {
    'uid',
    'nickname',
    'country',
    'level',
    'zomeoId',
    'role',
    'seatIndex',
    'muted',
    'online',
    'liveSeconds',
    'updatedAt',
  };

  static Map<String, dynamic> coreMemberPayload({
    required UserProfile profile,
    required bool isHost,
    required bool includeRole,
    required int seatIndex,
    required bool muted,
    required int liveSeconds,
  }) {
    final country = profile.country.trim();
    final zomeoId = profile.zomeoId.trim();
    return <String, dynamic>{
      'uid': profile.uid,
      'nickname': Phase2Service.safeName(profile.nickname),
      'country': country.isEmpty
          ? 'PK'
          : country.substring(0, country.length > 8 ? 8 : country.length),
      'level': profile.level.clamp(1, 100),
      'zomeoId': zomeoId.length > 32 ? zomeoId.substring(0, 32) : zomeoId,
      if (includeRole) 'role': isHost ? 'host' : 'member',
      'seatIndex': seatIndex.clamp(-1, RoomModel.maxSeatCount - 1),
      'muted': muted,
      'online': true,
      'liveSeconds': liveSeconds < 0 ? 0 : liveSeconds,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  static bool isFreshOnline(Map<String, dynamic> data, DateTime now) {
    if (data['online'] != true) return false;
    final seen = data['lastSeenAt'] ?? data['updatedAt'];
    final date = seen is Timestamp
        ? seen.toDate()
        : seen is DateTime
        ? seen
        : null;
    if (date == null) return true;
    return now.difference(date) <= RoomMember.staleAfter;
  }

  static String? joinBlocker({
    required bool roomExists,
    required String hostUid,
    required bool isLocked,
    required String uid,
    required bool freshMember,
    DateTime? kickedUntil,
    DateTime? now,
  }) {
    if (kickedUntil != null && kickedUntil.isAfter(now ?? DateTime.now())) {
      return RoomModeration.kickBlockMessage(kickedUntil, now: now);
    }
    if (!roomExists) {
      return 'This room no longer exists. '
          'It may have been deleted by the host.';
    }
    if (hostUid.isEmpty) {
      return 'This room is not available right now. '
          'Please try another room.';
    }
    if (isLocked && hostUid != uid && !freshMember) {
      return 'This room is locked. '
          'The host invite is required to join this room.';
    }
    return null;
  }

  static int normalizedSeatRequest(Object? value) {
    final parsed = value is num ? value.toInt() : -1;
    return parsed >= -1 && parsed < RoomModel.maxSeatCount ? parsed : -1;
  }

  static RoomJoinException _joinError(FirebaseException error) {
    return RoomJoinException(switch (error.code) {
      'permission-denied' =>
        'Could not join this room. Your account may be restricted, '
            'or the room may have changed. Please try another room '
            'or try again later.',
      'unavailable' || 'deadline-exceeded' =>
        'Could not join this room. Please check your internet '
            'connection and try again.',
      'unauthenticated' =>
        'Could not join this room. Please log in again and try again.',
      'not-found' =>
        'This room no longer exists. It may have been deleted by the host.',
      _ =>
        'Could not join this room right now. '
            'Please try again in a little while.',
    }, code: error.code);
  }

  /// Transaction contention (heartbeat/seat/member-sync writes landing
  /// on the same member doc while a join transaction reads it) surfaces
  /// as 'aborted'. That is transient: retry, never show a join error
  /// for it, especially to a user already seated in the room.
  static bool isTransientJoinCode(String code) =>
      code == 'aborted' ||
      code == 'unavailable' ||
      code == 'deadline-exceeded' ||
      code == 'internal' ||
      code == 'resource-exhausted' ||
      code == 'cancelled' ||
      code == 'already-exists';

  /// Rules require member/message tags to equal the profile doc tags
  /// exactly. Sending take(3) broke that equality for anyone with
  /// more than 3 tags (e.g. Global Manager + Admin + Host), so the
  /// member sync, entrance, chat and gift writes were denied.
  static List<String> rulesTags(List<String> tags) => List<String>.from(tags);

  /// Decor sync field groups, in priority order. Frame first: it is
  /// what the other phone renders on the seat.
  static List<Map<String, dynamic>> decorFieldGroups(UserProfile profile) => [
    {
      'equippedFrameId': safeEquippedId(profile.equippedFrameId),
      'equippedSeatFrameId': safeEquippedId(profile.equippedSeatFrameId),
      'updatedAt': FieldValue.serverTimestamp(),
    },
    {
      // Name/level rename while seated must reach other phones'
      // seat/chat, not only after rejoining the room.
      'nickname': Phase2Service.safeName(profile.nickname),
      'level': profile.level.clamp(1, 100),
    },
    {
      'vipTier': profile.vipTier.clamp(0, 8),
      'svipTier': profile.svipTier.clamp(0, 5),
      'goldenId': profile.goldenId,
    },
    {'tags': rulesTags(profile.tags)},
    {'familyId': profile.familyId},
    {
      'avatarUrl': Phase2Service.safeAvatarUrl(profile.avatarUrl),
      'avatarPreset': profile.avatarPreset,
    },
    {
      'equippedMicWaveId': safeEquippedId(profile.equippedMicWaveId),
      'equippedVehicleId': safeEquippedId(profile.equippedVehicleId),
      'equippedEntryId': safeEquippedId(profile.equippedEntryId),
    },
    {'zomeoId': profile.zomeoId},
  ];

  /// Mirror profile decor (frame/VIP/tags/avatar) onto the member doc
  /// so every other phone sees it. One combined update used to fail
  /// silently as a whole when published rules rejected any single
  /// field (new frame id not in the published catalog, tags not
  /// exactly equal to the stored profile, avatar shape), so the
  /// frame showed on the owner's phone (local profile) and nowhere
  /// else. Groups are independent now, and a denied group retries
  /// field by field so one bad field cannot block the frame.
  Future<void> syncMemberDecor(String roomId, UserProfile profile) async {
    if (roomId.isEmpty || profile.uid.isEmpty) return;
    final ref = _rooms.doc(roomId).collection('members').doc(profile.uid);
    for (final group in decorFieldGroups(profile)) {
      var done = false;
      for (var attempt = 0; attempt < 2 && !done; attempt++) {
        try {
          await ref.update(group);
          done = true;
        } on FirebaseException catch (error) {
          if (error.code == 'permission-denied' ||
              error.code == 'invalid-argument') {
            break;
          }
          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 600));
          }
        } catch (_) {
          break;
        }
      }
      if (done || group.length == 1) continue;
      for (final entry in group.entries) {
        try {
          await ref.update({entry.key: entry.value});
        } catch (_) {}
      }
    }
  }

  Future<void> _joinRoom(RoomModel room, UserProfile profile) async {
    final roomRef = _rooms.doc(room.id);
    final memberRef = roomRef.collection('members').doc(profile.uid);
    var wasFresh = false;
    var wasCounted = false;
    var keptSeat = -1;
    var keptMuted = true;
    Map<String, dynamic> existing = const {};

    try {
      // Room/member/kicked reads in parallel: room opens faster
      // and it is the same 3 reads, just not one after another.
      final snapshots = await Future.wait([
        roomRef.get(),
        memberRef.get(),
        roomRef.collection('kickedUsers').doc(profile.uid).get(),
      ]);
      final roomSnapshot = snapshots[0];
      final memberSnapshot = snapshots[1];
      final kickedSnapshot = snapshots[2];
      final kickedUntilRaw = kickedSnapshot.data()?['kickedUntil'];
      final kickedUntil = kickedUntilRaw is Timestamp
          ? kickedUntilRaw.toDate()
          : null;
      if (kickedUntil != null && kickedUntil.isAfter(DateTime.now())) {
        throw RoomJoinException(
          RoomModeration.kickBlockMessage(kickedUntil),
          kickedUntil: kickedUntil,
        );
      }
      existing = memberSnapshot.data() ?? const <String, dynamic>{};
      wasFresh =
          memberSnapshot.exists && isFreshOnline(existing, DateTime.now());
      wasCounted = memberSnapshot.exists && existing['online'] == true;
      final hostUid = roomSnapshot.data()?['hostUid']?.toString() ?? '';
      final blocker = joinBlocker(
        roomExists: roomSnapshot.exists,
        hostUid: hostUid,
        isLocked: roomSnapshot.data()?['isLocked'] == true,
        uid: profile.uid,
        freshMember: wasFresh,
      );
      if (blocker != null) throw RoomJoinException(blocker);
      final existingRole = existing['role']?.toString() ?? '';
      final roleWrong = hostUid == profile.uid
          ? existingRole != 'host'
          : existingRole == 'host';
      if (memberSnapshot.exists && roleWrong) {
        try {
          await memberRef.delete();
          existing = const {};
          wasFresh = false;
          wasCounted = false;
        } catch (_) {}
      }
    } on RoomJoinException {
      rethrow;
    } on FirebaseException catch (error) {
      throw _joinError(error);
    }

    Future<void> coreJoin() => firestore.runTransaction((transaction) async {
      final member = await transaction.get(memberRef);
      final roomSnapshot = await transaction.get(roomRef);
      final data = member.data() ?? const <String, dynamic>{};
      final fresh = member.exists && isFreshOnline(data, DateTime.now());
      final hostUid = roomSnapshot.data()?['hostUid']?.toString() ?? '';
      final blocker = joinBlocker(
        roomExists: roomSnapshot.exists,
        hostUid: hostUid,
        isLocked: roomSnapshot.data()?['isLocked'] == true,
        uid: profile.uid,
        freshMember: fresh,
      );
      if (blocker != null) throw RoomJoinException(blocker);
      existing = data;
      wasFresh = fresh;
      wasCounted = member.exists && data['online'] == true;
      keptSeat = fresh ? normalizedSeatRequest(data['seatIndex']) : -1;
      keptMuted = fresh && data['muted'] is bool ? data['muted'] as bool : true;
      transaction.set(
        memberRef,
        coreMemberPayload(
          profile: profile,
          isHost: hostUid == profile.uid,
          includeRole: !member.exists,
          seatIndex: keptSeat,
          muted: keptMuted,
          liveSeconds: data['liveSeconds'] is num
              ? (data['liveSeconds'] as num).toInt()
              : 0,
        ),
        SetOptions(merge: true),
      );
    });

    // Already a fresh online member (seated in this room right now):
    // a re-join from gift/music/presence-repair must never surface a
    // join error or delete the member doc from under the seat.
    final alreadyFreshMember = wasFresh;
    Future<void> coreJoinWithRetry() async {
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          await coreJoin();
          return;
        } on FirebaseException catch (error) {
          if (!isTransientJoinCode(error.code) || attempt == 2) rethrow;
          await Future<void>.delayed(
            Duration(milliseconds: 250 * (attempt + 1)),
          );
        }
      }
    }

    try {
      await coreJoinWithRetry();
    } on RoomJoinException {
      rethrow;
    } on FirebaseException catch (error) {
      if (isTransientJoinCode(error.code)) {
        if (!alreadyFreshMember) throw _joinError(error);
        // Seated and online already; heartbeat keeps presence fresh.
      } else if (error.code != 'permission-denied') {
        throw _joinError(error);
      } else {
        var repaired = false;
        if (existing.isNotEmpty) {
          try {
            await memberRef.update({
              'online': true,
              'seatIndex': alreadyFreshMember
                  ? normalizedSeatRequest(existing['seatIndex'])
                  : keptSeat,
              'muted': keptMuted,
              'updatedAt': FieldValue.serverTimestamp(),
            });
            repaired = true;
          } catch (_) {}
        }
        if (!repaired && !alreadyFreshMember) {
          try {
            await memberRef.delete();
          } catch (_) {}
          existing = const {};
          wasFresh = false;
          wasCounted = false;
          keptSeat = -1;
          keptMuted = true;
          try {
            await coreJoinWithRetry();
          } on RoomJoinException {
            rethrow;
          } on FirebaseException catch (retryError) {
            throw _joinError(retryError);
          }
        }
      }
    }

    if (!wasFresh && profile.settings['invisibleVisit'] != true) {
      try {
        // Unique id per join: re-entering must create a new entrance
        // message so the entry effect plays again for everyone.
        final stamp = DateTime.now().millisecondsSinceEpoch;
        // Through the same repair path as chat: a direct set that
        // was denied (stored-tags mismatch) silently lost the
        // entrance, so the other phone never played the entry
        // effect and this phone's chat baseline never anchored.
        unawaited(
          _writeMessageWithRepair(
            roomId: room.id,
            sender: profile,
            hostUid: room.hostUid,
            messageId: 'entrance_${profile.uid}_$stamp',
            data: {
              'senderUid': profile.uid,
              'senderName': Phase2Service.safeName(profile.nickname),
              'senderCountry': _messageCountry(profile.country),
              'senderLevel': profile.level.clamp(1, 100),
              'text':
                  '${Phase2Service.safeName(profile.nickname)} entered the room',
              'type': 'entrance',
              'equippedFrameId': safeEquippedId(profile.equippedFrameId),
              'equippedMicWaveId': safeEquippedId(profile.equippedMicWaveId),
              'equippedVehicleId': safeEquippedId(profile.equippedVehicleId),
              'equippedEntryId': safeEquippedId(profile.equippedEntryId),
              'vipTier': profile.vipTier.clamp(0, 8),
              'svipTier': profile.svipTier.clamp(0, 5),
              'goldenId': profile.goldenId,
              'senderTags': rulesTags(profile.tags),
              'senderZomeoId': profile.zomeoId,
              'avatarUrl': Phase2Service.safeAvatarUrl(profile.avatarUrl),
              'createdAt': FieldValue.serverTimestamp(),
            },
          ).catchError((_) {}),
        );
      } catch (_) {}
    }
    if (!wasCounted) {
      try {
        await firestore.runTransaction((transaction) async {
          final roomSnapshot = await transaction.get(roomRef);
          if (!roomSnapshot.exists) return;
          final current =
              (roomSnapshot.data()?['onlineCount'] as num?)?.toInt() ?? 0;
          transaction.update(roomRef, {
            'onlineCount': current + 1,
            'heat': current + 1,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
      } catch (_) {}
    }
    final inviteIndex = wasFresh
        ? normalizedSeatRequest(existing['seatInviteIndex'])
        : -1;
    final inviteFrom = existing['seatInviteFromUid'];
    // Sequential, not parallel: two concurrent writes to the same
    // member doc contended with the next join transaction and
    // surfaced as an aborted "Could not join" over a seated user.
    unawaited(() async {
      try {
        await memberRef.update({
          'joinedAt': existing['joinedAt'] is Timestamp
              ? existing['joinedAt']
              : FieldValue.serverTimestamp(),
          'lastSeenAt': FieldValue.serverTimestamp(),
          'seatSinceAt': keptSeat >= 0
              ? (existing['seatSinceAt'] is Timestamp
                    ? existing['seatSinceAt']
                    : FieldValue.serverTimestamp())
              : null,
          'seatRequestIndex': wasFresh
              ? normalizedSeatRequest(existing['seatRequestIndex'])
              : -1,
          'seatInviteIndex': inviteIndex,
          'seatInviteFromUid':
              inviteIndex >= 0 &&
                  inviteFrom is String &&
                  inviteFrom.length <= 128
              ? inviteFrom
              : '',
        });
      } catch (_) {}
      await syncMemberDecor(room.id, profile);
    }());
    try {
      unawaited(
        firestore
            .collection('users')
            .doc(profile.uid)
            .update({
              'currentRoomId': room.id,
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .catchError((_) {}),
      );
    } catch (_) {}
  }

  /// Track: find the room a user is currently sitting in.
  ///
  /// No collection-group query: that needs a manually created Firestore
  /// collection-group index and failed with failed-precondition on device.
  /// Instead read the currentRoomId pointer written on join, verify the
  /// member doc is online with a fresh heartbeat, and fall back to scanning
  /// recent rooms' member docs (covers presence from before the pointer
  /// existed). All reads are plain document gets / a single-field rooms
  /// query, so no composite or collection-group index is required.
  Future<RoomModel?> findUserRoom(String uid) async {
    if (!isReady || uid.isEmpty) return null;
    try {
      final user = await firestore.collection('users').doc(uid).get();
      final pointed = user.data()?['currentRoomId'];
      if (pointed is String && pointed.isNotEmpty) {
        final room = await _roomIfMemberPresent(pointed, uid);
        if (room != null) return room;
      }
    } catch (_) {}
    final rooms = await _rooms
        .orderBy('createdAt', descending: true)
        .limit(50)
        .get();
    final checks = await Future.wait(
      rooms.docs.map((doc) async {
        try {
          final member = await doc.reference
              .collection('members')
              .doc(uid)
              .get();
          return _isPresent(member.data()) ? doc : null;
        } catch (_) {
          return null;
        }
      }),
    );
    for (final doc in checks) {
      if (doc == null) continue;
      final data = Map<String, dynamic>.from(doc.data());
      final created = data['createdAt'];
      if (created is Timestamp) data['createdAt'] = created.toDate();
      return RoomModel.fromMap(doc.id, data);
    }
    return null;
  }

  bool _isPresent(Map<String, dynamic>? data) {
    if (data == null || data['online'] != true) return false;
    final seen = data['lastSeenAt'] ?? data['updatedAt'];
    if (seen is Timestamp &&
        DateTime.now().difference(seen.toDate()) > RoomMember.staleAfter) {
      return false;
    }
    return true;
  }

  Future<RoomModel?> _roomIfMemberPresent(String roomId, String uid) async {
    final roomRef = _rooms.doc(roomId);
    final member = await roomRef.collection('members').doc(uid).get();
    if (!_isPresent(member.data())) return null;
    final roomSnapshot = await roomRef.get();
    if (!roomSnapshot.exists) return null;
    final data = Map<String, dynamic>.from(roomSnapshot.data()!);
    final created = data['createdAt'];
    if (created is Timestamp) data['createdAt'] = created.toDate();
    return RoomModel.fromMap(roomSnapshot.id, data);
  }

  Future<void> _bumpOnlineCount(String roomId, int delta) async {
    // Best-effort: legacy rooms missing onlineCount/heat make the count
    // rule error in published rules; presence must not depend on it.
    try {
      final roomRef = _rooms.doc(roomId);
      await firestore.runTransaction((transaction) async {
        final roomSnapshot = await transaction.get(roomRef);
        if (!roomSnapshot.exists) return;
        final current =
            (roomSnapshot.data()?['onlineCount'] as num?)?.toInt() ?? 0;
        final next = current + delta > 0 ? current + delta : 0;
        transaction.update(roomRef, {
          'onlineCount': next,
          'heat': next,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (_) {}
  }

  Future<void> leaveRoom(String roomId, String uid) async {
    if (roomId.isEmpty || uid.isEmpty) return;
    final roomRef = _rooms.doc(roomId);
    final memberRef = roomRef.collection('members').doc(uid);
    var wasOnline = false;
    Future<void> attempt(bool minimal) async {
      wasOnline = false;
      await firestore.runTransaction((transaction) async {
        final member = await transaction.get(memberRef);
        if (!member.exists || member.data()?['online'] != true) return;
        wasOnline = true;
        transaction.update(memberRef, {
          'online': false,
          'seatIndex': -1,
          'muted': true,
          'updatedAt': FieldValue.serverTimestamp(),
          if (!minimal) ...{
            'seatSinceAt': null,
            'seatRequestIndex': -1,
            'seatInviteIndex': -1,
            'seatInviteFromUid': '',
            'reactionEmoji': '',
            'reactionAt': null,
            'lastSeenAt': FieldValue.serverTimestamp(),
          },
        });
      });
    }

    try {
      await attempt(false);
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      try {
        await attempt(true);
      } on FirebaseException catch (retryError) {
        if (retryError.code != 'permission-denied') rethrow;
        // Host/stale-cleanup branches in published rules do not allow
        // updatedAt in affectedKeys.
        await memberRef.update({
          'online': false,
          'seatIndex': -1,
          'muted': true,
        });
        wasOnline = true;
      }
    }
    if (wasOnline) await _bumpOnlineCount(roomId, -1);
    await _clearCurrentRoomPointer(roomId, uid);
  }

  Future<void> _clearCurrentRoomPointer(String roomId, String uid) async {
    try {
      final ref = firestore.collection('users').doc(uid);
      final user = await ref.get();
      if (user.data()?['currentRoomId'] == roomId) {
        await ref.update({
          'currentRoomId': '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (_) {}
  }

  Stream<List<RoomMember>> membersStream(String roomId) {
    return _rooms
        .doc(roomId)
        .collection('members')
        .where('online', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => RoomMember.fromMap(doc.id, doc.data()))
              .where((member) => !member.isStaleAt(DateTime.now()))
              .toList(),
        );
  }

  /// Presence heartbeat while in a room. Other clients treat a member
  /// whose lastSeenAt is older than RoomMember.staleAfter as gone, which
  /// covers the app being killed without a clean leave.
  Future<void> heartbeat(String roomId, String uid) async {
    final ref = _rooms.doc(roomId).collection('members').doc(uid);
    // ONE write for both fields (rules allow both in the self-update
    // list). Two separate updates every 45s doubled heartbeat writes
    // and the listener reads they trigger on every room member,
    // burning the Spark daily quota that gifts then fail on with
    // resource-exhausted ("service is busy").
    await ref.update({
      'updatedAt': FieldValue.serverTimestamp(),
      'lastSeenAt': FieldValue.serverTimestamp(),
    });
  }

  /// Best-effort cleanup of a stale member (app killed while seated):
  /// mark them offline, free the seat and fix the room online count.
  /// Rules only allow this when their heartbeat is truly stale.
  Future<void> cleanupStaleMember(String roomId, String uid) async {
    final memberRef = _rooms.doc(roomId).collection('members').doc(uid);
    var cleaned = false;
    Future<void> attempt(bool minimal) async {
      cleaned = false;
      await firestore.runTransaction((transaction) async {
        final member = await transaction.get(memberRef);
        if (!member.exists || member.data()?['online'] != true) return;
        final seen =
            member.data()?['lastSeenAt'] ?? member.data()?['updatedAt'];
        // No timestamp at all: cannot prove staleness, never kick.
        if (seen is! Timestamp) return;
        if (DateTime.now().difference(seen.toDate()) <= RoomMember.staleAfter) {
          return;
        }
        cleaned = true;
        transaction.update(memberRef, {
          'online': false,
          'seatIndex': -1,
          'muted': true,
          'updatedAt': FieldValue.serverTimestamp(),
          if (!minimal) ...{
            'seatSinceAt': null,
            'seatRequestIndex': -1,
            'seatInviteIndex': -1,
            'seatInviteFromUid': '',
            'reactionEmoji': '',
            'reactionAt': null,
          },
        });
      });
    }

    try {
      await attempt(false);
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      try {
        await attempt(true);
      } on FirebaseException catch (retryError) {
        if (retryError.code != 'permission-denied') rethrow;
        await memberRef.update({
          'online': false,
          'seatIndex': -1,
          'muted': true,
        });
        cleaned = true;
      }
    }
    if (cleaned) await _bumpOnlineCount(roomId, -1);
  }

  /// Realtime emoji reaction shown above the sender's seat. Stored on the
  /// member doc so every client sees it from the members stream; clients
  /// hide it after EmojiReactions.visibleFor.
  Future<void> sendReaction({
    required String roomId,
    required String uid,
    required String emoji,
  }) async {
    if (!EmojiReactions.isValid(emoji)) {
      throw ArgumentError.value(emoji, 'emoji', 'Unknown reaction');
    }
    final ref = _rooms.doc(roomId).collection('members').doc(uid);
    try {
      await ref.update({
        'reactionEmoji': emoji,
        'reactionAt': FieldValue.serverTimestamp(),
        'lastSeenAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      await ref.update({'updatedAt': FieldValue.serverTimestamp()});
    }
  }

  static Map<String, dynamic> seatUpdatePayload({
    required int seatIndex,
    required bool muted,
    bool? mutedByHost,
    bool includeUpdatedAt = true,
    bool combined = false,
    bool moderator = false,
  }) => {
    'seatIndex': seatIndex.clamp(-1, RoomModel.maxSeatCount - 1),
    'muted': muted,
    // Host mute is a separate enforced field: only a moderator
    // write sets it, the member's own seat sync never touches it,
    // so self-unmute cannot clear a host mute.
    if (mutedByHost != null) 'mutedByHost': mutedByHost,
    // Taking a seat must also flip presence back online: stale
    // cleanup may have set online=false, and membersStream/voice
    // only see online members, so the seat (and voice peer) never
    // reached the other phone.
    if (seatIndex >= 0) 'online': true,
    // Combined: seatSinceAt lands in the SAME write as seatIndex,
    // so duplicate-seat resolution on other phones never reads a
    // stale/null seat time between two writes, and one seat action
    // costs one write (one listener read per member) instead of
    // two. Moderator writes may not touch lastSeenAt (rules).
    if (combined) ...{
      'seatSinceAt': seatIndex >= 0 ? FieldValue.serverTimestamp() : null,
      if (!moderator) 'lastSeenAt': FieldValue.serverTimestamp(),
    },
    if (includeUpdatedAt) 'updatedAt': FieldValue.serverTimestamp(),
  };

  static List<bool> normalizedSeatLocks(List<bool> locks, [int count = 15]) =>
      List<bool>.generate(
        count,
        (index) => index < locks.length && locks[index],
      );

  Future<void> updateSeat({
    required String roomId,
    required String uid,
    required int seatIndex,
    required bool muted,
    bool? mutedByHost,
    bool moderator = false,
  }) async {
    final ref = _rooms.doc(roomId).collection('members').doc(uid);
    // Combined payload first (one write: seat + seatSinceAt +
    // presence). Older published rules reject seatSinceAt in a
    // self-update, so fall back to the core fields those rules
    // allow; the seat itself must always land immediately, never
    // wait for a heartbeat or a second attempt shape to be chosen
    // by hand.
    var combinedOk = false;
    try {
      await ref.update(
        seatUpdatePayload(
          seatIndex: seatIndex,
          muted: muted,
          mutedByHost: mutedByHost,
          combined: true,
          moderator: moderator,
        ),
      );
      combinedOk = true;
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied' && error.code != 'not-found') {
        rethrow;
      }
      try {
        await ref.update(
          seatUpdatePayload(
            seatIndex: seatIndex,
            muted: muted,
            mutedByHost: mutedByHost,
          ),
        );
      } on FirebaseException catch (coreError) {
        if (coreError.code != 'permission-denied' &&
            coreError.code != 'not-found') {
          rethrow;
        }
        try {
          await ref.update(
            seatUpdatePayload(
              seatIndex: seatIndex,
              muted: muted,
              mutedByHost: mutedByHost,
              includeUpdatedAt: false,
            ),
          );
        } on FirebaseException catch (retryError) {
          if (retryError.code != 'permission-denied' &&
              retryError.code != 'not-found') {
            rethrow;
          }
          // Never delete/recreate another member's doc on a
          // moderator write: that would wipe their role/tags.
          if (moderator) rethrow;
          await _recreateMemberForSeat(
            roomId: roomId,
            uid: uid,
            seatIndex: seatIndex,
            muted: muted,
          );
        }
      }
    }
    if (!combinedOk) {
      // Core-only path (older rules): seat time/presence as a
      // best-effort second write, exactly as before.
      try {
        await ref.update({
          'seatSinceAt': seatIndex >= 0 ? FieldValue.serverTimestamp() : null,
          if (!moderator) 'lastSeenAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
  }

  Future<void> _recreateMemberForSeat({
    required String roomId,
    required String uid,
    required int seatIndex,
    required bool muted,
  }) async {
    final roomRef = _rooms.doc(roomId);
    final ref = roomRef.collection('members').doc(uid);
    final roomSnap = await roomRef.get();
    final memberSnap = await ref.get();
    final old = memberSnap.data() ?? const <String, dynamic>{};
    final isHost = roomSnap.data()?['hostUid'] == uid;
    String text(String key, String fallback) {
      final value = old[key];
      return value is String && value.trim().isNotEmpty ? value : fallback;
    }

    int number(String key, int fallback) {
      final value = old[key];
      return value is num ? value.toInt() : fallback;
    }

    final payload = <String, dynamic>{
      'uid': uid,
      'nickname': text('nickname', 'Mini Voice Party user'),
      'country': text('country', 'PK'),
      'level': number('level', 1).clamp(1, 100),
      'zomeoId': text('zomeoId', ''),
      'role': isHost ? 'host' : 'member',
      'seatIndex': seatIndex.clamp(-1, RoomModel.maxSeatCount - 1),
      'muted': muted,
      'online': true,
      'liveSeconds': number('liveSeconds', 0) < 0
          ? 0
          : number('liveSeconds', 0),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (memberSnap.exists) {
      await ref.delete();
    }
    await ref.set(payload);
  }

  Future<void> updateMemberSeat({
    required String roomId,
    required String uid,
    required int seatIndex,
    required bool muted,
  }) =>
      updateSeat(roomId: roomId, uid: uid, seatIndex: seatIndex, muted: muted);

  Future<void> updateSeatLocks(
    String roomId,
    List<bool> locks, {
    String title = '',
  }) async {
    final ref = _rooms.doc(roomId);
    final normalized = normalizedSeatLocks(locks, locks.length);
    final cleanTitle = title.trim();
    final attempts = <Map<String, dynamic>>[
      {'seatLocks': normalized, 'updatedAt': FieldValue.serverTimestamp()},
      {'seatLocks': normalized},
      if (cleanTitle.isNotEmpty)
        {
          'seatLocks': normalized,
          'title': cleanTitle,
          'titleLower': cleanTitle.toLowerCase(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
    ];
    FirebaseException? lastError;
    for (final payload in attempts) {
      try {
        await ref.update(payload);
        return;
      } on FirebaseException catch (error) {
        if (error.code != 'permission-denied') rethrow;
        lastError = error;
      }
    }
    throw lastError!;
  }

  Stream<List<ChatMessage>> messagesStream(String roomId, String myUid) {
    return _rooms
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          final messages = snapshot.docs.map((doc) {
            final data = doc.data();
            final created = data['createdAt'];
            return ChatMessage(
              id: doc.id,
              senderUid: data['senderUid'] as String? ?? '',
              sender: data['senderName'] as String? ?? 'Mini Voice Party user',
              text: data['text'] as String? ?? '',
              isSystem: data['type'] == 'system' || data['type'] == 'entrance',
              isEntrance: data['type'] == 'entrance',
              equippedFrameId: normalizeEquippedId(data['equippedFrameId']),
              equippedMicWaveId: normalizeEquippedId(data['equippedMicWaveId']),
              equippedVehicleId: normalizeEquippedId(data['equippedVehicleId']),
              equippedEntryId: normalizeEquippedId(data['equippedEntryId']),
              avatarUrl: data['avatarUrl'] as String? ?? '',
              imageUrl: data['imageUrl'] as String? ?? '',
              replyToId: data['replyToId'] as String? ?? '',
              replyToSender: data['replyToSender'] as String? ?? '',
              replyToText: data['replyToText'] as String? ?? '',
              isMe: data['senderUid'] == myUid,
              createdAt: created is Timestamp ? created.toDate() : null,
            );
          }).toList();
          return messages.reversed.toList();
        });
  }

  Future<void> _writeMessageWithRepair({
    required String roomId,
    required UserProfile sender,
    required String hostUid,
    required String messageId,
    required Map<String, dynamic> data,
    bool chatMessage = false,
  }) async {
    final messages = _rooms.doc(roomId).collection('messages');
    Future<void> write([Map<String, dynamic>? payload]) => messageId.isEmpty
        ? messages.add(payload ?? data)
        : messages.doc(messageId).set(payload ?? data);
    // Write first, repair only on denial. The old path read the
    // member doc before EVERY message (a round-trip + a quota read
    // per message) even though presence/heartbeat already keeps it
    // online and rules enforce chat-mute/global-mute/member-online
    // on create. That pre-read was pure send latency.
    try {
      await write();
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      if (chatMessage) {
        // A chat-muted sender must get the mute message, not a
        // presence repair that still cannot send. This read only
        // happens on the failure path now.
        try {
          final member = await _rooms
              .doc(roomId)
              .collection('members')
              .doc(sender.uid)
              .get();
          if (member.data()?['chatMuted'] == true) {
            throw const RoomChatMutedException();
          }
        } on RoomChatMutedException {
          rethrow;
        } catch (_) {}
      }
      // Member doc missing/offline/legacy-poisoned is the usual cause:
      // repair presence (join falls back to delete+recreate) and retry.
      await joinRoom(
        RoomModel(
          id: roomId,
          title: '',
          hostId: 0,
          hostUid: hostUid,
          category: '',
          country: sender.country,
          online: 0,
        ),
        sender,
      );
      try {
        await write();
      } on FirebaseException catch (error2) {
        if (error2.code != 'permission-denied') rethrow;
        // Rules require senderTags to equal the stored profile doc
        // tags exactly; the in-memory profile can carry auto-added
        // tags or a different order. Mirror the stored tags (one
        // read, failure path only, so send latency is unchanged)
        // and retry with frame/DP/tags/reply intact, instead of
        // stripping the sender identity off the message.
        try {
          final stored = await firestore
              .collection('users')
              .doc(sender.uid)
              .get();
          final storedData = stored.data();
          if (storedData != null && data.containsKey('senderTags')) {
            final mirrored = Map<String, dynamic>.from(data);
            if (storedData.containsKey('tags')) {
              mirrored['senderTags'] = storedData['tags'];
            } else {
              mirrored['senderTags'] = <String>[];
            }
            await write(mirrored);
            return;
          }
        } on FirebaseException catch (error3) {
          if (error3.code != 'permission-denied') rethrow;
        } catch (_) {}
        // Older published rules may not know the golden-ID fields
        // yet; the message itself must still go through.
        final stripped = Map<String, dynamic>.from(data)
          ..remove('goldenId')
          ..remove('senderTags')
          ..remove('senderZomeoId')
          ..remove('equippedFrameId')
          ..remove('equippedMicWaveId')
          ..remove('equippedVehicleId')
          ..remove('equippedEntryId')
          ..remove('avatarUrl')
          ..remove('replyToId')
          ..remove('replyToSender')
          ..remove('replyToText');
        await (messageId.isEmpty
            ? messages.add(stripped)
            : messages.doc(messageId).set(stripped));
      }
    }
  }

  static String _messageCountry(String country) {
    final clean = country.trim();
    if (clean.isEmpty) return 'PK';
    return clean.substring(0, clean.length > 8 ? 8 : clean.length);
  }

  Future<void> sendMessage({
    required String roomId,
    required UserProfile sender,
    required String text,
    String hostUid = '',
    String messageId = '',
    String replyToId = '',
    String replyToSender = '',
    String replyToText = '',
    AppConfig? knownConfig,
  }) async {
    var clean = text.trim();
    if (clean.isEmpty) return;
    // Bad-word mask from the caller's live appConfig listener. The
    // old path fetched appConfig/global before EVERY message: one
    // extra round-trip and quota read of pure send latency. Only
    // fetch when the caller has no live config.
    if (knownConfig != null) {
      clean = knownConfig.maskBadWords(clean);
    } else {
      try {
        final snap = await firestore
            .collection('appConfig')
            .doc('global')
            .get();
        clean = AppConfig.fromMap(snap.data()).maskBadWords(clean);
      } catch (_) {
        clean = const AppConfig().maskBadWords(clean);
      }
    }
    await _writeMessageWithRepair(
      roomId: roomId,
      sender: sender,
      hostUid: hostUid,
      messageId: messageId,
      chatMessage: true,
      data: {
        'senderUid': sender.uid,
        'senderName': Phase2Service.safeName(sender.nickname),
        'senderCountry': _messageCountry(sender.country),
        'senderLevel': sender.level.clamp(1, 100),
        'vipTier': sender.vipTier.clamp(0, 8),
        'goldenId': sender.goldenId,
        'senderTags': rulesTags(sender.tags),
        'senderZomeoId': sender.zomeoId,
        'svipTier': sender.svipTier.clamp(0, 5),
        // Sender identity on the message itself: the receiver's
        // chat card must show frame/DP even before the sender
        // appears in their members list (or after they leave).
        'equippedFrameId': safeEquippedId(sender.equippedFrameId),
        'equippedMicWaveId': safeEquippedId(sender.equippedMicWaveId),
        'equippedVehicleId': safeEquippedId(sender.equippedVehicleId),
        'equippedEntryId': safeEquippedId(sender.equippedEntryId),
        'avatarUrl': Phase2Service.safeAvatarUrl(sender.avatarUrl),
        'text': clean.length > 500 ? clean.substring(0, 500) : clean,
        'type': 'text',
        if (replyToSender.isNotEmpty && replyToText.isNotEmpty) ...{
          'replyToId': replyToId.length > 120
              ? replyToId.substring(0, 120)
              : replyToId,
          'replyToSender': Phase2Service.safeName(replyToSender),
          'replyToText': replyToText.length > 200
              ? replyToText.substring(0, 200)
              : replyToText,
        },
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  Future<void> sendImageMessage({
    required String roomId,
    required UserProfile sender,
    required String imageUrl,
    String hostUid = '',
    String messageId = '',
  }) async {
    await _writeMessageWithRepair(
      roomId: roomId,
      sender: sender,
      hostUid: hostUid,
      messageId: messageId,
      chatMessage: true,
      data: {
        'senderUid': sender.uid,
        'senderName': Phase2Service.safeName(sender.nickname),
        'senderCountry': _messageCountry(sender.country),
        'senderLevel': sender.level.clamp(1, 100),
        'vipTier': sender.vipTier.clamp(0, 8),
        'goldenId': sender.goldenId,
        'senderTags': rulesTags(sender.tags),
        'senderZomeoId': sender.zomeoId,
        'svipTier': sender.svipTier.clamp(0, 5),
        'equippedFrameId': safeEquippedId(sender.equippedFrameId),
        'equippedMicWaveId': safeEquippedId(sender.equippedMicWaveId),
        'equippedVehicleId': safeEquippedId(sender.equippedVehicleId),
        'equippedEntryId': safeEquippedId(sender.equippedEntryId),
        'avatarUrl': Phase2Service.safeAvatarUrl(sender.avatarUrl),
        'text': '[Image]',
        'type': 'image',
        'imageUrl': imageUrl,
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }

  /// Chat-mute / unmute a room member. Hierarchy is enforced by
  /// Firestore rules (actor rank must be above the target rank).
  Future<void> setChatMuted({
    required String roomId,
    required String uid,
    required bool chatMuted,
  }) async {
    await _rooms.doc(roomId).collection('members').doc(uid).update({
      'chatMuted': chatMuted,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Kick a member out of the room. They cannot rejoin for
  /// [RoomModeration.kickRejoinBlock]; the kickedUsers doc is what
  /// join + rules check, so deleting the member doc cannot bypass it.
  Future<DateTime> kickMember({
    required String roomId,
    required String uid,
    required String nickname,
    required String kickedBy,
  }) async {
    final kickedUntil = DateTime.now().add(RoomModeration.kickRejoinBlock);
    final roomRef = _rooms.doc(roomId);
    final batch = firestore.batch();
    batch.set(roomRef.collection('kickedUsers').doc(uid), {
      'uid': uid,
      'nickname': Phase2Service.safeName(nickname),
      'kickedBy': kickedBy,
      'createdAt': FieldValue.serverTimestamp(),
      'kickedUntil': Timestamp.fromDate(kickedUntil),
    });
    batch.update(roomRef.collection('members').doc(uid), {
      'online': false,
      'seatIndex': -1,
      'muted': true,
      'seatSinceAt': null,
      'seatRequestIndex': -1,
      'seatInviteIndex': -1,
      'seatInviteFromUid': '',
      'reactionEmoji': '',
      'reactionAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    await _bumpOnlineCount(roomId, -1);
    return kickedUntil;
  }

  Future<void> clearChat({
    required String roomId,
    required UserProfile sender,
    String hostUid = '',
  }) async {
    final name = Phase2Service.safeName(sender.nickname);
    // Not a chat message: a chat-muted host must still be able to
    // clear. Who may clear (host and above) is enforced by rules.
    await _writeMessageWithRepair(
      roomId: roomId,
      sender: sender,
      hostUid: hostUid,
      messageId: '',
      chatMessage: false,
      data: {
        'senderUid': sender.uid,
        'senderName': name,
        'senderCountry': _messageCountry(sender.country),
        'senderLevel': sender.level.clamp(1, 100),
        'vipTier': sender.vipTier.clamp(0, 8),
        'goldenId': sender.goldenId,
        'senderTags': rulesTags(sender.tags),
        'senderZomeoId': sender.zomeoId,
        'svipTier': sender.svipTier.clamp(0, 5),
        'text': '$name cleared the room chat',
        'type': 'system',
        'createdAt': FieldValue.serverTimestamp(),
      },
    );
  }
}
