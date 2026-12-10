import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/admin_user.dart';
import '../models/application_item.dart';
import '../models/moderation_status.dart';
import '../models/report_item.dart';
import '../models/room_model.dart';
import '../models/support_message.dart';
import '../models/user_profile.dart';
import '../models/withdrawal_request.dart';

class Phase5Service {
  Phase5Service({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (value is Timestamp) return MapEntry(key, value.toDate());
      return MapEntry(key, value);
    });
  }

  Stream<AdminUser?> adminStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(null);
    return firestore.collection('adminUsers').doc(uid).snapshots().map((
      snapshot,
    ) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      final admin = AdminUser.fromMap(snapshot.id, snapshot.data()!);
      return admin.isAdmin ? admin : null;
    });
  }

  Stream<ModerationStatus> moderationStream(String uid) {
    if (!isReady || uid.isEmpty) {
      return Stream.value(ModerationStatus(uid: uid));
    }
    return firestore.collection('moderation').doc(uid).snapshots().map((
      snapshot,
    ) {
      if (!snapshot.exists || snapshot.data() == null) {
        return ModerationStatus(uid: uid);
      }
      return ModerationStatus.fromMap(
        snapshot.id,
        _withDates(snapshot.data()!),
      );
    });
  }

  Stream<List<ReportItem>> reportsStream() {
    if (!isReady) return Stream.value([]);
    return firestore.collection('reports').limit(100).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) => ReportItem.fromMap(doc.id, _withDates(doc.data())))
          .toList();
      items.sort((a, b) {
        final aOpen = a.status == 'open' ? 0 : 1;
        final bOpen = b.status == 'open' ? 0 : 1;
        if (aOpen != bOpen) return aOpen.compareTo(bOpen);
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Future<void> reviewReport({
    required String reportId,
    required String adminUid,
    required String status,
  }) {
    return firestore.collection('reports').doc(reportId).update({
      'status': status,
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SupportMessage>> supportQueueStream() {
    if (!isReady) return Stream.value([]);
    return firestore.collection('supportMessages').limit(100).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) => SupportMessage.fromMap(doc.id, _withDates(doc.data())))
          .toList();
      items.sort((a, b) {
        final aOpen = a.status == 'open' ? 0 : 1;
        final bOpen = b.status == 'open' ? 0 : 1;
        if (aOpen != bOpen) return aOpen.compareTo(bOpen);
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Future<void> replySupport({
    required SupportMessage message,
    required UserProfile admin,
    required String reply,
    required bool close,
  }) async {
    final clean = reply.trim();
    final batch = firestore.batch();
    batch.update(firestore.collection('supportMessages').doc(message.id), {
      'status': close ? 'closed' : 'replied',
      'reply': clean.length > 500 ? clean.substring(0, 500) : clean,
      'repliedBy': admin.uid,
      'repliedAt': FieldValue.serverTimestamp(),
    });
    if (clean.isNotEmpty && message.senderUid.isNotEmpty) {
      final ref = firestore
          .collection('notifications')
          .doc(message.senderUid)
          .collection('items')
          .doc();
      batch.set(ref, {
        'recipientUid': message.senderUid,
        'actorUid': admin.uid,
        'actorName': 'Zomeo Support',
        'type': 'support_reply',
        'title': 'Support reply',
        'body': clean.length > 180 ? clean.substring(0, 180) : clean,
        'relatedId': message.id,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<List<UserProfile>> searchUsers(String query) async {
    if (!isReady) return [];
    final clean = query.trim().toLowerCase();
    if (clean.isEmpty) return [];
    final snapshot = await firestore
        .collection('users')
        .where('nicknameLower', isGreaterThanOrEqualTo: clean)
        .where('nicknameLower', isLessThan: '$clean\uf8ff')
        .limit(20)
        .get();
    return snapshot.docs
        .map((doc) => UserProfile.fromMap(doc.id, doc.data()))
        .toList();
  }

  Future<ModerationStatus> moderationFor(String uid) async {
    final snapshot = await firestore.collection('moderation').doc(uid).get();
    if (!snapshot.exists || snapshot.data() == null) {
      return ModerationStatus(uid: uid);
    }
    return ModerationStatus.fromMap(snapshot.id, _withDates(snapshot.data()!));
  }

  Future<void> suspendUser({
    required String targetUid,
    required String adminUid,
    required String reason,
    required int days,
  }) {
    final clean = reason.trim();
    return firestore.collection('moderation').doc(targetUid).set({
      'uid': targetUid,
      'status': 'suspended',
      'reason': clean.length > 240 ? clean.substring(0, 240) : clean,
      'suspendedBy': adminUid,
      'suspendedAt': FieldValue.serverTimestamp(),
      'suspendedUntil': days <= 0
          ? null
          : Timestamp.fromDate(DateTime.now().add(Duration(days: days))),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> unsuspendUser({
    required String targetUid,
    required String adminUid,
  }) {
    return firestore.collection('moderation').doc(targetUid).set({
      'uid': targetUid,
      'status': 'active',
      'reason': '',
      'suspendedBy': adminUid,
      'suspendedAt': FieldValue.serverTimestamp(),
      'suspendedUntil': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<RoomModel>> roomsStream() {
    if (!isReady) return Stream.value([]);
    return firestore.collection('rooms').limit(50).snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => RoomModel.fromMap(doc.id, _withDates(doc.data())))
          .toList();
    });
  }

  Future<void> deleteRoom(String roomId) {
    return firestore.collection('rooms').doc(roomId).delete();
  }

  Future<void> deleteMoment(String momentId) {
    return firestore.collection('moments').doc(momentId).delete();
  }

  Stream<List<WithdrawalRequest>> myWithdrawalsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('withdrawalRequests')
        .where('uid', isEqualTo: uid)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map(
                (doc) =>
                    WithdrawalRequest.fromMap(doc.id, _withDates(doc.data())),
              )
              .toList();
          items.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return items;
        });
  }

  Stream<List<WithdrawalRequest>> withdrawalQueueStream() {
    if (!isReady) return Stream.value([]);
    return firestore
        .collection('withdrawalRequests')
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map(
                (doc) =>
                    WithdrawalRequest.fromMap(doc.id, _withDates(doc.data())),
              )
              .toList();
          items.sort((a, b) {
            final aPending = a.status == 'pending' ? 0 : 1;
            final bPending = b.status == 'pending' ? 0 : 1;
            if (aPending != bPending) return aPending.compareTo(bPending);
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return items;
        });
  }

  Future<void> createWithdrawal({
    required UserProfile profile,
    required int beansAmount,
    required String method,
    required String accountLastDigits,
    required String accountTitle,
  }) {
    return firestore.collection('withdrawalRequests').add({
      'uid': profile.uid,
      'nickname': profile.nickname,
      'beansAmount': beansAmount,
      'method': method,
      'accountLastDigits': accountLastDigits.trim(),
      'accountTitle': accountTitle.trim(),
      'status': 'pending',
      'adminNote': '',
      'reviewedBy': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> reviewWithdrawal({
    required String requestId,
    required String adminUid,
    required String status,
    required String note,
  }) {
    final clean = note.trim();
    return firestore.collection('withdrawalRequests').doc(requestId).update({
      'status': status,
      'adminNote': clean.length > 240 ? clean.substring(0, 240) : clean,
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveAvatarUrl(String uid, String avatarUrl) {
    return firestore.collection('users').doc(uid).update({
      'avatarUrl': avatarUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> submitApplication({
    required UserProfile profile,
    required String type,
    required String name,
    required String phone,
    String agencyName = '',
  }) {
    return firestore
        .collection('applications')
        .doc('${profile.uid}_$type')
        .set({
          'uid': profile.uid,
          'type': type,
          'name': name.trim(),
          'phone': phone.trim(),
          'agencyName': agencyName.trim(),
          'status': 'pending',
          'reviewedBy': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Stream<List<ApplicationItem>> myApplicationsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('applications')
        .where('uid', isEqualTo: uid)
        .limit(10)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    ApplicationItem.fromMap(doc.id, _withDates(doc.data())),
              )
              .toList(),
        );
  }

  Stream<List<ApplicationItem>> applicationsQueueStream() {
    if (!isReady) return Stream.value([]);
    return firestore.collection('applications').limit(100).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) => ApplicationItem.fromMap(doc.id, _withDates(doc.data())))
          .toList();
      items.sort((a, b) {
        final aPending = a.status == 'pending' ? 0 : 1;
        final bPending = b.status == 'pending' ? 0 : 1;
        if (aPending != bPending) return aPending.compareTo(bPending);
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Future<void> reviewApplication({
    required String applicationId,
    required String adminUid,
    required String status,
  }) {
    return firestore.collection('applications').doc(applicationId).update({
      'status': status,
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> saveAvatarPreset(String uid, String presetId) {
    return firestore.collection('users').doc(uid).update({
      'avatarPreset': presetId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
