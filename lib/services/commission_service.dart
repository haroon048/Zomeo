import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/commission_plan.dart';
import '../models/salary_plan.dart';
import '../models/user_profile.dart';

/// One real gift received by a host (panel record).
class HostGiftRecord {
  final String giftName;
  final int totalCoins;
  final int beansEarned;
  final DateTime? createdAt;
  const HostGiftRecord({
    required this.giftName,
    required this.totalCoins,
    required this.beansEarned,
    this.createdAt,
  });
}

class CommissionException implements Exception {
  final String message;
  const CommissionException(this.message);

  @override
  String toString() => message;
}

/// Hierarchy commission wallets, history, Owner settings and
/// monthly target progress. Gift-time crediting lives in
/// EconomyService.sendGift so the split is atomic with the gift;
/// withdraw-fee crediting lives in DiamondExchangeService.
class CommissionService {
  CommissionService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  DocumentReference<Map<String, dynamic>> get _settingsRef =>
      firestore.collection('commissionSettings').doc('global');

  Stream<CommissionSettings> settingsStream() {
    if (!isReady) return Stream.value(const CommissionSettings());
    return _settingsRef.snapshots().map(
      (snap) => CommissionSettings.fromMap(snap.data()),
    );
  }

  Future<CommissionSettings> settings() async {
    if (!isReady) return const CommissionSettings();
    return CommissionSettings.fromMap((await _settingsRef.get()).data());
  }

  static bool canManageSettings(UserProfile? profile, bool isGlobalManager) {
    if (isGlobalManager) return true;
    return profile?.tags.any((t) => t.trim().toLowerCase() == 'owner') ?? false;
  }

  Future<void> saveSettings({
    required UserProfile actor,
    required bool isGlobalManager,
    required CommissionSettings settings,
  }) async {
    if (!canManageSettings(actor, isGlobalManager)) {
      throw const CommissionException(
        'Only the Owner can change commission settings.',
      );
    }
    final error = CommissionPlan.validatePercents(settings.percents);
    if (error != null) throw CommissionException(error);
    if (settings.coinsPerDollar < 1000 ||
        settings.coinsPerDollar > 1000000) {
      throw const CommissionException(
        'Coin rate must be between 1,000 and 1,000,000 coins per dollar.',
      );
    }
    if (settings.diamondPoolPercent < 1 ||
        settings.diamondPoolPercent > 100) {
      throw const CommissionException(
        'Diamond pool must be between 1% and 100%.',
      );
    }
    if (settings.withdrawFeePercent < 0 || settings.withdrawFeePercent > 20) {
      throw const CommissionException(
        'Withdraw fee must be between 0% and 20%.',
      );
    }
    for (final entry in settings.targetsUsd.entries) {
      if (entry.value < 0 || entry.value > 1000000) {
        throw CommissionException(
          '${CommissionPlan.labelForRole(entry.key)} monthly target '
          'must be between \$0 and \$1,000,000.',
        );
      }
    }
    for (final entry in settings.bonusUsd.entries) {
      if (entry.value < 0 || entry.value > 100000) {
        throw CommissionException(
          '${CommissionPlan.labelForRole(entry.key)} bonus must be '
          'between \$0 and \$100,000.',
        );
      }
    }
    final ownerUid = settings.ownerUid.trim().isEmpty
        ? actor.uid
        : settings.ownerUid.trim();
    if (ownerUid.length < 5 || ownerUid.length > 128) {
      throw const CommissionException(
        'Owner account UID must be a valid account ID.',
      );
    }
    await _settingsRef.set({
      ...settings.toMap(),
      'ownerUid': ownerUid,
      'updatedBy': actor.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<CommissionWallet?> walletStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(null);
    return firestore
        .collection('commissionWallets')
        .doc(uid)
        .snapshots()
        .map(
          (snap) => snap.exists
              ? CommissionWallet.fromMap(uid, snap.data() ?? {})
              : null,
        );
  }

  Stream<List<CommissionEntry>> entriesStream(String uid, {int limit = 100}) {
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('commissionEntries')
        .where('uid', isEqualTo: uid)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final entries = snap.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            final created = data['createdAt'];
            if (created is Timestamp) data['createdAt'] = created.toDate();
            return CommissionEntry.fromMap(doc.id, data);
          }).toList();
          entries.sort(
            (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(
                  a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0),
                ),
          );
          return entries;
        });
  }

  /// This month's commission earnings in USD for [uid], from
  /// positive commission entries (gift shares + withdraw fees).
  static double monthUsdFromEntries(
    List<CommissionEntry> entries,
    String monthKey, {
    bool asBeans = false,
  }) {
    final coins = entries
        .where((e) => e.isEarning && e.monthKey == monthKey)
        .fold(0, (sum, e) => sum + e.amountCoins);
    // Commission claims 1:1 to diamonds for every role, so
    // its dollar value is the diamond rate, not the coin rate.
    return asBeans
        ? DollarMath.usdForBeans(coins)
        : DollarMath.usdForCoins(coins);
  }

  String get currentMonthKey => DollarMath.monthKeyPkt(DateTime.now().toUtc());

  /// Host monthly progress in USD from real gift diamonds this
  /// month (host target is earning-based, like other roles).
  Future<double> hostMonthUsd(String uid) async {
    if (!isReady) return 0;
    final start = DateTime.utc(
      DateTime.now().toUtc().add(const Duration(hours: 5)).year,
      DateTime.now().toUtc().add(const Duration(hours: 5)).month,
      1,
    ).subtract(const Duration(hours: 5));
    final snap = await firestore
        .collection('giftTransactions')
        .where('recipientUid', isEqualTo: uid)
        .limit(1000)
        .get();
    var beans = 0;
    for (final doc in snap.docs) {
      final created = doc.data()['createdAt'];
      final date = created is Timestamp ? created.toDate() : null;
      if (date != null && !date.isBefore(start)) {
        beans += (doc.data()['beansEarned'] as num?)?.toInt() ?? 0;
      }
    }
    return DollarMath.usdForBeans(beans);
  }

  /// Host panel record: real gifts received (sending +
  /// diamonds earned), newest first.
  Stream<List<HostGiftRecord>> hostGiftStream(String uid, {int limit = 1000}) {
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('giftTransactions')
        .where('recipientUid', isEqualTo: uid)
        .limit(limit)
        .snapshots()
        .map((snap) {
          final gifts = snap.docs.map((doc) {
            final d = doc.data();
            final created = d['createdAt'];
            return HostGiftRecord(
              giftName: d['giftName'] is String ? d['giftName'] as String : 'Gift',
              totalCoins: (d['totalCoins'] as num?)?.toInt() ?? 0,
              beansEarned: (d['beansEarned'] as num?)?.toInt() ?? 0,
              createdAt: created is Timestamp ? created.toDate() : null,
            );
          }).toList();
          gifts.sort(
            (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
                .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
          );
          return gifts;
        });
  }

  /// Direct hierarchy children (BD ki agencies, Admin ki team).
  Stream<List<({String uid, String name, String role})>> childrenStream(
    String uid,
  ) {
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('users')
        .where('hierarchyParentUid', isEqualTo: uid)
        .limit(100)
        .snapshots()
        .map(
          (snap) => snap.docs.map((doc) {
            final d = doc.data();
            return (
              uid: doc.id,
              name: d['nickname'] is String ? d['nickname'] as String : '',
              role: d['hierarchyRole'] is String
                  ? d['hierarchyRole'] as String
                  : '',
            );
          }).toList(),
        );
  }

  /// Host name + agency uid for panel sending breakdowns.
  Future<Map<String, ({String name, String agencyUid})>> hostAgencyMap(
    List<String> hostUids,
  ) async {
    if (!isReady || hostUids.isEmpty) return const {};
    final result = <String, ({String name, String agencyUid})>{};
    for (final uid in hostUids.take(100)) {
      try {
        final snap = await firestore.collection('users').doc(uid).get();
        final d = snap.data() ?? const {};
        result[uid] = (
          name: d['nickname'] is String ? d['nickname'] as String : '',
          agencyUid: d['hostAgencyId'] is String
              ? d['hostAgencyId'] as String
              : '',
        );
      } catch (_) {
        // One unreadable host must not blank the whole record.
      }
    }
    return result;
  }

  Future<String> userName(String uid) async {
    if (!isReady || uid.isEmpty) return '';
    try {
      final snap = await firestore.collection('users').doc(uid).get();
      final name = snap.data()?['nickname'];
      return name is String ? name : '';
    } catch (_) {
      return '';
    }
  }

  /// Claim the whole commission wallet balance as diamonds
  /// (wallet beans) for every role, so every ID can put a
  /// withdraw on its commission (client spec item 18). The
  /// Owner pool (`owner`) can be claimed by Owner/Global.
  Future<int> claim({
    required UserProfile actor,
    required String walletUid,
    required bool asBeans,
    required bool canClaimOwnerPool,
  }) async {
    if (!isReady) throw const CommissionException('Wallet is not ready yet.');
    if (walletUid != actor.uid &&
        !(walletUid == CommissionPlan.ownerPoolUid && canClaimOwnerPool)) {
      throw const CommissionException(
        'You can only claim your own commission wallet.',
      );
    }
    final claimId =
        'commission_claim_${actor.uid}_'
        '${DateTime.now().microsecondsSinceEpoch}';
    final commissionRef = firestore
        .collection('commissionWallets')
        .doc(walletUid);
    final walletRef = firestore.collection('wallets').doc(actor.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(claimId);
    final entryRef = firestore.collection('commissionEntries').doc(claimId);
    var claimed = 0;
    await firestore.runTransaction((transaction) async {
      final reads = await Future.wait([
        transaction.get(commissionRef),
        transaction.get(walletRef),
      ]);
      final commission = reads[0];
      final wallet = reads[1];
      if (!commission.exists) {
        throw const CommissionException('No commission to claim yet.');
      }
      if (!wallet.exists) {
        throw const CommissionException(
          'Your wallet is not ready yet. Open Wallet once, then try again.',
        );
      }
      int stored(Map<String, dynamic>? data, String key) {
        final value = data?[key];
        if (value is num) return value.toInt();
        return int.tryParse('$value') ?? 0;
      }

      final balance = stored(commission.data(), 'balanceCoins');
      if (balance <= 0) {
        // Only valid (settled) commission can be claimed.
        final pending = stored(commission.data(), 'pendingCoins');
        throw CommissionException(
          pending > 0
              ? 'No valid commission yet. $pending diamonds are '
                    'pending monthly settlement.'
              : 'No commission to claim yet.',
        );
      }
      claimed = balance;
      final totalClaimed = stored(commission.data(), 'totalClaimedCoins');
      final totalEarned = stored(commission.data(), 'totalEarnedCoins');
      transaction.update(commissionRef, {
        'balanceCoins': 0,
        'totalEarnedCoins': totalEarned,
        'totalClaimedCoins': totalClaimed + balance,
        'lastTransactionId': claimId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final coins = stored(wallet.data(), 'coins');
      final beans = stored(wallet.data(), 'beans');
      transaction.update(walletRef, {
        'coins': asBeans ? coins : coins + balance,
        'beans': asBeans ? beans + balance : beans,
        'lastTransactionId': claimId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': actor.uid,
        'type': 'commission_claim',
        'label': 'Commission claimed',
        'amountCoins': asBeans ? 0 : balance,
        'amountBeans': asBeans ? balance : 0,
        'relatedId': claimId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(entryRef, {
        'uid': walletUid,
        'role': walletUid == CommissionPlan.ownerPoolUid ? 'owner' : '',
        'type': 'claim',
        'amountCoins': -balance,
        'percent': 0,
        'giftCoins': 0,
        'giftId': '',
        'senderUid': actor.uid,
        'hostUid': '',
        'sourceRoleUid': walletUid,
        'fallbackReason': '',
        'monthKey': currentMonthKey,
        'label': 'Commission claimed to wallet',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    return claimed;
  }
}
