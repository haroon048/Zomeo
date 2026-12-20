import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:math' as math;

import '../models/chat_message.dart';
import '../models/room_member.dart';
import '../models/room_model.dart';
import '../data/economy_catalog.dart';
import '../data/emoji_reactions.dart';
import '../models/user_profile.dart';
import 'phase2_service.dart';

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
          (snapshot) => snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            final created = data['createdAt'];
            if (created is Timestamp) data['createdAt'] = created.toDate();
            return RoomModel.fromMap(doc.id, data);
          }).toList(),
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
        return byNumber.docs.map(_roomFromSnapshot).toList();
      }
    }
    final snapshot = await _rooms
        .where('titleLower', isGreaterThanOrEqualTo: q)
        .where('titleLower', isLessThan: '$q\uf8ff')
        .limit(30)
        .get();
    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(doc.data());
      final created = data['createdAt'];
      if (created is Timestamp) data['createdAt'] = created.toDate();
      return RoomModel.fromMap(doc.id, data);
    }).toList();
  }

  Future<RoomModel> createRoom({
    required UserProfile host,
    required String title,
    required String category,
    required bool isLocked,
    required bool isVideo,
    required int themeIndex,
  }) async {
    final cleanTitle = title.trim();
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
            'isVideo': isVideo,
            'isLocked': isLocked,
            'onlineCount': 0,
            'heat': 0,
            'giftCoinsTotal': 0,
            'lastGiftTransactionId': '',
            'seatLocks': List<bool>.filled(15, false),
            'announcement': 'Welcome! Tell people what your room is about.',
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
        ? 'Zomeo user'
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
          transaction.update(roomRef, {
            'roomNumber': number,
            'hostZomeoId': owner.zomeoId,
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
    if (isLocked != null) data['isLocked'] = isLocked;
    return _rooms.doc(roomId).update(data);
  }

  static String safeEquippedId(String id) {
    return EconomyCatalog.storeItemById(id) == null ? '' : id;
  }

  Future<void> joinRoom(RoomModel room, UserProfile profile) {
    final key = '${room.id}_${profile.uid}';
    final running = _joinInFlight[key];
    if (running != null) return running;
    final future = _joinRoom(room, profile);
    _joinInFlight[key] = future;
    return future.whenComplete(() => _joinInFlight.remove(key));
  }

  /// The only fields the currently published member-create rule allows.
  /// Join writes exactly these first; everything cosmetic is best-effort
  /// afterwards so a rules/client skew can never block entry again.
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
    return <String, dynamic>{
      'uid': profile.uid,
      'nickname': Phase2Service.safeName(profile.nickname),
      'country': country.isEmpty
          ? 'PK'
          : country.substring(0, country.length > 8 ? 8 : country.length),
      'level': profile.level.clamp(1, 100),
      'zomeoId': profile.zomeoId,
      if (includeRole) 'role': isHost ? 'host' : 'member',
      'seatIndex': seatIndex,
      'muted': muted,
      'online': true,
      'liveSeconds': liveSeconds < 0 ? 0 : liveSeconds,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> _joinRoom(RoomModel room, UserProfile profile) async {
    final roomRef = _rooms.doc(room.id);
    final memberRef = roomRef.collection('members').doc(profile.uid);
    var wasOnline = false;
    var keptSeat = -1;
    var keptMuted = true;
    Map<String, dynamic> existing = const {};

    // Core presence only, in its own transaction. No room-doc write, no
    // profile pointer, no entrance message, no cosmetic field in here:
    // none of those may fail the join.
    await firestore.runTransaction((transaction) async {
      final member = await transaction.get(memberRef);
      final roomSnapshot = await transaction.get(roomRef);
      if (!roomSnapshot.exists) {
        throw StateError('This room no longer exists.');
      }
      existing = member.data() ?? const <String, dynamic>{};
      wasOnline = member.exists && existing['online'] == true;
      int seatValue(Object? value) {
        final parsed = value is num ? value.toInt() : -1;
        return parsed >= -1 && parsed < 15 ? parsed : -1;
      }

      // Offline members rejoin as listeners; never resurrect an old seat.
      keptSeat = wasOnline ? seatValue(existing['seatIndex']) : -1;
      keptMuted = wasOnline && existing['muted'] is bool
          ? existing['muted'] as bool
          : true;
      final hostUid =
          roomSnapshot.data()?['hostUid']?.toString() ?? room.hostUid;
      transaction.set(
        memberRef,
        coreMemberPayload(
          profile: profile,
          isHost: hostUid == profile.uid,
          // Update rules may pin role to the stored value; only set it
          // on first create.
          includeRole: !member.exists,
          seatIndex: keptSeat,
          muted: keptMuted,
          liveSeconds: (existing['liveSeconds'] as num?)?.toInt() ?? 0,
        ),
        SetOptions(merge: true),
      );
    });

    if (!wasOnline) {
      // Best-effort count; entry must not depend on it.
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
    // Best-effort cosmetic fields in one isolated update. Published
    // rules that do not know these fields reject only this write.
    try {
      final inviteFrom = existing['seatInviteFromUid'];
      await memberRef.update({
        'joinedAt': existing['joinedAt'] ?? FieldValue.serverTimestamp(),
        'lastSeenAt': FieldValue.serverTimestamp(),
        'seatSinceAt': keptSeat >= 0
            ? (existing['seatSinceAt'] ?? FieldValue.serverTimestamp())
            : null,
        'avatarUrl': Phase2Service.safeAvatarUrl(profile.avatarUrl),
        'avatarPreset': profile.avatarPreset,
        'equippedFrameId': safeEquippedId(profile.equippedFrameId),
        'equippedSeatFrameId': safeEquippedId(profile.equippedSeatFrameId),
        'equippedMicWaveId': safeEquippedId(profile.equippedMicWaveId),
        'equippedVehicleId': safeEquippedId(profile.equippedVehicleId),
        'equippedEntryId': safeEquippedId(profile.equippedEntryId),
        'seatRequestIndex': wasOnline
            ? ((existing['seatRequestIndex'] as num?)?.toInt() ?? -1)
            : -1,
        'seatInviteIndex': wasOnline
            ? ((existing['seatInviteIndex'] as num?)?.toInt() ?? -1)
            : -1,
        'seatInviteFromUid':
            wasOnline && inviteFrom is String && inviteFrom.length <= 128
            ? inviteFrom
            : '',
      });
    } catch (_) {}
    try {
      await firestore.collection('users').doc(profile.uid).update({
        'currentRoomId': room.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
    if (!wasOnline) {
      try {
        final window = DateTime.now().millisecondsSinceEpoch ~/ (5 * 60 * 1000);
        await roomRef
            .collection('messages')
            .doc('entrance_${profile.uid}_$window')
            .set({
              'senderUid': profile.uid,
              'senderName': Phase2Service.safeName(profile.nickname),
              'senderCountry': profile.country,
              'senderLevel': profile.level,
              'text':
                  '${Phase2Service.safeName(profile.nickname)} entered the room',
              'type': 'entrance',
              'equippedFrameId': safeEquippedId(profile.equippedFrameId),
              'equippedMicWaveId': safeEquippedId(profile.equippedMicWaveId),
              'equippedVehicleId': safeEquippedId(profile.equippedVehicleId),
              'equippedEntryId': safeEquippedId(profile.equippedEntryId),
              'avatarUrl': Phase2Service.safeAvatarUrl(profile.avatarUrl),
              'createdAt': FieldValue.serverTimestamp(),
            });
      } catch (_) {}
    }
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
      await attempt(true);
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
    try {
      await ref.update({
        'lastSeenAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      await ref.update({'updatedAt': FieldValue.serverTimestamp()});
    }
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
      await attempt(true);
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

  Future<void> updateSeat({
    required String roomId,
    required String uid,
    required int seatIndex,
    required bool muted,
  }) async {
    final ref = _rooms.doc(roomId).collection('members').doc(uid);
    try {
      await ref.update({
        'seatIndex': seatIndex,
        'muted': muted,
        'seatSinceAt': seatIndex >= 0 ? FieldValue.serverTimestamp() : null,
        'lastSeenAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      await ref.update({
        'seatIndex': seatIndex,
        'muted': muted,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  Future<void> updateMemberSeat({
    required String roomId,
    required String uid,
    required int seatIndex,
    required bool muted,
  }) =>
      updateSeat(roomId: roomId, uid: uid, seatIndex: seatIndex, muted: muted);

  Future<void> updateSeatLocks(String roomId, List<bool> locks) {
    return _rooms.doc(roomId).update({
      'seatLocks': locks,
      'updatedAt': FieldValue.serverTimestamp(),
    });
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
              sender: data['senderName'] as String? ?? 'Zomeo user',
              text: data['text'] as String? ?? '',
              isSystem: data['type'] == 'system' || data['type'] == 'entrance',
              isEntrance: data['type'] == 'entrance',
              equippedFrameId: data['equippedFrameId'] as String? ?? '',
              equippedMicWaveId: data['equippedMicWaveId'] as String? ?? '',
              equippedVehicleId: data['equippedVehicleId'] as String? ?? '',
              equippedEntryId: data['equippedEntryId'] as String? ?? '',
              avatarUrl: data['avatarUrl'] as String? ?? '',
              imageUrl: data['imageUrl'] as String? ?? '',
              isMe: data['senderUid'] == myUid,
              createdAt: created is Timestamp ? created.toDate() : null,
            );
          }).toList();
          return messages.reversed.toList();
        });
  }

  Future<void> sendMessage({
    required String roomId,
    required UserProfile sender,
    required String text,
    String hostUid = '',
    String messageId = '',
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final memberRef = _rooms.doc(roomId).collection('members').doc(sender.uid);
    final member = await memberRef.get();
    if (!member.exists || member.data()?['online'] != true) {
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
    }
    final messages = _rooms.doc(roomId).collection('messages');
    final data = {
      'senderUid': sender.uid,
      'senderName': Phase2Service.safeName(sender.nickname),
      'senderCountry': sender.country,
      'senderLevel': sender.level,
      'text': clean.length > 500 ? clean.substring(0, 500) : clean,
      'type': 'text',
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (messageId.isEmpty) {
      await messages.add(data);
    } else {
      await messages.doc(messageId).set(data);
    }
  }

  Future<void> sendImageMessage({
    required String roomId,
    required UserProfile sender,
    required String imageUrl,
    String hostUid = '',
    String messageId = '',
  }) async {
    final memberRef = _rooms.doc(roomId).collection('members').doc(sender.uid);
    final member = await memberRef.get();
    if (!member.exists || member.data()?['online'] != true) {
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
    }
    final messages = _rooms.doc(roomId).collection('messages');
    final data = {
      'senderUid': sender.uid,
      'senderName': Phase2Service.safeName(sender.nickname),
      'senderCountry': sender.country,
      'senderLevel': sender.level,
      'text': '[Image]',
      'type': 'image',
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    };
    if (messageId.isEmpty) {
      await messages.add(data);
    } else {
      await messages.doc(messageId).set(data);
    }
  }

  Future<void> clearChat({
    required String roomId,
    required UserProfile sender,
    String hostUid = '',
  }) async {
    final memberRef = _rooms.doc(roomId).collection('members').doc(sender.uid);
    final member = await memberRef.get();
    if (!member.exists || member.data()?['online'] != true) {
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
    }
    final name = Phase2Service.safeName(sender.nickname);
    await _rooms.doc(roomId).collection('messages').add({
      'senderUid': sender.uid,
      'senderName': name,
      'senderCountry': sender.country,
      'senderLevel': sender.level,
      'text': '$name cleared the room chat',
      'type': 'system',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
