import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/admin_user.dart';
import '../models/application_item.dart';
import '../models/moderation_status.dart';
import '../models/report_item.dart';
import '../models/room_model.dart';
import '../models/support_message.dart';
import '../models/user_profile.dart';
import '../models/wallet_model.dart';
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
    if (clean.isNotEmpty &&
        message.senderUid.isNotEmpty &&
        message.senderUid != admin.uid) {
      final ref = firestore
          .collection('notifications')
          .doc(message.senderUid)
          .collection('items')
          .doc();
      batch.set(ref, {
        'recipientUid': message.senderUid,
        'actorUid': admin.uid,
        'actorName': 'Mini Voice Party Support',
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

  /// Withdrawal requests sent to this Coin Seller account
  /// (20,000 Diamonds = $1). The seller approves after paying
  /// the user, or rejects and the diamonds return.
  Stream<List<WithdrawalRequest>> coinSellerWithdrawalsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('withdrawalRequests')
        .where('coinSellerUid', isEqualTo: uid)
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

  /// Hosts assigned to an agency. A host's `hostAgencyId` holds
  /// either the agency code (`agencyId` on the agency owner's
  /// profile) or the agency owner's uid, depending on how the
  /// panel assigned it, so both values are matched.
  Stream<List<UserProfile>> agencyHostsStream(List<String> agencyCodes) {
    final codes = agencyCodes
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .take(10)
        .toList();
    if (!isReady || codes.isEmpty) return Stream.value([]);
    return firestore
        .collection('users')
        .where('hostAgencyId', whereIn: codes)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final hosts = snapshot.docs
              .map((doc) => UserProfile.fromMap(doc.id, doc.data()))
              .toList();
          hosts.sort(
            (a, b) =>
                a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase()),
          );
          return hosts;
        });
  }

  Future<Map<String, WalletModel>> agencyHostWallets(
    List<String> hostUids,
  ) async {
    if (!isReady || hostUids.isEmpty) return {};
    final snaps = await Future.wait(
      hostUids.map((uid) => firestore.collection('wallets').doc(uid).get()),
    );
    return {
      for (final snap in snaps)
        if (snap.exists && snap.data() != null)
          snap.id: WalletModel.fromMap(snap.id, snap.data()!),
    };
  }

  /// Withdrawal records for the agency's hosts (plus the agency
  /// owner's own records when their uid is included). Firestore
  /// rules only allow this for the agency manager of those hosts.
  Future<List<WithdrawalRequest>> agencyWithdrawals(List<String> uids) async {
    final clean = uids.where((u) => u.isNotEmpty).toSet().toList();
    if (!isReady || clean.isEmpty) return [];
    final items = <WithdrawalRequest>[];
    for (var i = 0; i < clean.length; i += 30) {
      final chunk = clean.sublist(
        i,
        i + 30 > clean.length ? clean.length : i + 30,
      );
      final snap = await firestore
          .collection('withdrawalRequests')
          .where('uid', whereIn: chunk)
          .limit(100)
          .get();
      items.addAll(
        snap.docs.map(
          (doc) => WithdrawalRequest.fromMap(doc.id, _withDates(doc.data())),
        ),
      );
    }
    items.sort((a, b) {
      final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return items;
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
    required UserProfile coinSeller,
  }) async {
    final requestRef = firestore.collection('withdrawalRequests').doc();
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(requestRef.id);
    final notificationRef = firestore
        .collection('notifications')
        .doc(coinSeller.uid)
        .collection('items')
        .doc(requestRef.id);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      if (!wallet.exists) {
        throw StateError('Wallet not found.');
      }
      final beans = (wallet.data()?['beans'] as num?)?.toInt() ?? 0;
      if (beansAmount > beans) {
        throw StateError('Not enough beans.');
      }
      transaction.update(walletRef, {
        'beans': beans - beansAmount,
        'lastTransactionId': requestRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'withdrawal_hold',
        'label': 'Withdrawal hold via Coin Seller',
        'amountCoins': 0,
        'amountBeans': -beansAmount,
        'relatedId': requestRef.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(requestRef, {
        'uid': profile.uid,
        'nickname': profile.nickname,
        'beansAmount': beansAmount,
        'method': method,
        'accountLastDigits': accountLastDigits.trim(),
        'accountTitle': accountTitle.trim(),
        'status': 'pending',
        'adminNote': '',
        'reviewedBy': '',
        'coinSellerUid': coinSeller.uid,
        'coinSellerName': coinSeller.nickname,
        'coinSellerZomeoId': coinSeller.zomeoId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(notificationRef, {
        'recipientUid': coinSeller.uid,
        'actorUid': profile.uid,
        'actorName': profile.nickname,
        'type': 'withdrawal_request',
        'title': 'New withdrawal request',
        'body':
            '${profile.nickname} wants to withdraw $beansAmount '
            'diamonds through your Coin Seller account.',
        'relatedId': requestRef.id,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> reviewWithdrawal({
    required String requestId,
    required String adminUid,
    required String status,
    required String note,
    String ownerUid = '',
    int beansAmount = 0,
  }) async {
    final clean = note.trim();
    final requestRef = firestore
        .collection('withdrawalRequests')
        .doc(requestId);
    if (status != 'rejected' || ownerUid.isEmpty || beansAmount <= 0) {
      await requestRef.update({
        'status': status,
        'adminNote': clean.length > 240 ? clean.substring(0, 240) : clean,
        'reviewedBy': adminUid,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    final walletRef = firestore.collection('wallets').doc(ownerUid);
    final ledgerId = '${requestId}_refund';
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      final request = await transaction.get(requestRef);
      if (!wallet.exists || !request.exists) {
        throw StateError('Withdrawal or wallet not found.');
      }
      if (request.data()?['status'] != 'pending') return;
      final beans = (wallet.data()?['beans'] as num?)?.toInt() ?? 0;
      transaction.update(walletRef, {
        'beans': beans + beansAmount,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': ownerUid,
        'type': 'withdrawal_refund',
        'label': 'Withdrawal rejected, beans returned',
        'amountCoins': 0,
        'amountBeans': beansAmount,
        'relatedId': requestId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(requestRef, {
        'status': status,
        'adminNote': clean.length > 240 ? clean.substring(0, 240) : clean,
        'reviewedBy': adminUid,
        'reviewedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> saveProfileDetails({
    required String uid,
    required String nickname,
    required String bio,
  }) {
    return firestore.collection('users').doc(uid).update({
      'nickname': nickname,
      'nicknameLower': nickname.toLowerCase(),
      'bio': bio,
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
    String invitationCode = '',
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
          'invitationCode': invitationCode.trim(),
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
  }) async {
    final appRef = firestore.collection('applications').doc(applicationId);
    final appSnap = await appRef.get();
    final app = appSnap.data() ?? {};
    final targetUid = app['uid'] as String? ?? '';
    final type = app['type'] as String? ?? '';
    final batch = firestore.batch();
    batch.update(appRef, {
      'status': status,
      'reviewedBy': adminUid,
      'reviewedAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    // Approving an Agency/BD application activates the manager panel
    // in the same batch (Super Admin / Global Manager only, enforced
    // by rules on adminUsers). Host approval adds the Host tag.
    if (status == 'approved' && targetUid.isNotEmpty && targetUid != adminUid) {
      final userSnap = await firestore.collection('users').doc(targetUid).get();
      final user = userSnap.data() ?? {};
      final country = user['country'] as String? ?? 'PK';
      final nickname = user['nickname'] as String? ?? '';
      final tags = user['tags'] is List
          ? List<String>.from(user['tags'] as List)
          : <String>[];
      if (type == 'agency' || type == 'bd') {
        batch.set(firestore.collection('adminUsers').doc(targetUid), {
          'role': type,
          'country': country,
          'global': false,
          'email': '',
          'nickname': nickname,
          'grantedBy': adminUid,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        batch.set(firestore.collection('adminAuditLog').doc(), {
          'action': 'grant_role',
          'actorUid': adminUid,
          'targetUid': targetUid,
          'targetNickname': nickname,
          'role': type,
          'country': country,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      final tag = type == 'agency'
          ? 'Agency'
          : type == 'bd'
          ? 'BD'
          : type == 'host'
          ? 'Host'
          : '';
      var hostAgencyId = user['hostAgencyId'] as String? ?? '';
      if (type == 'host' && hostAgencyId.isEmpty) {
        final invitationCode = (app['invitationCode'] as String? ?? '').trim();
        if (invitationCode.isNotEmpty) {
          final agencySnap = await firestore
              .collection('users')
              .where('agencyId', isEqualTo: invitationCode)
              .limit(1)
              .get();
          if (agencySnap.docs.isNotEmpty) {
            hostAgencyId = agencySnap.docs.first.id;
          }
        }
      }
      if (tag.isNotEmpty || hostAgencyId.isNotEmpty) {
        // Commission parent link: agency/BD parent is the
        // approving admin; host parent is its agency when the
        // invitation code found one, otherwise the approver.
        final parentUid =
            type == 'host' &&
                hostAgencyId.isNotEmpty &&
                hostAgencyId != targetUid
            ? hostAgencyId
            : adminUid;
        batch.update(firestore.collection('users').doc(targetUid), {
          if (tag.isNotEmpty && !tags.contains(tag)) 'tags': [...tags, tag],
          if (hostAgencyId != (user['hostAgencyId'] as String? ?? ''))
            'hostAgencyId': hostAgencyId,
          if (type == 'agency' || type == 'bd' || type == 'host') ...{
            'hierarchyRole': type,
            'hierarchyParentUid': parentUid,
            'hierarchyParentRole': parentUid == hostAgencyId && type == 'host'
                ? 'agency'
                : '',
          },
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    await batch.commit();
  }

  Future<void> saveAvatarPreset(String uid, String presetId) {
    return firestore.collection('users').doc(uid).update({
      'avatarPreset': presetId,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
