import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/economy_catalog.dart';
import '../models/salary_plan.dart';
import '../models/user_profile.dart';

class CoinSellerException implements Exception {
  final String message;
  const CoinSellerException(this.message);

  @override
  String toString() => message;
}

/// One Coin Seller sale / recharge record, also stored in the
/// `coinSellerSales` collection as the permanent receipt.
class CoinSellerSale {
  final String id;
  final String sellerUid;
  final String buyerUid;
  final String buyerName;
  final String buyerZomeoId;
  final int depositUsd;
  final int baseCoins;
  final int commissionCoins;
  final int totalCoins;
  final int vipTier;
  final int vipDays;
  final DateTime? createdAt;

  const CoinSellerSale({
    required this.id,
    required this.sellerUid,
    required this.buyerUid,
    required this.buyerName,
    required this.buyerZomeoId,
    required this.depositUsd,
    required this.baseCoins,
    required this.commissionCoins,
    required this.totalCoins,
    required this.vipTier,
    required this.vipDays,
    this.createdAt,
  });

  factory CoinSellerSale.fromMap(String id, Map<String, dynamic> data) {
    int num_(String key) {
      final v = data[key];
      return v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    }

    final created = data['createdAt'];
    return CoinSellerSale(
      id: id,
      sellerUid: '${data['sellerUid'] ?? ''}',
      buyerUid: '${data['buyerUid'] ?? ''}',
      buyerName: '${data['buyerName'] ?? ''}',
      buyerZomeoId: '${data['buyerZomeoId'] ?? ''}',
      depositUsd: num_('depositUsd'),
      baseCoins: num_('baseCoins'),
      commissionCoins: num_('commissionCoins'),
      totalCoins: num_('totalCoins'),
      vipTier: num_('vipTier'),
      vipDays: num_('vipDays'),
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

/// Coin Seller panel logic.
///
/// A Coin Seller (Coin Seller / Coin Seller VIP tag, or the
/// COIN SELLER frame equipped) sells coins from their own wallet:
/// the coins are deducted from the seller and credited to the
/// buyer in one Firestore transaction, with a sale receipt, both
/// wallet ledger entries and a buyer notification. Coins are
/// never minted here.
///
/// Recharge follows the final policy: 1 Dollar = 40,000 Coins.
/// The Dollar Coin Reward Sheet packs credit base coins +
/// commission coins and grant their VIP reward automatically.
/// A Coin Seller may also grant VIP 1 to VIP 4 (30 days).
class CoinSellerService {
  CoinSellerService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  /// Highest VIP a Coin Seller may grant by hand.
  static const int maxManualVipTier = 4;
  static const int manualVipDays = 30;

  /// Custom recharge limits (policy packs go higher and are
  /// checked against the exact reward sheet instead).
  static const int maxCustomCoins = 10000000;
  static const int maxCustomDollars = 1500;

  static bool hasCoinSellerTag(List<String> tags) => tags.any((t) {
    final tag = t.trim().toLowerCase();
    return tag == 'coin seller' || tag == 'coin seller vip';
  });

  static bool isCoinSellerProfile(UserProfile? profile) {
    if (profile == null) return false;
    return hasCoinSellerTag(profile.tags) ||
        profile.equippedFrameId == 'coin-seller-frame';
  }

  /// Coins a custom dollar recharge credits: 1 Dollar = 40,000.
  static int coinsForDollars(int dollars) =>
      dollars * DollarMath.coinsPerDollar;

  String _newId() =>
      'coin_sale_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  Stream<List<CoinSellerSale>> salesStream(String sellerUid) {
    if (sellerUid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('coinSellerSales')
        .where('sellerUid', isEqualTo: sellerUid)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final sales = snapshot.docs
              .map((doc) => CoinSellerSale.fromMap(doc.id, doc.data()))
              .toList();
          sales.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return sales;
        });
  }

  /// Sell a Dollar Coin Reward Sheet pack: base + commission
  /// coins to the buyer and the pack VIP reward automatically.
  Future<CoinSellerSale> rechargePack({
    required UserProfile seller,
    required UserProfile buyer,
    required DepositReward pack,
  }) {
    return _recharge(
      seller: seller,
      buyer: buyer,
      depositUsd: pack.depositUsd,
      baseCoins: pack.baseCoins,
      commissionCoins: pack.commissionCoins,
      vipTier: pack.vipTier,
      vipDays: pack.vipDays,
    );
  }

  /// Custom recharge by dollar amount at 1 Dollar = 40,000 Coins.
  Future<CoinSellerSale> rechargeDollars({
    required UserProfile seller,
    required UserProfile buyer,
    required int dollars,
  }) {
    if (dollars < 1 || dollars > maxCustomDollars) {
      throw const CoinSellerException(
        'Enter a dollar amount between 1 and 1,500.',
      );
    }
    return _recharge(
      seller: seller,
      buyer: buyer,
      depositUsd: dollars,
      baseCoins: coinsForDollars(dollars),
      commissionCoins: 0,
      vipTier: 0,
      vipDays: 0,
    );
  }

  /// Custom recharge by exact coin amount.
  Future<CoinSellerSale> rechargeCoins({
    required UserProfile seller,
    required UserProfile buyer,
    required int coins,
  }) {
    if (coins < 1 || coins > maxCustomCoins) {
      throw const CoinSellerException('Enter coins between 1 and 10,000,000.');
    }
    return _recharge(
      seller: seller,
      buyer: buyer,
      depositUsd: 0,
      baseCoins: coins,
      commissionCoins: 0,
      vipTier: 0,
      vipDays: 0,
    );
  }

  /// Grant VIP 1 to VIP 4 for 30 days, with no coin transfer.
  Future<CoinSellerSale> grantVip({
    required UserProfile seller,
    required UserProfile buyer,
    required int tier,
  }) {
    if (tier < 1 || tier > maxManualVipTier) {
      throw const CoinSellerException(
        'A Coin Seller can only grant VIP 1 to VIP 4.',
      );
    }
    return _recharge(
      seller: seller,
      buyer: buyer,
      depositUsd: 0,
      baseCoins: 0,
      commissionCoins: 0,
      vipTier: tier,
      vipDays: manualVipDays,
    );
  }

  Future<CoinSellerSale> _recharge({
    required UserProfile seller,
    required UserProfile buyer,
    required int depositUsd,
    required int baseCoins,
    required int commissionCoins,
    required int vipTier,
    required int vipDays,
  }) async {
    if (seller.uid.isEmpty || buyer.uid.isEmpty) {
      throw const CoinSellerException('Please log in again and try again.');
    }
    if (seller.uid == buyer.uid) {
      throw const CoinSellerException(
        'You cannot recharge your own ID from the Coin Seller panel.',
      );
    }
    final totalCoins = baseCoins + commissionCoins;
    final saleId = _newId();
    final saleRef = firestore.collection('coinSellerSales').doc(saleId);
    final sellerWalletRef = firestore.collection('wallets').doc(seller.uid);
    final buyerWalletRef = firestore.collection('wallets').doc(buyer.uid);
    final buyerRef = firestore.collection('users').doc(buyer.uid);
    final inventoryRef = vipTier > 0
        ? buyerRef.collection('inventory').doc('vip-$vipTier')
        : null;
    final notificationRef = firestore
        .collection('notifications')
        .doc(buyer.uid)
        .collection('items')
        .doc(saleId);

    await firestore.runTransaction((transaction) async {
      final sellerWallet = await transaction.get(sellerWalletRef);
      final buyerWallet = totalCoins > 0
          ? await transaction.get(buyerWalletRef)
          : null;
      final inventory = inventoryRef == null
          ? null
          : await transaction.get(inventoryRef);

      if (totalCoins > 0) {
        if (!sellerWallet.exists) {
          throw const CoinSellerException(
            'Your wallet is not ready yet. Open Wallet once, then try again.',
          );
        }
        if (buyerWallet == null || !buyerWallet.exists) {
          throw CoinSellerException(
            '${buyer.nickname} has not opened a wallet yet. '
            'Ask the buyer to open Wallet once, then recharge again.',
          );
        }
        final sellerCoins =
            (sellerWallet.data()?['coins'] as num?)?.toInt() ?? 0;
        if (totalCoins > sellerCoins) {
          throw CoinSellerException(
            'You have $sellerCoins coins in your seller wallet. '
            'This recharge needs $totalCoins coins.',
          );
        }
        final buyerCoins = (buyerWallet.data()?['coins'] as num?)?.toInt() ?? 0;
        transaction.update(sellerWalletRef, {
          'coins': sellerCoins - totalCoins,
          'lastTransactionId': '${saleId}_seller',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.update(buyerWalletRef, {
          'coins': buyerCoins + totalCoins,
          'lastTransactionId': '${saleId}_buyer',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction
            .set(firestore.collection('walletLedger').doc('${saleId}_seller'), {
              'uid': seller.uid,
              'type': 'coin_seller_sale',
              'label': 'Coins sold to ${buyer.nickname}',
              'amountCoins': -totalCoins,
              'amountBeans': 0,
              'relatedId': saleId,
              'createdAt': FieldValue.serverTimestamp(),
            });
        transaction
            .set(firestore.collection('walletLedger').doc('${saleId}_buyer'), {
              'uid': buyer.uid,
              'type': 'coin_recharge',
              'label': 'Coin recharge from ${seller.nickname}',
              'amountCoins': totalCoins,
              'amountBeans': 0,
              'relatedId': saleId,
              'createdAt': FieldValue.serverTimestamp(),
            });
      }

      if (vipTier > 0 && inventoryRef != null) {
        final item = EconomyCatalog.vipItem(vipTier);
        // Never shorten a longer or permanent VIP the buyer
        // already holds: keep the later expiry.
        DateTime? expiresAt;
        if (vipDays > 0) {
          expiresAt = DateTime.now().add(Duration(days: vipDays));
          final existing = inventory?.data()?['expiresAt'];
          if (inventory != null && inventory.exists && existing == null) {
            expiresAt = null;
          } else if (existing is Timestamp &&
              existing.toDate().isAfter(expiresAt)) {
            expiresAt = existing.toDate();
          }
        }
        transaction.set(inventoryRef, {
          'itemId': item.id,
          'name': item.name,
          'category': item.category,
          'price': item.price,
          'perDay': item.perDay,
          'lastTransactionId': saleId,
          'acquiredAt': FieldValue.serverTimestamp(),
          'expiresAt': expiresAt == null ? null : Timestamp.fromDate(expiresAt),
          'grantedBy': seller.uid,
          'grantSource': 'coin_seller_recharge',
        }, SetOptions(merge: true));
        // Only raise the shown tier, never lower a higher VIP
        // the buyer already has.
        if (vipTier >= buyer.vipTier) {
          transaction.update(buyerRef, {
            'vipTier': vipTier,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      transaction.set(saleRef, {
        'sellerUid': seller.uid,
        'sellerName': seller.nickname,
        'sellerZomeoId': seller.zomeoId,
        'buyerUid': buyer.uid,
        'buyerName': buyer.nickname,
        'buyerZomeoId': buyer.zomeoId,
        'depositUsd': depositUsd,
        'baseCoins': baseCoins,
        'commissionCoins': commissionCoins,
        'totalCoins': totalCoins,
        'vipTier': vipTier,
        'vipDays': vipDays,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final vipText = vipTier > 0
          ? ' VIP $vipTier ${vipDays > 0 ? 'for $vipDays days' : 'permanent'} is also active.'
          : '';
      transaction.set(notificationRef, {
        'recipientUid': buyer.uid,
        'actorUid': seller.uid,
        'actorName': seller.nickname,
        'type': 'coin_recharge',
        'title': totalCoins > 0 ? 'Coin recharge' : 'VIP $vipTier received',
        'body': totalCoins > 0
            ? 'You received $totalCoins coins from Coin Seller '
                  '${seller.nickname}.$vipText'
            : 'Coin Seller ${seller.nickname} gave you VIP $vipTier '
                  'for $vipDays days.',
        'relatedId': saleId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    return CoinSellerSale(
      id: saleId,
      sellerUid: seller.uid,
      buyerUid: buyer.uid,
      buyerName: buyer.nickname,
      buyerZomeoId: buyer.zomeoId,
      depositUsd: depositUsd,
      baseCoins: baseCoins,
      commissionCoins: commissionCoins,
      totalCoins: totalCoins,
      vipTier: vipTier,
      vipDays: vipDays,
      createdAt: DateTime.now(),
    );
  }
}
