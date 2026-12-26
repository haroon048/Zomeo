import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

class SocialService {
  SocialService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      firestore.collection('users');

  Future<List<UserProfile>> searchUsers(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    final snapshot = await _users
        .where('nicknameLower', isGreaterThanOrEqualTo: q)
        .where('nicknameLower', isLessThan: '$q\uf8ff')
        .limit(30)
        .get();
    return snapshot.docs
        .map((doc) => UserProfile.fromMap(doc.id, doc.data()))
        .where((profile) => profile.nickname.trim().isNotEmpty)
        .toList();
  }

  Future<List<UserProfile>> profilesByIds(List<String> uids) async {
    final profiles = <UserProfile>[];
    for (final uid in uids.take(50)) {
      final snapshot = await _users.doc(uid).get();
      if (snapshot.exists && snapshot.data() != null) {
        profiles.add(UserProfile.fromMap(uid, snapshot.data()!));
      }
    }
    return profiles;
  }

  Stream<Set<String>> followingIdsStream(String uid) {
    return _users
        .doc(uid)
        .collection('following')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Stream<Set<String>> followerIdsStream(String uid) {
    return _users
        .doc(uid)
        .collection('followers')
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
  }

  Stream<int> followingCountStream(String uid) =>
      followingIdsStream(uid).map((ids) => ids.length);

  Stream<int> followersCountStream(String uid) =>
      followerIdsStream(uid).map((ids) => ids.length);

  /// Rooms this account pinned. Stored under the user document so the
  /// pins follow the account across reinstalls and devices.
  /// Pinned room ids, most recently pinned first.
  Stream<List<String>> pinnedRoomIdsStream(String uid) {
    return _users.doc(uid).collection('pinnedRooms').snapshots().map((
      snapshot,
    ) {
      final docs = [...snapshot.docs]
        ..sort((a, b) {
          final at = a.data()['createdAt'];
          final bt = b.data()['createdAt'];
          // A just-pinned room has a pending server timestamp: newest.
          if (at is! Timestamp) return -1;
          if (bt is! Timestamp) return 1;
          return bt.compareTo(at);
        });
      return docs.map((doc) => doc.id).toList();
    });
  }

  Future<void> pinRoom(String uid, String roomId) async {
    if (uid.isEmpty || roomId.isEmpty) return;
    await _users.doc(uid).collection('pinnedRooms').doc(roomId).set({
      'roomId': roomId,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unpinRoom(String uid, String roomId) async {
    if (uid.isEmpty || roomId.isEmpty) return;
    await _users.doc(uid).collection('pinnedRooms').doc(roomId).delete();
  }

  /// Rooms the Global Manager pinned for everyone. Every signed-in
  /// account streams this list, so a global pin stays on top of
  /// everyone's home list. Most recently pinned first.
  Stream<List<String>> globalPinnedRoomIdsStream() {
    return firestore.collection('globalPinnedRooms').snapshots().map((
      snapshot,
    ) {
      final docs = [...snapshot.docs]
        ..sort((a, b) {
          final at = a.data()['createdAt'];
          final bt = b.data()['createdAt'];
          // A just-pinned room has a pending server timestamp: newest.
          if (at is! Timestamp) return -1;
          if (bt is! Timestamp) return 1;
          return bt.compareTo(at);
        });
      return docs.map((doc) => doc.id).toList();
    });
  }

  Future<void> pinRoomGlobally(String uid, String roomId) async {
    if (uid.isEmpty || roomId.isEmpty) return;
    await firestore.collection('globalPinnedRooms').doc(roomId).set({
      'roomId': roomId,
      'pinnedBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unpinRoomGlobally(String roomId) async {
    if (roomId.isEmpty) return;
    await firestore.collection('globalPinnedRooms').doc(roomId).delete();
  }

  Future<void> follow(
    String myUid,
    String targetUid, {
    UserProfile? actor,
  }) async {
    if (myUid.isEmpty || targetUid.isEmpty || myUid == targetUid) return;
    final batch = firestore.batch();
    batch.set(_users.doc(myUid).collection('following').doc(targetUid), {
      'targetUid': targetUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.set(_users.doc(targetUid).collection('followers').doc(myUid), {
      'followerUid': myUid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    var followerNews = true;
    if (actor != null && actor.uid == myUid) {
      try {
        final target = await _users.doc(targetUid).get();
        final settings = target.data()?['settings'];
        if (settings is Map && settings['newFollowersNews'] == false) {
          followerNews = false;
        }
      } catch (_) {}
    }
    if (actor != null && actor.uid == myUid && followerNews) {
      batch.set(
        firestore
            .collection('notifications')
            .doc(targetUid)
            .collection('items')
            .doc(),
        {
          'recipientUid': targetUid,
          'actorUid': actor.uid,
          'actorName': actor.nickname,
          'type': 'follow',
          'title': 'New follower',
          'body': '${actor.nickname} started following you.',
          'relatedId': actor.uid,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
    }
    await batch.commit();
  }

  Future<void> unfollow(String myUid, String targetUid) async {
    if (myUid.isEmpty || targetUid.isEmpty || myUid == targetUid) return;
    final batch = firestore.batch();
    batch.delete(_users.doc(myUid).collection('following').doc(targetUid));
    batch.delete(_users.doc(targetUid).collection('followers').doc(myUid));
    await batch.commit();
  }
}
