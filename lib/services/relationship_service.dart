import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/relationship_model.dart';
import '../models/user_profile.dart';

class RelationshipService {
  RelationshipService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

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
    return _relationships.where('type', isEqualTo: 'cp').snapshots().map((
      snapshot,
    ) {
      final uids = <String>{};
      for (final doc in snapshot.docs) {
        final record = RelationshipRecord.fromMap(doc.id, doc.data());
        if (record.isActive) uids.addAll(record.members);
      }
      return uids;
    });
  }

  Stream<UserProfile?> profileStream(String uid) {
    if (uid.isEmpty) return Stream.value(null);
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
      throw StateError('Apne aap ko relationship request nahi bhej sakte.');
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
          'Ye ${type.label} slot pehle se occupied hai ya request pending hai.',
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
      body: '${me.nickname} ne aap ko ${type.label} request bheji hai.',
      relatedId: id,
    );
  }

  Future<void> accept({
    required UserProfile me,
    required RelationshipRecord record,
  }) async {
    if (!record.involves(me.uid) || record.requestedBy == me.uid) {
      throw StateError('Ye request sirf doosra user accept kar sakta hai.');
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
        throw StateError('Ye relationship request ab available nahi hai.');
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
      body:
          '${me.nickname} ne aap ki ${record.type.label} request accept kar li hai.',
      relatedId: record.id,
    );
  }

  Future<void> remove({
    required String myUid,
    required RelationshipRecord record,
  }) async {
    if (!record.involves(myUid)) {
      throw StateError('Sirf relationship members ye action kar sakte hain.');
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
        throw StateError('Sirf relationship members ye action kar sakte hain.');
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
