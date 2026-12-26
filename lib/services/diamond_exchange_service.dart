import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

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

  /// Coin Seller accounts a user can withdraw through: profiles
  /// carrying the Coin Seller / Coin Seller VIP tag.
  Future<List<UserProfile>> coinSellerAccounts() async {
    if (!isReady) return const [];
    final snapshot = await firestore
        .collection('users')
        .where('tags', arrayContainsAny: ['Coin Seller', 'Coin Seller VIP'])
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
  }) async {
    if (!isTier(diamonds)) {
      throw const DiamondExchangeException('Choose an exchange amount.');
    }
    final coins = coinsFor(diamonds);
    final ledgerId =
        'diamond_exchange_${profile.uid}_'
        '${DateTime.now().microsecondsSinceEpoch}';
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      if (!wallet.exists) {
        throw const DiamondExchangeException('Your wallet is not ready yet.');
      }
      final balanceCoins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      final balanceBeans = (wallet.data()?['beans'] as num?)?.toInt() ?? 0;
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
