import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/commission_plan.dart';
import '../models/salary_plan.dart';
import '../models/user_profile.dart';

class DiamondExchangeException implements Exception {
  final String message;
  const DiamondExchangeException(this.message);

  @override
  String toString() => message;
}

/// Diamond Exchange (client design, Dec 26, 2026):
/// 2 Diamond = 1 Coin, exact tiers 1,000 to 1,000,000 diamonds.
/// Exchanging deducts diamonds (wallet beans) and adds coins to
/// the same wallet balance in one transaction, with a
/// `diamond_exchange` wallet ledger entry. Firestore rules allow
/// only these exact tiers at exactly 2:1 for the wallet owner.
///
/// Withdraw rate: 20,000 Diamonds = $1
/// (DollarMath.diamondsPerDollar). Withdrawal goes through a
/// Coin Seller account; see WithdrawScreen.
///
/// Withdraw Diamonds packages (client design, Dec 26, 2026):
/// 80,000 = $4 (First Package) up to 2,000,000 = $100, minimum
/// 80,000 diamonds. Rate decided from the final policy:
/// 20,000 Diamonds = $1 and 1 Dollar = 60,000 Coins, so the
/// Coin Seller receives Coins = Diamonds x 2 in the Coin Seller
/// portal wallet (80,000 diamonds = 160,000 coins = $4). The
/// Diamond Exchange screen keeps its own design rate
/// 2 Diamond = 1 Coin for exchanging into own balance.
class DiamondExchangeService {
  DiamondExchangeService({FirebaseFirestore? firestore})
    : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  static const int diamondsPerCoin = 2;

  /// Exact Diamond Exchange tiers from the client design.
  static const List<int> tiers = [
    1000,
    2000,
    5000,
    10000,
    20000,
    50000,
    100000,
    200000,
    500000,
    1000000,
  ];

  static int coinsFor(int diamonds) => diamonds ~/ diamondsPerCoin;

  static bool isTier(int diamonds) => tiers.contains(diamonds);

  static String? exchangeError(int diamonds, int balance) {
    if (!isTier(diamonds)) return 'Choose an exchange amount.';
    if (balance < diamonds) {
      return 'You have $balance diamonds. This exchange needs '
          '$diamonds diamonds.';
    }
    return null;
  }

  /// Exact Withdraw Diamonds packages from the client design.
  static const List<int> withdrawPackages = [
    80000,
    100000,
    200000,
    400000,
    1000000,
    2000000,
  ];

  static const int withdrawMinimum = 80000;

  /// Gross coin value at default rate: Diamonds x 3
  /// (20,000 Diamonds = $1, 1 Dollar = 60,000 Coins).
  /// Live withdraw uses settings.coinsPerDiamond.
  static int coinsForWithdraw(int diamonds) => diamonds * 3;

  static int feeDiamonds(
    int diamonds, [
    int feePercent = CommissionPlan.defaultWithdrawFeePercent,
  ]) => CommissionPlan.withdrawFeeDiamonds(diamonds, feePercent);

  static int netDiamonds(
    int diamonds, [
    int feePercent = CommissionPlan.defaultWithdrawFeePercent,
  ]) => diamonds - feeDiamonds(diamonds, feePercent);

  /// Coins the Coin Seller actually receives after the Owner fee.
  static int sellerCoinsForWithdraw(
    int diamonds, [
    int feePercent = CommissionPlan.defaultWithdrawFeePercent,
  ]) => netDiamonds(diamonds, feePercent) * 3;

  /// Owner fee in commission coins (fee diamonds x 2).
  static int ownerFeeCoins(
    int diamonds, [
    int feePercent = CommissionPlan.defaultWithdrawFeePercent,
  ]) => feeDiamonds(diamonds, feePercent) * 3;

  static int usdForWithdraw(int diamonds) => diamonds ~/ 20000;

  static bool isWithdrawPackage(int diamonds) =>
      withdrawPackages.contains(diamonds);

  static String? withdrawError(int diamonds, int balance) {
    if (!isWithdrawPackage(diamonds)) {
      return 'Choose a withdraw package. Minimum withdrawal is '
          '80,000 diamonds.';
    }
    if (balance < diamonds) {
      return 'Insufficient diamond balance. You have $balance '
          'diamonds, this package needs $diamonds diamonds.';
    }
    return null;
  }

  static bool isCoinSellerProfile(UserProfile profile) => profile.tags.any(
    (tag) =>
        tag.trim().toLowerCase() == 'coin seller' ||
        tag.trim().toLowerCase() == 'coin seller vip',
  );

  static String _storedText(Map<String, dynamic>? data, String key) {
    final value = data?[key];
    return value is String ? value : '';
  }

  static String _storedId(Map<String, dynamic>? data, String key) {
    final value = data?[key];
    if (value is String) return value;
    if (value is num) return '${value.toInt()}';
    return '';
  }

  static int _storedInt(Map<String, dynamic>? data, String key) {
    final value = data?[key];
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }

  /// Find a Coin Seller by Mini Voice Party ID for withdraw
  /// confirmation. Legacy profiles may store the ID as a number,
  /// so both forms are checked.
  Future<UserProfile?> findCoinSellerById(String zomeoId) async {
    if (!isReady) return null;
    final clean = zomeoId.trim();
    if (clean.isEmpty) return null;
    var snapshot = await firestore
        .collection('users')
        .where('zomeoId', isEqualTo: clean)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) {
      final numeric = int.tryParse(clean);
      if (numeric != null) {
        snapshot = await firestore
            .collection('users')
            .where('zomeoId', isEqualTo: numeric)
            .limit(1)
            .get();
      }
    }
    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return UserProfile.fromMap(doc.id, doc.data());
  }

  /// Withdraw a package: gross diamonds leave the user's wallet,
  /// the withdraw fee (5% default) lands in the upper level's
  /// commission wallet with history (Agency withdraw -> BD,
  /// BD -> Super Admin, Super Admin -> Manager, Manager ->
  /// Global Manager, Host -> Agency; Owner pool when no upper
  /// level is linked), and net Diamonds x 2 coins land in the
  /// Coin Seller portal wallet, all in one transaction with a
  /// completed withdrawal record and ledger entries.
  /// Returns the net coins credited to the Coin Seller.
  Future<int> withdrawPackage({
    required UserProfile profile,
    required UserProfile coinSeller,
    required int diamonds,
    String? idempotencyKey,
  }) async {
    if (!isWithdrawPackage(diamonds)) {
      throw const DiamondExchangeException(
        'Choose a withdraw package. Minimum withdrawal is '
        '80,000 diamonds.',
      );
    }
    if (coinSeller.uid == profile.uid) {
      throw const DiamondExchangeException(
        'Enter a Coin Seller ID other than your own ID.',
      );
    }
    var coins = sellerCoinsForWithdraw(diamonds);
    // One confirm intent = one withdrawal: a double-tap or
    // timeout retry with the same key returns the completed
    // record instead of deducting diamonds twice.
    final requestRef = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? firestore.collection('withdrawalRequests').doc()
        : firestore.collection('withdrawalRequests').doc(idempotencyKey);
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(requestRef.id);
    final sellerWalletRef = firestore
        .collection('coinSellerWallets')
        .doc(coinSeller.uid);
    final sellerLedgerRef = firestore
        .collection('coinSellerWalletLedger')
        .doc('${requestRef.id}_seller');
    final notificationRef = firestore
        .collection('notifications')
        .doc(coinSeller.uid)
        .collection('items')
        .doc(requestRef.id);
    await firestore.runTransaction((transaction) async {
      final existingRequest = await transaction.get(requestRef);
      if (existingRequest.exists) {
        final data = existingRequest.data() ?? const {};
        if (data['uid'] != profile.uid ||
            _storedInt(data, 'beansAmount') != diamonds ||
            data['coinSellerUid'] != coinSeller.uid) {
          throw const DiamondExchangeException(
            'This withdrawal was already completed with different '
            'details. Please start a new withdrawal.',
          );
        }
        coins = _storedInt(data, 'coinsAmount');
        return;
      }
      final wallet = await transaction.get(walletRef);
      final ownProfile = await transaction.get(
        firestore.collection('users').doc(profile.uid),
      );
      final sellerProfile = await transaction.get(
        firestore.collection('users').doc(coinSeller.uid),
      );
      final settingsSnap = await transaction.get(
        firestore.collection('commissionSettings').doc('global'),
      );
      final settings = CommissionSettings.fromMap(settingsSnap.data());
      final feePercent = settings.withdrawFeePercent;
      final fee = feeDiamonds(diamonds, feePercent);
      final net = diamonds - fee;
      coins = net * settings.coinsPerDiamond;
      final ownerFee = fee * settings.coinsPerDiamond;
      // Upper-level commission (item 18): the fee goes to the
      // withdrawer's hierarchy parent, exactly like the gift
      // chain reads parents (hierarchyParentUid, then
      // hostAgencyId). No parent / unclassified parent falls
      // back to the Owner wallet/pool, never disappears, and
      // the same fee is credited once (idempotent request id).
      String storedText(Map<String, dynamic>? data, String key) =>
          data?[key] is String ? data![key] as String : '';
      bool uidLike(String v) => v.length >= 20 && v.length <= 128;
      var parentUid = storedText(ownProfile.data(), 'hierarchyParentUid');
      if (!uidLike(parentUid)) {
        parentUid = storedText(ownProfile.data(), 'hostAgencyId');
      }
      var feeUid = settings.effectiveOwnerUid;
      var feeRole = 'owner';
      if (uidLike(parentUid) && parentUid != profile.uid) {
        final parentSnap = await transaction.get(
          firestore.collection('users').doc(parentUid),
        );
        final tags = parentSnap.data()?['tags'];
        final tagList = tags is List
            ? tags.whereType<String>().toList()
            : const <String>[];
        String classify() {
          if (tagList.contains('Owner')) return 'owner';
          if (tagList.contains('Global Manager') &&
              !tagList.contains('Manager')) {
            return 'globalmanager';
          }
          if (tagList.contains('Manager')) return 'manager';
          if (tagList.contains('Super Admin')) return 'superadmin';
          if (tagList.contains('Admin')) return 'admin';
          if (tagList.contains('BD')) return 'bd';
          if (tagList.contains('Agency')) return 'agency';
          return '';
        }

        final parentRole = parentSnap.exists ? classify() : '';
        if (parentRole.isNotEmpty) {
          feeUid = parentUid;
          feeRole = parentRole;
        }
      }
      final ownerUid = feeUid;
      final ownerWalletRef = firestore
          .collection('commissionWallets')
          .doc(ownerUid);
      if (!wallet.exists) {
        throw const DiamondExchangeException('Your wallet is not ready yet.');
      }
      if (!sellerProfile.exists) {
        throw const DiamondExchangeException('Coin Seller ID not found.');
      }
      final sellerTags = sellerProfile.data()?['tags'];
      final sellerIsCoinSeller =
          sellerTags is List &&
          sellerTags.any(
            (tag) =>
                '$tag'.trim().toLowerCase() == 'coin seller' ||
                '$tag'.trim().toLowerCase() == 'coin seller vip',
          );
      if (!sellerIsCoinSeller) {
        throw const DiamondExchangeException(
          'This ID is not a Coin Seller account.',
        );
      }
      final beans = _storedInt(wallet.data(), 'beans');
      if (diamonds > beans) {
        throw DiamondExchangeException(
          'Insufficient diamond balance. You have $beans '
          'diamonds, this package needs $diamonds diamonds.',
        );
      }
      final ownName = _storedText(ownProfile.data(), 'nickname');
      final ownDisplay = ownName.trim().isNotEmpty
          ? ownName
          : profile.nickname.trim().isNotEmpty
          ? profile.nickname
          : 'Mini Voice Party User';
      final sellerName = _storedText(sellerProfile.data(), 'nickname');
      final sellerZomeoId = _storedId(sellerProfile.data(), 'zomeoId');
      transaction.update(walletRef, {
        'uid': profile.uid,
        'beans': beans - diamonds,
        'lastTransactionId': requestRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'withdrawal_hold',
        'label':
            'Withdraw $diamonds diamonds via Coin Seller '
            '(fee $fee, net $net)',
        'amountCoins': 0,
        'amountBeans': -diamonds,
        'relatedId': requestRef.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(requestRef, {
        'uid': profile.uid,
        'nickname': ownName,
        'beansAmount': diamonds,
        'coinsAmount': coins,
        'feePercent': feePercent,
        'feeDiamonds': fee,
        'netDiamonds': net,
        'ownerFeeCoins': ownerFee,
        'ownerUid': ownerUid,
        'method': 'Coin Seller',
        'accountLastDigits': '',
        'accountTitle': '',
        'status': 'completed',
        'adminNote': '',
        'reviewedBy': '',
        'coinSellerUid': coinSeller.uid,
        'coinSellerName': sellerName,
        'coinSellerZomeoId': sellerZomeoId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      // Increment, never read: a normal user cannot read the
      // Coin Seller portal wallet, so reading it here would
      // permission-deny the whole withdrawal. The portal wallet
      // is separate; personal coins are never touched.
      transaction.set(sellerWalletRef, {
        'uid': coinSeller.uid,
        'coins': FieldValue.increment(coins),
        'totalLoaded': FieldValue.increment(coins),
        'totalSold': FieldValue.increment(0),
        'lastTransactionId': '${requestRef.id}_seller',
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      transaction.set(sellerLedgerRef, {
        'uid': coinSeller.uid,
        'type': 'withdrawal_coins',
        'label':
            'Withdraw coins from ${ownDisplay.length > 100 ? ownDisplay.substring(0, 100) : ownDisplay}',
        'amountCoins': coins,
        'relatedId': requestRef.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (ownerFee > 0) {
        transaction.set(ownerWalletRef, {
          'uid': ownerUid,
          // Withdraw-fee commission is pending too: it becomes
          // claimable only after monthly settlement.
          'balanceCoins': FieldValue.increment(0),
          'pendingCoins': FieldValue.increment(ownerFee),
          'totalEarnedCoins': FieldValue.increment(ownerFee),
          'lastTransactionId': requestRef.id,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        transaction.set(
          firestore
              .collection('commissionEntries')
              .doc('${requestRef.id}_withdraw_fee'),
          {
            'uid': ownerUid,
            'role': feeRole,
            'type': 'withdraw_fee',
            'amountCoins': ownerFee,
            'percent': feePercent,
            'giftCoins': 0,
            'giftId': requestRef.id,
            'senderUid': profile.uid,
            'hostUid': '',
            'sourceRoleUid': coinSeller.uid,
            'fallbackReason': feeRole == 'owner' &&
                    ownerUid == CommissionPlan.ownerPoolUid
                ? 'No upper level linked and Owner account not set '
                      'in commission settings; fee kept in Owner pool.'
                : feeRole == 'owner'
                ? 'No upper level linked; fee kept with Owner.'
                : '',
            'monthKey': DollarMath.monthKeyPkt(DateTime.now().toUtc()),
            'label':
                'Withdraw commission $feePercent% '
                '(${CommissionPlan.labelForRole(feeRole)}) from '
                '$diamonds diamonds ($fee diamonds)',
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
      }
      final actorName = ownDisplay.length > 40
          ? ownDisplay.substring(0, 40)
          : ownDisplay;
      var body =
          '$actorName withdrew $diamonds diamonds through your '
          'Coin Seller account. After the $feePercent% commission '
          'fee, $coins coins were added to your Coin Seller wallet.';
      if (body.length > 180) body = body.substring(0, 180);
      transaction.set(notificationRef, {
        'recipientUid': coinSeller.uid,
        'actorUid': profile.uid,
        'actorName': actorName,
        'type': 'withdrawal_request',
        'title': 'Withdraw diamonds received',
        'body': body,
        'relatedId': requestRef.id,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    return coins;
  }

  /// Coin Seller accounts a user can withdraw through: profiles
  /// carrying the Coin Seller / Coin Seller VIP tag.
  Future<List<UserProfile>> coinSellerAccounts() async {
    if (!isReady) return const [];
    final snapshot = await firestore
        .collection('users')
        .where(
          'tags',
          // Same tag variants the Firestore rules accept for a
          // withdraw Coin Seller, so no valid seller is hidden.
          arrayContainsAny: [
            'Coin Seller',
            'coin seller',
            'COIN SELLER',
            'Coin seller',
            'coin Seller',
            ' Coin Seller ',
            'Coin Seller VIP',
            'coin seller vip',
            'COIN SELLER VIP',
            ' Coin Seller VIP ',
          ],
        )
        .limit(30)
        .get();
    final sellers =
        snapshot.docs
            .map((doc) => UserProfile.fromMap(doc.id, doc.data()))
            .toList()
          ..sort((a, b) => a.nickname.compareTo(b.nickname));
    return sellers;
  }

  /// Exchange [diamonds] for coins at 2 Diamond = 1 Coin.
  /// Returns the coins added to the balance.
  Future<int> exchange({
    required UserProfile profile,
    required int diamonds,
    String? idempotencyKey,
  }) async {
    if (!isTier(diamonds)) {
      throw const DiamondExchangeException('Choose an exchange amount.');
    }
    final coins = coinsFor(diamonds);
    // One confirm intent = one exchange: a double-tap or retry
    // with the same key finds its ledger entry and does not
    // deduct diamonds twice.
    final ledgerId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'diamond_exchange_${profile.uid}_'
              '${DateTime.now().microsecondsSinceEpoch}'
        : idempotencyKey;
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    await firestore.runTransaction((transaction) async {
      final existingExchange = await transaction.get(ledgerRef);
      if (existingExchange.exists) {
        final data = existingExchange.data() ?? const {};
        if (data['uid'] != profile.uid ||
            _storedInt(data, 'amountBeans') != -diamonds ||
            _storedInt(data, 'amountCoins') != coins) {
          throw const DiamondExchangeException(
            'This exchange was already completed with different '
            'details. Please start a new exchange.',
          );
        }
        return;
      }
      final wallet = await transaction.get(walletRef);
      if (!wallet.exists) {
        throw const DiamondExchangeException('Your wallet is not ready yet.');
      }
      final balanceCoins = _storedInt(wallet.data(), 'coins');
      final balanceBeans = _storedInt(wallet.data(), 'beans');
      if (diamonds > balanceBeans) {
        throw DiamondExchangeException(
          'You have $balanceBeans diamonds. This exchange needs '
          '$diamonds diamonds.',
        );
      }
      transaction.update(walletRef, {
        'coins': balanceCoins + coins,
        'beans': balanceBeans - diamonds,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'diamond_exchange',
        'label': 'Diamond exchange $diamonds diamonds',
        'amountCoins': coins,
        'amountBeans': -diamonds,
        'relatedId': ledgerId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
    return coins;
  }
}
