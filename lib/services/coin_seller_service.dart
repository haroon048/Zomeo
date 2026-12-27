import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/economy_catalog.dart';
import '../models/salary_plan.dart';
import 'commission_service.dart';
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

  /// 'recharge', 'transfer' or 'vip_grant'.
  final String kind;

  /// Optional transfer note (max 100 characters).
  final String note;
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
    this.kind = 'recharge',
    this.note = '',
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
      kind: '${data['kind'] ?? 'recharge'}',
      note: '${data['note'] ?? ''}',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

/// The Coin Seller's separate selling wallet
/// (`coinSellerWallets/{uid}`). It is NOT the seller's personal
/// wallet: personal coins are never touched by a sale, and the
/// selling balance only grows when the Global Manager loads it
/// or the seller moves their own coins into it.
class CoinSellerWallet {
  final int coins;
  final int totalLoaded;
  final int totalSold;
  const CoinSellerWallet({
    this.coins = 0,
    this.totalLoaded = 0,
    this.totalSold = 0,
  });

  factory CoinSellerWallet.fromMap(Map<String, dynamic>? data) {
    int num_(String key) {
      final v = data?[key];
      return v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    }

    return CoinSellerWallet(
      coins: num_('coins'),
      totalLoaded: num_('totalLoaded'),
      totalSold: num_('totalSold'),
    );
  }
}

/// Coin Seller panel logic.
///
/// A Coin Seller (Coin Seller / Coin Seller VIP tag, or the
/// COIN SELLER frame equipped) sells coins from their separate
/// Coin Seller wallet: the coins are deducted from that wallet
/// and credited to the buyer's personal wallet in one Firestore
/// transaction, with a sale receipt, both ledger entries and a
/// buyer notification. Coins are never minted here, and the
/// seller's personal wallet balance never changes in a sale.
///
/// Recharge follows the final policy: 1 Dollar = 60,000 Coins.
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

  /// Transfer screen quick amounts, exact as the design.
  static const List<int> transferQuickAmounts = [1000, 5000, 10000];

  /// Transfer note limit, exact as the design counter (0/100).
  static const int maxNoteLength = 100;

  /// Null when a transfer of [coins] from a wallet holding
  /// [balance] coins may go ahead; otherwise the exact reason.
  static String? transferError(int coins, int balance) {
    if (coins < 1) return 'Enter the coins amount to transfer.';
    if (coins > maxCustomCoins) {
      return 'Enter coins between 1 and 10,000,000.';
    }
    if (coins > balance) {
      return 'You have $balance coins in your Coin Seller wallet. '
          'This transfer needs $coins coins. Load the Coin Seller '
          'wallet first, then transfer again.';
    }
    return null;
  }

  static bool hasCoinSellerTag(List<String> tags) => tags.any((t) {
    final tag = t.trim().toLowerCase();
    return tag == 'coin seller' || tag == 'coin seller vip';
  });

  static bool isCoinSellerProfile(UserProfile? profile) {
    if (profile == null) return false;
    return hasCoinSellerTag(profile.tags) ||
        profile.equippedFrameId == 'coin-seller-frame';
  }

  /// Coins a custom dollar recharge credits: 1 Dollar = 60,000.
  static int coinsForDollars(int dollars) =>
      dollars * DollarMath.coinsPerDollar;

  String _newId() =>
      'coin_sale_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';

  // Rules compare sale/wallet identity fields exactly with the
  // stored users document (profileData(uid).get(field, default)).
  // The in-memory profile is not that document: UserProfile.fromMap
  // defaults a missing country to 'PK', upper-cases it, stringifies
  // a numeric zomeoId and can be stale after a rename, so writing
  // seller.nickname / buyer.zomeoId / buyer.country from memory
  // permission-denied the whole transfer. Mirror the stored doc
  // with the same defaults the rules use, never blind-cast legacy
  // fields, and keep every label/notification inside its rules
  // size limit (a 100-char note plus names overflowed the
  // 180-char notification body and denied the transfer).
  static String _storedString(Map<String, dynamic>? data, String key) {
    final value = data?[key];
    return value is String ? value : '';
  }

  // Legacy profiles can store zomeoId as a number (early IDs).
  // The sale receipt must carry the same ID as text; rules accept
  // the stored value in either type (see coinSellerSales create).
  static String _storedId(Map<String, dynamic>? data, String key) {
    final value = data?[key];
    if (value is String) return value;
    if (value is num) return '${value.toInt()}';
    return '';
  }

  static int _storedInt(Map<String, dynamic>? data, String key, int fallback) {
    final value = data?[key];
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  static String _clip(String value, int max, {String fallback = ''}) {
    final clean = value.trim().isEmpty ? fallback : value;
    return clean.length <= max ? clean : clean.substring(0, max);
  }

  /// Live separate Coin Seller wallet balance. A seller who has
  /// never been loaded reads as 0, never as their personal coins.
  Stream<CoinSellerWallet> sellerWalletStream(String sellerUid) {
    if (sellerUid.isEmpty) return Stream.value(const CoinSellerWallet());
    return firestore
        .collection('coinSellerWallets')
        .doc(sellerUid)
        .snapshots()
        .map((snapshot) => CoinSellerWallet.fromMap(snapshot.data()));
  }

  /// Move the seller's own personal coins into the separate Coin
  /// Seller wallet, so they can be sold/transferred from there.
  /// Personal wallet, seller wallet and both ledger entries move
  /// in one transaction; no coins are created or lost.
  Future<void> moveOwnCoins({
    required UserProfile seller,
    required int coins,
    String? idempotencyKey,
  }) async {
    if (coins < 1 || coins > maxCustomCoins) {
      throw const CoinSellerException('Enter coins between 1 and 10,000,000.');
    }
    // One confirm intent = one move. A timeout retry with the
    // same key finds its ledger entry and does not move twice.
    final txId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'coin_seller_move_${_newId()}'
        : idempotencyKey;
    final personalRef = firestore.collection('wallets').doc(seller.uid);
    final sellerWalletRef = firestore
        .collection('coinSellerWallets')
        .doc(seller.uid);
    await firestore.runTransaction((transaction) async {
      final existingMove = await transaction.get(
        firestore.collection('coinSellerWalletLedger').doc(txId),
      );
      if (existingMove.exists) {
        final moved = _storedInt(existingMove.data(), 'amountCoins', 0);
        if (moved != coins ||
            _storedString(existingMove.data(), 'uid') != seller.uid) {
          throw const CoinSellerException(
            'This move was already completed with different details. '
            'Please start a new move.',
          );
        }
        return;
      }
      final personal = await transaction.get(personalRef);
      final sellerWallet = await transaction.get(sellerWalletRef);
      if (!personal.exists) {
        throw const CoinSellerException(
          'Your wallet is not ready yet. Open Wallet once, then try again.',
        );
      }
      final personalCoins = _storedInt(personal.data(), 'coins', 0);
      if (coins > personalCoins) {
        throw CoinSellerException(
          'You have $personalCoins coins in your personal wallet. '
          'This move needs $coins coins.',
        );
      }
      final current = CoinSellerWallet.fromMap(sellerWallet.data());
      transaction.update(personalRef, {
        'coins': personalCoins - coins,
        'lastTransactionId': '${txId}_personal',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      final sellerData = {
        'uid': seller.uid,
        'coins': current.coins + coins,
        'totalLoaded': current.totalLoaded + coins,
        'totalSold': current.totalSold,
        'lastTransactionId': txId,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (sellerWallet.exists) {
        transaction.update(sellerWalletRef, sellerData);
      } else {
        transaction.set(sellerWalletRef, {
          ...sellerData,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction
          .set(firestore.collection('walletLedger').doc('${txId}_personal'), {
            'uid': seller.uid,
            'type': 'coin_seller_wallet_move',
            'label': 'Coins moved to Coin Seller wallet',
            'amountCoins': -coins,
            'amountBeans': 0,
            'relatedId': txId,
            'createdAt': FieldValue.serverTimestamp(),
          });
      transaction
          .set(firestore.collection('coinSellerWalletLedger').doc(txId), {
            'uid': seller.uid,
            'type': 'own_move_in',
            'label': 'Coins moved from personal wallet',
            'amountCoins': coins,
            'relatedId': txId,
            'createdAt': FieldValue.serverTimestamp(),
          });
    });
  }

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
    String? idempotencyKey,
  }) async {
    final rate = (await CommissionService().settings()).coinsPerDollar;
    final base = pack.depositUsd * rate;
    return _recharge(
      seller: seller,
      buyer: buyer,
      depositUsd: pack.depositUsd,
      baseCoins: base,
      commissionCoins: base ~/ 20,
      vipTier: pack.vipTier,
      vipDays: pack.vipDays,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Custom recharge by dollar amount at 1 Dollar = 60,000 Coins.
  Future<CoinSellerSale> rechargeDollars({
    required UserProfile seller,
    required UserProfile buyer,
    required int dollars,
    String? idempotencyKey,
  }) async {
    if (dollars < 1 || dollars > maxCustomDollars) {
      throw const CoinSellerException(
        'Enter a dollar amount between 1 and 1,500.',
      );
    }
    final rate = (await CommissionService().settings()).coinsPerDollar;
    return _recharge(
      seller: seller,
      buyer: buyer,
      depositUsd: dollars,
      baseCoins: dollars * rate,
      commissionCoins: 0,
      vipTier: 0,
      vipDays: 0,
      idempotencyKey: idempotencyKey,
    );
  }

  /// Custom recharge by exact coin amount.
  Future<CoinSellerSale> rechargeCoins({
    required UserProfile seller,
    required UserProfile buyer,
    required int coins,
    String? idempotencyKey,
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
      idempotencyKey: idempotencyKey,
    );
  }

  /// Transfer coins to a recipient ID from the seller wallet,
  /// with an optional note. Transfer fee is FREE: the recipient
  /// receives exactly the amount deducted.
  Future<CoinSellerSale> transferCoins({
    required UserProfile seller,
    required UserProfile recipient,
    required int coins,
    String note = '',
    String? idempotencyKey,
  }) {
    if (coins < 1 || coins > maxCustomCoins) {
      throw const CoinSellerException('Enter coins between 1 and 10,000,000.');
    }
    if (note.trim().length > maxNoteLength) {
      throw const CoinSellerException(
        'The note can be at most 100 characters.',
      );
    }
    return _recharge(
      seller: seller,
      buyer: recipient,
      depositUsd: 0,
      baseCoins: coins,
      commissionCoins: 0,
      vipTier: 0,
      vipDays: 0,
      kind: 'transfer',
      note: note.trim(),
      idempotencyKey: idempotencyKey,
    );
  }

  /// Grant VIP 1 to VIP 4 for 30 days, with no coin transfer.
  Future<CoinSellerSale> grantVip({
    required UserProfile seller,
    required UserProfile buyer,
    required int tier,
    String? idempotencyKey,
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
      kind: 'vip_grant',
      idempotencyKey: idempotencyKey,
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
    String kind = 'recharge',
    String note = '',
    String? idempotencyKey,
  }) async {
    if (seller.uid.isEmpty || buyer.uid.isEmpty) {
      throw const CoinSellerException('Please log in again and try again.');
    }
    if (seller.uid == buyer.uid) {
      throw CoinSellerException(
        kind == 'transfer'
            ? 'You cannot transfer coins to your own ID.'
            : 'You cannot recharge your own ID from the Coin Seller panel.',
      );
    }
    final totalCoins = baseCoins + commissionCoins;
    // Idempotency: one confirm intent = one sale document.
    // Double-tap / timeout retry with the same key returns the
    // existing sale instead of deducting twice.
    final saleId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? _newId()
        : idempotencyKey;
    final saleRef = firestore.collection('coinSellerSales').doc(saleId);
    final sellerWalletRef = firestore
        .collection('coinSellerWallets')
        .doc(seller.uid);
    final buyerWalletRef = firestore.collection('wallets').doc(buyer.uid);
    final buyerRef = firestore.collection('users').doc(buyer.uid);
    final sellerRef = firestore.collection('users').doc(seller.uid);
    final inventoryRef = vipTier > 0
        ? buyerRef.collection('inventory').doc('vip-$vipTier')
        : null;
    final notificationRef = firestore
        .collection('notifications')
        .doc(buyer.uid)
        .collection('items')
        .doc(saleId);

    var saleBuyerName = buyer.nickname;
    var saleBuyerZomeoId = buyer.zomeoId;
    CoinSellerSale? existingSale;
    await firestore.runTransaction((transaction) async {
      final existing = await transaction.get(saleRef);
      if (existing.exists) {
        final found = CoinSellerSale.fromMap(
          saleId,
          existing.data() ?? const {},
        );
        // Same key + same details = safe retry. Same key with a
        // different recipient/amount must never silently report
        // the old sale as the new transfer.
        if (found.sellerUid != seller.uid ||
            found.buyerUid != buyer.uid ||
            found.totalCoins != totalCoins ||
            found.vipTier != vipTier ||
            found.kind != kind) {
          throw const CoinSellerException(
            'This transfer was already completed with different '
            'details. Please start a new transfer.',
          );
        }
        existingSale = found;
        return;
      }
      // Sequential reads: parallel transaction.get calls can race
      // on the platform channel and abort the whole transfer.
      final sellerWallet = await transaction.get(sellerWalletRef);
      final sellerDoc = await transaction.get(sellerRef);
      final buyerDoc = await transaction.get(buyerRef);
      final sellerData = sellerDoc.data();
      final buyerData = buyerDoc.data();
      final buyerWallet = totalCoins > 0
          ? await transaction.get(buyerWalletRef)
          : null;
      final inventory = inventoryRef == null
          ? null
          : await transaction.get(inventoryRef);
      if (!sellerDoc.exists || !buyerDoc.exists) {
        throw const CoinSellerException(
          'This ID was not found. Check the ID and try again.',
        );
      }
      // Exact stored identity (see _storedString): sale receipt,
      // fresh buyer wallet, labels and notification all use these,
      // never the possibly stale/defaulted in-memory profile.
      final sellerName = _storedString(sellerData, 'nickname');
      final sellerZomeoId = _storedId(sellerData, 'zomeoId');
      final buyerName = _storedString(buyerData, 'nickname');
      final buyerZomeoId = _storedId(buyerData, 'zomeoId');
      final sellerDisplay = sellerName.trim().isEmpty
          ? seller.nickname
          : sellerName;
      final buyerDisplay = buyerName.trim().isEmpty
          ? buyer.nickname
          : buyerName;
      final storedBuyerVipTier = _storedInt(buyerData, 'vipTier', 0);
      saleBuyerName = buyerName;
      saleBuyerZomeoId = buyerZomeoId;

      if (totalCoins > 0) {
        // Separate Coin Seller wallet only. A seller who was never
        // loaded has balance 0 here even if their personal wallet
        // is full, and the message says exactly how to load it.
        final sellerBalance = CoinSellerWallet.fromMap(sellerWallet.data());
        if (totalCoins > sellerBalance.coins) {
          throw CoinSellerException(
            'You have ${sellerBalance.coins} coins in your Coin Seller '
            'wallet. This ${kind == 'transfer' ? 'transfer' : 'recharge'} '
            'needs $totalCoins coins. Load the Coin Seller wallet first '
            '(Global Manager load, or move your own coins into it), '
            'then try again.',
          );
        }
        transaction.update(sellerWalletRef, {
          'uid': seller.uid,
          'coins': sellerBalance.coins - totalCoins,
          'totalLoaded': sellerBalance.totalLoaded,
          'totalSold': sellerBalance.totalSold + totalCoins,
          'lastTransactionId': '${saleId}_seller',
          'updatedAt': FieldValue.serverTimestamp(),
        });
        if (buyerWallet != null && buyerWallet.exists) {
          final buyerCoins = _storedInt(buyerWallet.data(), 'coins', 0);
          transaction.update(buyerWalletRef, {
            'uid': buyer.uid,
            'coins': buyerCoins + totalCoins,
            'lastTransactionId': '${saleId}_buyer',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          // Recipient never opened Wallet: create their wallet in
          // the same transaction (welcome coins + this transfer)
          // instead of failing the transfer. This was the
          // "transfer failed" case for fresh IDs.
          transaction.set(buyerWalletRef, {
            'uid': buyer.uid,
            // Wallet-create rules caps: nickname 80, country 40,
            // level 0-100. Legacy values outside them denied the
            // transfer to a fresh recipient.
            'nickname': _clip(buyerName, 80),
            'country': _clip(_storedString(buyerData, 'country'), 40),
            'level': _storedInt(buyerData, 'level', 1).clamp(0, 100),
            'coins': 100000 + totalCoins,
            'beans': 0,
            'totalGiftSent': 0,
            'totalGiftReceived': 0,
            'lastDailyCheckInDate': '',
            'lastTransactionId': '${saleId}_buyer',
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        transaction.set(
          firestore
              .collection('coinSellerWalletLedger')
              .doc('${saleId}_seller'),
          {
            'uid': seller.uid,
            'type': 'coin_seller_sale',
            'label': _clip(
              kind == 'transfer'
                  ? 'Coins transferred to $buyerDisplay'
                  : 'Coins sold to $buyerDisplay',
              140,
              fallback: 'Coin Seller transfer',
            ),
            'amountCoins': -totalCoins,
            'relatedId': saleId,
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
        transaction
            .set(firestore.collection('walletLedger').doc('${saleId}_buyer'), {
              'uid': buyer.uid,
              'type': 'coin_recharge',
              'label': _clip(
                kind == 'transfer'
                    ? 'Coin transfer from $sellerDisplay'
                    : 'Coin recharge from $sellerDisplay',
                140,
                fallback: 'Coin recharge',
              ),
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
        });
        // Only raise the shown tier, never lower a higher VIP
        // the buyer already has. Compare with the stored tier:
        // a stale search snapshot lower than the stored tier made
        // rules (new tier >= stored tier) deny the whole sale.
        if (vipTier >= storedBuyerVipTier) {
          transaction.update(buyerRef, {
            'vipTier': vipTier,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      transaction.set(saleRef, {
        'sellerUid': seller.uid,
        // Sale rules cap names at 80 and IDs at 20.
        'sellerName': _clip(sellerName, 80),
        'sellerZomeoId': _clip(sellerZomeoId, 20),
        'buyerUid': buyer.uid,
        'buyerName': _clip(buyerName, 80),
        'buyerZomeoId': _clip(buyerZomeoId, 20),
        'depositUsd': depositUsd,
        'baseCoins': baseCoins,
        'commissionCoins': commissionCoins,
        'totalCoins': totalCoins,
        'vipTier': vipTier,
        'vipDays': vipDays,
        'kind': kind,
        'note': note,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final vipText = vipTier > 0
          ? ' VIP $vipTier ${vipDays > 0 ? 'for $vipDays days' : 'permanent'} is also active.'
          : '';
      transaction.set(notificationRef, {
        'recipientUid': buyer.uid,
        'actorUid': seller.uid,
        'actorName': _clip(sellerDisplay, 40, fallback: 'Coin Seller'),
        'type': 'coin_recharge',
        'title': totalCoins > 0
            ? (kind == 'transfer' ? 'Coin transfer' : 'Coin recharge')
            : 'VIP $vipTier received',
        'body': _clip(
          totalCoins > 0
              ? 'You received $totalCoins coins from Coin Seller '
                    '$sellerDisplay.$vipText'
                    '${note.isEmpty ? '' : ' Note: $note'}'
              : 'Coin Seller $sellerDisplay gave you VIP $vipTier '
                    'for $vipDays days.',
          180,
          fallback: 'You received coins from a Coin Seller.',
        ),
        'relatedId': saleId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    if (existingSale != null) return existingSale!;
    return CoinSellerSale(
      id: saleId,
      sellerUid: seller.uid,
      buyerUid: buyer.uid,
      buyerName: saleBuyerName,
      buyerZomeoId: saleBuyerZomeoId,
      depositUsd: depositUsd,
      baseCoins: baseCoins,
      commissionCoins: commissionCoins,
      totalCoins: totalCoins,
      vipTier: vipTier,
      vipDays: vipDays,
      kind: kind,
      note: note,
      createdAt: DateTime.now(),
    );
  }
}
