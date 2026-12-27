import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/commission_plan.dart';
import '../models/salary_plan.dart';
import '../models/user_profile.dart';
import 'commission_service.dart';

class SettlementException implements Exception {
  final String message;
  const SettlementException(this.message);

  @override
  String toString() => message;
}

/// One monthly settlement record (`settlements/{month}_{uid}`).
/// The same document is updated on a re-run, so a second run in
/// the same month can validate newly arrived pending diamonds
/// but can never move the same diamonds twice: the move itself
/// is one transaction that zeroes pending as it credits valid.
class SettlementRecord {
  final String id;
  final String uid;
  final String monthKey;
  final String role;

  /// validated | pending_target
  final String status;
  final int targetUsd;
  final int earnedUsdCents;
  final int hostMoved;
  final int commissionMoved;
  final int bonusEligibleUsd;
  final String updatedBy;
  final DateTime? updatedAt;

  const SettlementRecord({
    required this.id,
    required this.uid,
    required this.monthKey,
    required this.role,
    required this.status,
    this.targetUsd = 0,
    this.earnedUsdCents = 0,
    this.hostMoved = 0,
    this.commissionMoved = 0,
    this.bonusEligibleUsd = 0,
    this.updatedBy = '',
    this.updatedAt,
  });

  bool get validated => status == 'validated';
  int get totalMoved => hostMoved + commissionMoved;
  double get earnedUsd => earnedUsdCents / 100;

  factory SettlementRecord.fromMap(String id, Map<String, dynamic> data) {
    int value(String key) => data[key] is num ? (data[key] as num).toInt() : 0;
    String text(String key) => data[key] is String ? data[key] as String : '';
    final updated = data['updatedAt'];
    return SettlementRecord(
      id: id,
      uid: text('uid'),
      monthKey: text('monthKey'),
      role: text('role'),
      status: text('status'),
      targetUsd: value('targetUsd'),
      earnedUsdCents: value('earnedUsdCents'),
      hostMoved: value('hostMoved'),
      commissionMoved: value('commissionMoved'),
      bonusEligibleUsd: value('bonusEligibleUsd'),
      updatedBy: text('updatedBy'),
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }
}

class SettlementSummary {
  final String monthKey;
  final int checked;
  final int validated;
  final int pendingTarget;
  final int hostMoved;
  final int commissionMoved;

  const SettlementSummary({
    required this.monthKey,
    this.checked = 0,
    this.validated = 0,
    this.pendingTarget = 0,
    this.hostMoved = 0,
    this.commissionMoved = 0,
  });

  int get totalMoved => hostMoved + commissionMoved;
}

/// Monthly settlement: pending diamonds become valid only when
/// that month's target is complete. Host pending lives in
/// `wallets.pendingBeans`, role commission pending in
/// `commissionWallets.pendingCoins`; valid balances are the old
/// fields, so legacy diamonds are never moved or lost.
///
/// Targets (editable in Owner Commission Settings): Host $200,
/// Agency $1000, Admin $5000, Super Admin $20000, Manager
/// $50000, Global Manager $100000. Owner/BD have no supplied
/// target, so settlement validates them without a gate rather
/// than trapping their diamonds. Bonus amount is not supplied
/// (default $0): settlement only records bonus eligibility, it
/// never invents or pays a bonus amount.
class SettlementService {
  SettlementService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  static bool isMonthKey(String value) =>
      RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(value);

  /// Current and previous month keys (PKT), newest first.
  static List<String> recentMonthKeys([DateTime? nowUtc]) {
    final now = (nowUtc ?? DateTime.now().toUtc()).toUtc();
    return [
      for (var back = 0; back < 3; back++)
        DollarMath.monthKeyPkt(
          DateTime.utc(now.year, now.month - back, 15),
        ),
    ];
  }

  /// Pure target decision, shared by the run and the tests.
  /// [targetUsd] null (Owner/BD) means no gate.
  static bool targetMet({required int earnedDiamonds, required int? targetUsd}) {
    if (targetUsd == null || targetUsd <= 0) return true;
    return earnedDiamonds >= targetUsd * DollarMath.diamondsPerDollar;
  }

  static String classifyTags(List<String> tags) {
    if (tags.contains('Owner')) return 'owner';
    if (tags.contains('Global Manager') && !tags.contains('Manager')) {
      return 'globalmanager';
    }
    if (tags.contains('Manager')) return 'manager';
    if (tags.contains('Super Admin')) return 'superadmin';
    if (tags.contains('Admin')) return 'admin';
    if (tags.contains('BD')) return 'bd';
    if (tags.contains('Agency')) return 'agency';
    if (tags.contains('Host')) return 'host';
    return 'host';
  }

  Stream<List<SettlementRecord>> historyStream(String uid, {int limit = 50}) {
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('settlements')
        .where('uid', isEqualTo: uid)
        .limit(limit)
        .snapshots()
        .map(_sorted);
  }

  Stream<List<SettlementRecord>> allHistoryStream({int limit = 100}) {
    if (!isReady) return Stream.value(const []);
    return firestore
        .collection('settlements')
        .limit(limit)
        .snapshots()
        .map(_sorted);
  }

  List<SettlementRecord> _sorted(
    QuerySnapshot<Map<String, dynamic>> snap,
  ) {
    final records = snap.docs
        .map((doc) => SettlementRecord.fromMap(doc.id, doc.data()))
        .toList();
    records.sort(
      (a, b) => (b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
          .compareTo(a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
    );
    return records;
  }

  /// Run settlement for [monthKey]. Only Owner/Global Manager.
  /// Every ID with pending diamonds is checked against that
  /// month's real earnings: host bucket against host gift
  /// diamonds, commission bucket against commission entries.
  /// A bucket whose target is complete moves all its pending
  /// (including pending carried from an earlier incomplete
  /// month, which stays pending until a target completes);
  /// otherwise it stays pending and the record says so.
  Future<SettlementSummary> runSettlement({
    required UserProfile actor,
    required bool isGlobalManager,
    required String monthKey,
  }) async {
    if (!isReady) {
      throw const SettlementException('Settlement is not ready yet.');
    }
    if (!CommissionService.canManageSettings(actor, isGlobalManager)) {
      throw const SettlementException(
        'Only the Owner or Global Manager can run monthly settlement.',
      );
    }
    if (!isMonthKey(monthKey)) {
      throw const SettlementException('Choose a valid settlement month.');
    }
    final settings = await CommissionService(
      firestore: _firestore,
    ).settings();

    // Who has pending diamonds right now?
    final pendingHost = <String, int>{};
    final pendingCommission = <String, int>{};
    final walletSnap = await firestore
        .collection('wallets')
        .where('pendingBeans', isGreaterThan: 0)
        .limit(500)
        .get();
    for (final doc in walletSnap.docs) {
      pendingHost[doc.id] =
          (doc.data()['pendingBeans'] as num?)?.toInt() ?? 0;
    }
    final commissionSnap = await firestore
        .collection('commissionWallets')
        .where('pendingCoins', isGreaterThan: 0)
        .limit(500)
        .get();
    for (final doc in commissionSnap.docs) {
      pendingCommission[doc.id] =
          (doc.data()['pendingCoins'] as num?)?.toInt() ?? 0;
    }
    final uids = {...pendingHost.keys, ...pendingCommission.keys};
    if (uids.isEmpty) {
      return SettlementSummary(monthKey: monthKey);
    }

    // That month's real earnings, one query each (quota sparing).
    final hostEarned = <String, int>{};
    final giftSnap = await firestore
        .collection('giftTransactions')
        .where('commissionMonthKey', isEqualTo: monthKey)
        .limit(5000)
        .get();
    for (final doc in giftSnap.docs) {
      final data = doc.data();
      final recipient = data['recipientUid'];
      if (recipient is String && recipient.isNotEmpty) {
        hostEarned[recipient] =
            (hostEarned[recipient] ?? 0) +
            ((data['beansEarned'] as num?)?.toInt() ?? 0);
      }
    }
    final commissionEarned = <String, int>{};
    final commissionRole = <String, String>{};
    const roleRank = {
      'owner': 8,
      'globalmanager': 7,
      'manager': 6,
      'superadmin': 5,
      'admin': 4,
      'bd': 3,
      'agency': 2,
      'host': 1,
    };
    final entrySnap = await firestore
        .collection('commissionEntries')
        .where('monthKey', isEqualTo: monthKey)
        .limit(5000)
        .get();
    for (final doc in entrySnap.docs) {
      final data = doc.data();
      final type = data['type'];
      if (type != 'gift_commission' && type != 'withdraw_fee') continue;
      final uid = data['uid'];
      final amount = (data['amountCoins'] as num?)?.toInt() ?? 0;
      if (uid is! String || uid.isEmpty || amount <= 0) continue;
      commissionEarned[uid] = (commissionEarned[uid] ?? 0) + amount;
      final role = data['role'] is String ? data['role'] as String : '';
      final current = commissionRole[uid] ?? '';
      if ((roleRank[role] ?? 0) > (roleRank[current] ?? 0)) {
        commissionRole[uid] = role;
      }
    }

    var validated = 0;
    var pendingTarget = 0;
    var hostMovedTotal = 0;
    var commissionMovedTotal = 0;
    final runId = DateTime.now().microsecondsSinceEpoch;

    for (final uid in uids) {
      // Role from the live profile tags; the Owner pool has no
      // profile and no target.
      var role = uid == CommissionPlan.ownerPoolUid ? 'owner' : '';
      if (role.isEmpty) {
        try {
          final profile = await firestore.collection('users').doc(uid).get();
          final tags = profile.data()?['tags'];
          role = classifyTags(
            tags is List ? tags.whereType<String>().toList() : const [],
          );
        } catch (_) {
          role = 'host';
        }
      }
      final hasHost = (pendingHost[uid] ?? 0) > 0;
      final hasCommission = (pendingCommission[uid] ?? 0) > 0;
      final hostTarget = settings.targetFor('host');
      final commissionTargetRole = commissionRole[uid] ?? role;
      final commissionTarget = settings.targetFor(commissionTargetRole);
      final hostOk =
          !hasHost ||
          targetMet(
            earnedDiamonds: hostEarned[uid] ?? 0,
            targetUsd: hostTarget,
          );
      final commissionOk =
          !hasCommission ||
          targetMet(
            earnedDiamonds: commissionEarned[uid] ?? 0,
            targetUsd: commissionTarget,
          );
      // Record shows the stricter bucket: the commission role
      // when there is commission pending, else the host role.
      final recordRole = hasCommission ? commissionTargetRole : 'host';
      final recordTarget = hasCommission ? commissionTarget : hostTarget;
      final recordEarned = hasCommission
          ? (commissionEarned[uid] ?? 0)
          : (hostEarned[uid] ?? 0);
      final allOk = hostOk && commissionOk;
      final bonus = allOk ? settings.bonusFor(recordRole) : 0;

      final moved = await _settleOne(
        actorUid: actor.uid,
        uid: uid,
        monthKey: monthKey,
        role: recordRole,
        targetUsd: recordTarget ?? 0,
        earnedDiamonds: recordEarned,
        hostOk: hostOk,
        commissionOk: commissionOk,
        bonusEligibleUsd: bonus,
        runId: runId,
      );
      hostMovedTotal += moved.$1;
      commissionMovedTotal += moved.$2;
      if (allOk) {
        validated++;
      } else {
        pendingTarget++;
      }
    }
    return SettlementSummary(
      monthKey: monthKey,
      checked: uids.length,
      validated: validated,
      pendingTarget: pendingTarget,
      hostMoved: hostMovedTotal,
      commissionMoved: commissionMovedTotal,
    );
  }

  /// One ID, one transaction: re-read pending inside the
  /// transaction so a double run (or two phones running at
  /// once) moves each diamond exactly once.
  Future<(int, int)> _settleOne({
    required String actorUid,
    required String uid,
    required String monthKey,
    required String role,
    required int targetUsd,
    required int earnedDiamonds,
    required bool hostOk,
    required bool commissionOk,
    required int bonusEligibleUsd,
    required int runId,
  }) async {
    final settlementRef = firestore
        .collection('settlements')
        .doc('${monthKey}_$uid');
    final walletRef = firestore.collection('wallets').doc(uid);
    final commissionRef = firestore.collection('commissionWallets').doc(uid);
    var hostMoved = 0;
    var commissionMoved = 0;
    await firestore.runTransaction((transaction) async {
      final reads = await Future.wait([
        transaction.get(settlementRef),
        transaction.get(walletRef),
        transaction.get(commissionRef),
      ]);
      final previous = reads[0].data() ?? const <String, dynamic>{};
      int stored(Map<String, dynamic>? data, String key) {
        final value = data?[key];
        if (value is num) return value.toInt();
        return int.tryParse('$value') ?? 0;
      }

      final wallet = reads[1];
      final commission = reads[2];
      final pendingBeans = wallet.exists
          ? stored(wallet.data(), 'pendingBeans')
          : 0;
      final pendingCoins = commission.exists
          ? stored(commission.data(), 'pendingCoins')
          : 0;
      hostMoved = hostOk ? pendingBeans : 0;
      commissionMoved = commissionOk ? pendingCoins : 0;
      final stamp = '${monthKey}_${uid}_$runId';

      if (hostMoved > 0 && wallet.exists) {
        final beans = stored(wallet.data(), 'beans');
        transaction.update(walletRef, {
          'beans': beans + hostMoved,
          'pendingBeans': 0,
          'lastTransactionId': 'settlement_$stamp',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.set(
          firestore.collection('walletLedger').doc('settlement_$stamp'),
          {
            'uid': uid,
            'type': 'settlement',
            'label':
                'Monthly settlement $monthKey: $hostMoved pending '
                'diamonds are now valid',
            'amountCoins': 0,
            'amountBeans': hostMoved,
            'relatedId': '${monthKey}_$uid',
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
      }
      if (commissionMoved > 0 && commission.exists) {
        transaction.update(commissionRef, {
          'balanceCoins':
              stored(commission.data(), 'balanceCoins') + commissionMoved,
          'pendingCoins': 0,
          'totalEarnedCoins': stored(commission.data(), 'totalEarnedCoins'),
          'totalClaimedCoins': stored(commission.data(), 'totalClaimedCoins'),
          'lastTransactionId': 'settlement_$stamp',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.set(
          firestore
              .collection('commissionEntries')
              .doc('settlement_$stamp'),
          {
            'uid': uid,
            'role': role,
            'type': 'settlement',
            'amountCoins': commissionMoved,
            'percent': 0,
            'giftCoins': 0,
            'giftId': '',
            'senderUid': actorUid,
            'hostUid': '',
            'sourceRoleUid': uid,
            'fallbackReason': '',
            'monthKey': monthKey,
            'label':
                'Monthly settlement $monthKey: $commissionMoved '
                'pending diamonds are now valid',
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
      }
      transaction.set(settlementRef, {
        'uid': uid,
        'monthKey': monthKey,
        'role': role,
        'status': hostOk && commissionOk ? 'validated' : 'pending_target',
        'targetUsd': targetUsd,
        'earnedUsdCents': (earnedDiamonds * 100) ~/
            DollarMath.diamondsPerDollar,
        'hostMoved': stored(previous, 'hostMoved') + hostMoved,
        'commissionMoved':
            stored(previous, 'commissionMoved') + commissionMoved,
        'bonusEligibleUsd': bonusEligibleUsd,
        'updatedBy': actorUid,
        'updatedAt': FieldValue.serverTimestamp(),
        if (!reads[0].exists) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    return (hostMoved, commissionMoved);
  }
}
