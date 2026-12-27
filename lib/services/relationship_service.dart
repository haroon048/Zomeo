import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/relationship_model.dart';
import '../models/user_profile.dart';

class RelationshipService {
  RelationshipService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  bool get isReady => _firestore != null || Firebase.apps.isNotEmpty;

  CollectionReference<Map<String, dynamic>> get _relationships =>
      firestore.collection('relationships');

  CollectionReference<Map<String, dynamic>> get _members =>
      firestore.collection('relationshipMembers');

  static List<String> sortedPair(String a, String b) => [a, b]..sort();

  static String relationshipId(RelationshipType type, String a, String b) {
    final pair = sortedPair(a, b);
    return '${type.id}_${pair[0]}_${pair[1]}';
  }

  static String memberId(RelationshipType type, String uid) =>
      '${type.id}_$uid';

  Stream<List<RelationshipRecord>> relationshipsStream(String uid) {
    if (uid.isEmpty) return Stream.value(const []);
    return _relationships
        .where('members', arrayContains: uid)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => RelationshipRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<Set<String>> activeCpUidsStream() {
    return _relationships
        .where('type', isEqualTo: 'cp')
        .limit(200)
        .snapshots()
        .map((snapshot) {
          final uids = <String>{};
          for (final doc in snapshot.docs) {
            final record = RelationshipRecord.fromMap(doc.id, doc.data());
            if (record.isActive) uids.addAll(record.members);
          }
          return uids;
        });
  }

  /// Active CP partner map from records: uid -> partner uid,
  /// only for [uids] (the seated users). Pending/removed
  /// records never produce a partner.
  static Map<String, String> cpPartnersFromRecords(
    Iterable<RelationshipRecord> records,
    Set<String> uids,
  ) {
    final partners = <String, String>{};
    for (final record in records) {
      if (record.type != RelationshipType.cp ||
          !record.isActive ||
          record.members.length < 2) {
        continue;
      }
      final a = record.members[0];
      final b = record.members[1];
      // A self-pair or a second legacy active record for the
      // same ID never replaces the first partner, so the seat
      // heart/frame cannot flip between two partners.
      if (a == b) continue;
      if (uids.contains(a)) partners.putIfAbsent(a, () => b);
      if (uids.contains(b)) partners.putIfAbsent(b, () => a);
    }
    return partners;
  }

  /// Active CP partners for the seated [uids] only.
  ///
  /// The old query read the first 200 CP relationships in the
  /// whole app: once more couples existed, a seated couple
  /// could be missing on other phones and their CP frame never
  /// showed. Querying by seated members (chunked for the
  /// arrayContainsAny limit) always finds the couple in this
  /// room, and accept/remove updates stream in at once.
  Stream<Map<String, String>> activeCpPartnerStreamForUids(
    Iterable<String> uids,
  ) {
    final seated = uids.where((uid) => uid.isNotEmpty).toSet();
    if (!isReady || seated.isEmpty) {
      return Stream.value(const <String, String>{});
    }
    final chunks = <List<String>>[];
    final list = seated.toList()..sort();
    for (var i = 0; i < list.length; i += 30) {
      chunks.add(list.sublist(i, i + 30 > list.length ? list.length : i + 30));
    }
    late StreamController<Map<String, String>> controller;
    final subs = <StreamSubscription<dynamic>>[];
    final chunkMaps = <int, Map<String, String>>{};
    controller = StreamController<Map<String, String>>(
      onListen: () {
        for (var i = 0; i < chunks.length; i++) {
          final index = i;
          subs.add(
            _relationships
                .where('members', arrayContainsAny: chunks[index])
                .snapshots()
                .listen(
                  (snapshot) {
                    chunkMaps[index] = cpPartnersFromRecords(
                      snapshot.docs.map(
                        (doc) => RelationshipRecord.fromMap(doc.id, doc.data()),
                      ),
                      seated,
                    );
                    if (!controller.isClosed) {
                      controller.add({
                        for (final map in chunkMaps.values) ...map,
                      });
                    }
                  },
                  onError: (Object error, StackTrace stack) {
                    if (!controller.isClosed) {
                      controller.addError(error, stack);
                    }
                  },
                ),
          );
        }
      },
      onCancel: () async {
        for (final sub in subs) {
          await sub.cancel();
        }
        subs.clear();
      },
    );
    return controller.stream;
  }

  Stream<List<RelationshipRecord>> cpRankingStream() {
    if (!isReady) return Stream.value(const []);
    return _relationships
        .where('type', isEqualTo: 'cp')
        .limit(200)
        .snapshots()
        .map((snapshot) {
          final records = snapshot.docs
              .map((doc) => RelationshipRecord.fromMap(doc.id, doc.data()))
              .where((record) => record.isActive && record.members.length >= 2)
              .toList();
          records.sort((a, b) {
            final aDate = a.acceptedAt ?? a.createdAt;
            final bDate = b.acceptedAt ?? b.createdAt;
            if (aDate == null && bDate == null) return 0;
            if (aDate == null) return 1;
            if (bDate == null) return -1;
            return aDate.compareTo(bDate);
          });
          return records;
        });
  }

  // One shared, replaying profile stream per uid for the real
  // Firestore. Screens create RelationshipService() inside
  // build(), so an uncached stream resubscribed on every rebuild
  // and each row (rankings/family/moments/chat) paid its own
  // listener; a frame equip/unequip then flickered or arrived
  // late on the other phone. The last profile replays to a new
  // listener at once, and the Firestore listener stops when the
  // last row leaves, so quota is not held open.
  static final Map<String, _CachedProfileStream> _profileStreams = {};

  Stream<UserProfile?> profileStream(String uid) {
    if (uid.isEmpty || !isReady) return Stream.value(null);
    Stream<UserProfile?> source() =>
        firestore.collection('users').doc(uid).snapshots().map((doc) {
          final data = doc.data();
          return data == null ? null : UserProfile.fromMap(doc.id, data);
        });
    // Injected (test) Firestore instances never share the cache.
    if (_firestore != null) return source();
    return _profileStreams
        .putIfAbsent(uid, () => _CachedProfileStream(source))
        .stream;
  }

  Future<void> request({
    required UserProfile me,
    required UserProfile target,
    required RelationshipType type,
  }) async {
    if (me.uid.isEmpty || target.uid.isEmpty || me.uid == target.uid) {
      throw StateError('You cannot send a relationship request to yourself.');
    }
    final pair = sortedPair(me.uid, target.uid);
    final id = relationshipId(type, me.uid, target.uid);
    final relationshipRef = _relationships.doc(id);
    final myLockRef = _members.doc(memberId(type, me.uid));
    final targetLockRef = _members.doc(memberId(type, target.uid));

    await firestore.runTransaction((transaction) async {
      final relationship = await transaction.get(relationshipRef);
      final myLock = await transaction.get(myLockRef);
      final targetLock = await transaction.get(targetLockRef);
      if (relationship.exists || myLock.exists || targetLock.exists) {
        throw StateError(
          'This ${type.label} slot is already occupied, or a request is pending.',
        );
      }
      final now = FieldValue.serverTimestamp();
      transaction.set(relationshipRef, {
        'type': type.id,
        'members': pair,
        'memberA': pair[0],
        'memberB': pair[1],
        'requestedBy': me.uid,
        'status': 'pending',
        'createdAt': now,
        'acceptedAt': null,
        'updatedAt': now,
      });
      transaction.set(myLockRef, {
        'relationshipId': id,
        'type': type.id,
        'uid': me.uid,
        'partnerUid': target.uid,
        'status': 'pending',
        'updatedAt': now,
      });
      transaction.set(targetLockRef, {
        'relationshipId': id,
        'type': type.id,
        'uid': target.uid,
        'partnerUid': me.uid,
        'status': 'pending',
        'updatedAt': now,
      });
    });

    await _notify(
      actor: me,
      recipientUid: target.uid,
      type: 'relationship_request',
      title: '${type.label} request',
      body: '${me.nickname} sent you a ${type.label} request.',
      relatedId: id,
    );
  }

  Future<void> accept({
    required UserProfile me,
    required RelationshipRecord record,
  }) async {
    if (!record.involves(me.uid) || record.requestedBy == me.uid) {
      throw StateError('Only the other user can accept this request.');
    }
    final partnerUid = record.partnerFor(me.uid);
    final relationshipRef = _relationships.doc(record.id);
    final myLockRef = _members.doc(memberId(record.type, me.uid));
    final partnerLockRef = _members.doc(memberId(record.type, partnerUid));

    await firestore.runTransaction((transaction) async {
      final relationship = await transaction.get(relationshipRef);
      final myLock = await transaction.get(myLockRef);
      final partnerLock = await transaction.get(partnerLockRef);
      final data = relationship.data();
      if (!relationship.exists ||
          data?['status'] != 'pending' ||
          data?['requestedBy'] == me.uid ||
          !myLock.exists ||
          !partnerLock.exists) {
        throw StateError('This relationship request is no longer available.');
      }
      final now = FieldValue.serverTimestamp();
      transaction.update(relationshipRef, {
        'status': 'active',
        'acceptedAt': now,
        'updatedAt': now,
      });
      transaction.update(myLockRef, {'status': 'active', 'updatedAt': now});
      transaction.update(partnerLockRef, {
        'status': 'active',
        'updatedAt': now,
      });
    });

    await _notify(
      actor: me,
      recipientUid: partnerUid,
      type: 'relationship_accepted',
      title: '${record.type.label} accepted',
      body: '${me.nickname} accepted your ${record.type.label} request.',
      relatedId: record.id,
    );
  }

  Future<void> remove({
    required String myUid,
    required RelationshipRecord record,
  }) async {
    if (!record.involves(myUid)) {
      throw StateError('Only relationship members can perform this action.');
    }
    final partnerUid = record.partnerFor(myUid);
    final relationshipRef = _relationships.doc(record.id);
    final myLockRef = _members.doc(memberId(record.type, myUid));
    final partnerLockRef = _members.doc(memberId(record.type, partnerUid));

    await firestore.runTransaction((transaction) async {
      final relationship = await transaction.get(relationshipRef);
      await transaction.get(myLockRef);
      await transaction.get(partnerLockRef);
      if (!relationship.exists) return;
      final members = relationship.data()?['members'];
      if (members is! List || !members.contains(myUid)) {
        throw StateError('Only relationship members can perform this action.');
      }
      transaction.delete(relationshipRef);
      transaction.delete(myLockRef);
      transaction.delete(partnerLockRef);
    });
  }

  Future<void> _notify({
    required UserProfile actor,
    required String recipientUid,
    required String type,
    required String title,
    required String body,
    required String relatedId,
  }) async {
    try {
      await firestore
          .collection('notifications')
          .doc(recipientUid)
          .collection('items')
          .doc()
          .set({
            'recipientUid': recipientUid,
            'actorUid': actor.uid,
            'actorName': actor.nickname,
            'type': type,
            'title': title,
            'body': body,
            'relatedId': relatedId,
            'read': false,
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }
}

class _CachedProfileStream {
  _CachedProfileStream(this._source) {
    _controller = StreamController<UserProfile?>.broadcast(
      onListen: _start,
      onCancel: _stop,
    );
  }

  final Stream<UserProfile?> Function() _source;
  late final StreamController<UserProfile?> _controller;
  StreamSubscription<UserProfile?>? _subscription;
  UserProfile? _last;
  bool _hasValue = false;

  Stream<UserProfile?> get stream => _controller.stream;

  void _start() {
    if (_hasValue) {
      scheduleMicrotask(() {
        if (_controller.hasListener) _controller.add(_last);
      });
    }
    _subscription ??= _source().listen(
      (profile) {
        _last = profile;
        _hasValue = true;
        if (_controller.hasListener) _controller.add(profile);
      },
      onError: (Object error, StackTrace stack) {
        // Drop the dead listener so the next row to listen
        // retries instead of replaying this error forever.
        _subscription?.cancel();
        _subscription = null;
        _hasValue = false;
        _last = null;
        if (_controller.hasListener) _controller.addError(error, stack);
      },
    );
  }

  void _stop() {
    _subscription?.cancel();
    _subscription = null;
    _hasValue = false;
    _last = null;
  }
}
