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

  /// Active CP partner for every CP member: uid -> partner uid.
  /// The room uses this so the CP frame/heart shows only when
  /// BOTH partners are seated on mic together, never for a CP
  /// user sitting alone.
  Stream<Map<String, String>> activeCpPartnerStream() {
    return _relationships
        .where('type', isEqualTo: 'cp')
        .limit(200)
        .snapshots()
        .map((snapshot) {
          final partners = <String, String>{};
          for (final doc in snapshot.docs) {
            final record = RelationshipRecord.fromMap(doc.id, doc.data());
            if (!record.isActive || record.members.length < 2) continue;
            partners[record.members[0]] = record.members[1];
            partners[record.members[1]] = record.members[0];
          }
          return partners;
        });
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

  Stream<UserProfile?> profileStream(String uid) {
    if (uid.isEmpty || !isReady) return Stream.value(null);
    return firestore.collection('users').doc(uid).snapshots().map((doc) {
      final data = doc.data();
      return data == null ? null : UserProfile.fromMap(doc.id, data);
    });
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
