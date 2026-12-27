import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

class CoinResellerException implements Exception {
  final String message;
  const CoinResellerException(this.message);

  @override
  String toString() => message;
}

/// One Coin Reseller transfer record, stored in the
/// `coinResellerSales` collection as the permanent receipt.
class CoinResellerSale {
  final String id;
  final String resellerUid;
  final String buyerUid;
  final String buyerName;
  final String buyerZomeoId;
  final int totalCoins;
  final String note;
  final DateTime? createdAt;

  const CoinResellerSale({
    required this.id,
    required this.resellerUid,
    required this.buyerUid,
    required this.buyerName,
    required this.buyerZomeoId,
    required this.totalCoins,
    this.note = '',
    this.createdAt,
  });

  factory CoinResellerSale.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return CoinResellerSale(
      id: id,
      resellerUid: '${data['resellerUid'] ?? ''}',
      buyerUid: '${data['buyerUid'] ?? ''}',
      buyerName: '${data['buyerName'] ?? ''}',
      buyerZomeoId: '${data['buyerZomeoId'] ?? ''}',
      totalCoins: data['totalCoins'] is num
          ? (data['totalCoins'] as num).toInt()
          : int.tryParse('${data['totalCoins']}') ?? 0,
      note: '${data['note'] ?? ''}',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

/// The Coin Reseller's separate selling wallet
/// (`coinResellerWallets/{uid}`). It is NOT the reseller's
/// personal wallet: personal coins are never shown in the
/// panel and never touched by a transfer. The balance only
/// grows when the Global Manager loads it.
class CoinResellerWallet {
  final int coins;
  final int totalLoaded;
  final int totalSold;
  const CoinResellerWallet({
    this.coins = 0,
    this.totalLoaded = 0,
    this.totalSold = 0,
  });

  factory CoinResellerWallet.fromMap(Map<String, dynamic>? data) {
    int num_(String key) {
      final v = data?[key];
      return v is num ? v.toInt() : int.tryParse('$v') ?? 0;
    }

    return CoinResellerWallet(
      coins: num_('coins'),
      totalLoaded: num_('totalLoaded'),
      totalSold: num_('totalSold'),
    );
  }
}

/// Coin Reseller panel logic (new role, Dec 27, 2026).
///
/// Only the Global Manager can give or remove the Coin
/// Reseller tag, from the Global Manager Panel. The tag opens
/// the Coin Reseller Panel in the Me menu; removing the tag
/// closes it. A reseller transfers coins from their separate
/// reseller wallet to a recipient ID in one transaction, with
/// a sale receipt, both ledger entries and a recipient
/// notification. Transfer fee is FREE.
///
/// Panel functions are built in the Coin Seller panel shape
/// (reseller wallet, transfer, recent sales) until the client
/// confirms the final function list.
class CoinResellerService {
  CoinResellerService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  static const String tag = 'Coin Reseller';
  static const int maxTransferCoins = 10000000;
  static const int maxNoteLength = 100;
  static const List<int> transferQuickAmounts = [1000, 5000, 10000];

  static bool hasCoinResellerTag(List<String> tags) =>
      tags.any((t) => t.trim().toLowerCase() == 'coin reseller');

  static bool isCoinResellerProfile(UserProfile? profile) =>
      profile != null && hasCoinResellerTag(profile.tags);

  static String? transferError(int coins, int balance) {
    if (coins < 1) return 'Enter the coins amount to transfer.';
    if (coins > maxTransferCoins) {
      return 'Enter coins between 1 and 10,000,000.';
    }
    if (coins > balance) {
      return 'You have $balance coins in your Coin Reseller wallet. '
          'This transfer needs $coins coins. Ask the Global Manager '
          'to load your Coin Reseller wallet first, then transfer again.';
    }
    return null;
  }

  static String _storedString(Map<String, dynamic>? data, String key) {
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

  static String _clip(String value, int max, {String fallback = ''}) {
    final clean = value.trim().isEmpty ? fallback : value;
    return clean.length <= max ? clean : clean.substring(0, max);
  }

  /// Live separate Coin Reseller wallet balance. A reseller who
  /// has never been loaded reads as 0, never as personal coins.
  Stream<CoinResellerWallet> resellerWalletStream(String resellerUid) {
    if (resellerUid.isEmpty) {
      return Stream.value(const CoinResellerWallet());
    }
    return firestore
        .collection('coinResellerWallets')
        .doc(resellerUid)
        .snapshots()
        .map((snapshot) => CoinResellerWallet.fromMap(snapshot.data()));
  }

  Stream<List<CoinResellerSale>> salesStream(String resellerUid) {
    if (resellerUid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('coinResellerSales')
        .where('resellerUid', isEqualTo: resellerUid)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final sales = snapshot.docs
              .map((doc) => CoinResellerSale.fromMap(doc.id, doc.data()))
              .toList();
          sales.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return sales;
        });
  }

  /// Transfer coins to a recipient ID from the separate
  /// reseller wallet, with an optional note. Fee is FREE: the
  /// recipient receives exactly the amount deducted.
  Future<CoinResellerSale> transferCoins({
    required UserProfile reseller,
    required UserProfile recipient,
    required int coins,
    String note = '',
    String? idempotencyKey,
  }) async {
    if (coins < 1 || coins > maxTransferCoins) {
      throw const CoinResellerException(
        'Enter coins between 1 and 10,000,000.',
      );
    }
    if (note.trim().length > maxNoteLength) {
      throw const CoinResellerException(
        'The note can be at most 100 characters.',
      );
    }
    if (reseller.uid.isEmpty || recipient.uid.isEmpty) {
      throw const CoinResellerException('Please log in again and try again.');
    }
    if (reseller.uid == recipient.uid) {
      throw const CoinResellerException(
        'You cannot transfer coins to your own ID.',
      );
    }
    final cleanNote = note.trim();
    // One confirm intent = one sale document. Double-tap or a
    // timeout retry with the same key returns the existing
    // sale instead of deducting twice.
    final saleId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'reseller_sale_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        : idempotencyKey;
    final saleRef = firestore.collection('coinResellerSales').doc(saleId);
    final resellerWalletRef = firestore
        .collection('coinResellerWallets')
        .doc(reseller.uid);
    final buyerWalletRef = firestore.collection('wallets').doc(recipient.uid);
    final buyerRef = firestore.collection('users').doc(recipient.uid);
    final resellerRef = firestore.collection('users').doc(reseller.uid);
    final notificationRef = firestore
        .collection('notifications')
        .doc(recipient.uid)
        .collection('items')
        .doc(saleId);

    var saleBuyerName = recipient.nickname;
    var saleBuyerZomeoId = recipient.zomeoId;
    CoinResellerSale? existingSale;
    await firestore.runTransaction((transaction) async {
      final existing = await transaction.get(saleRef);
      if (existing.exists) {
        final found = CoinResellerSale.fromMap(
          saleId,
          existing.data() ?? const {},
        );
        if (found.resellerUid != reseller.uid ||
            found.buyerUid != recipient.uid ||
            found.totalCoins != coins) {
          throw const CoinResellerException(
            'This transfer was already completed with different '
            'details. Please start a new transfer.',
          );
        }
        existingSale = found;
        return;
      }
      // Sequential reads: parallel transaction.get calls can
      // race on the platform channel and abort the transfer.
      final resellerWallet = await transaction.get(resellerWalletRef);
      final resellerDoc = await transaction.get(resellerRef);
      final buyerDoc = await transaction.get(buyerRef);
      final buyerWallet = await transaction.get(buyerWalletRef);
      if (!resellerDoc.exists || !buyerDoc.exists) {
        throw const CoinResellerException(
          'This ID was not found. Check the ID and try again.',
        );
      }
      final resellerTags = resellerDoc.data()?['tags'];
      final stillReseller =
          resellerTags is List &&
          resellerTags.any((t) => '$t'.trim().toLowerCase() == 'coin reseller');
      if (!stillReseller) {
        throw const CoinResellerException(
          'Coin Reseller access is not enabled for this account. '
          'The panel opens on the ID with the Coin Reseller tag.',
        );
      }
      // Exact stored identity, never the possibly stale
      // in-memory profile (same rule as Coin Seller sales).
      final resellerName = _storedString(resellerDoc.data(), 'nickname');
      final resellerZomeoId = _storedId(resellerDoc.data(), 'zomeoId');
      final buyerName = _storedString(buyerDoc.data(), 'nickname');
      final buyerZomeoId = _storedId(buyerDoc.data(), 'zomeoId');
      final resellerDisplay = resellerName.trim().isEmpty
          ? reseller.nickname
          : resellerName;
      final buyerDisplay = buyerName.trim().isEmpty
          ? recipient.nickname
          : buyerName;
      saleBuyerName = buyerName;
      saleBuyerZomeoId = buyerZomeoId;

      final balance = CoinResellerWallet.fromMap(resellerWallet.data());
      if (coins > balance.coins) {
        throw CoinResellerException(
          'You have ${balance.coins} coins in your Coin Reseller '
          'wallet. This transfer needs $coins coins. Ask the '
          'Global Manager to load your Coin Reseller wallet '
          'first, then try again.',
        );
      }
      transaction.update(resellerWalletRef, {
        'uid': reseller.uid,
        'coins': balance.coins - coins,
        'totalLoaded': balance.totalLoaded,
        'totalSold': balance.totalSold + coins,
        'lastTransactionId': '${saleId}_reseller',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (buyerWallet.exists) {
        transaction.update(buyerWalletRef, {
          'uid': recipient.uid,
          'coins': _storedInt(buyerWallet.data(), 'coins') + coins,
          'lastTransactionId': '${saleId}_buyer',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Fresh recipient who never opened Wallet: create it
        // in the same transaction (welcome coins + transfer).
        transaction.set(buyerWalletRef, {
          'uid': recipient.uid,
          'nickname': _clip(buyerName, 80),
          'country': _clip(_storedString(buyerDoc.data(), 'country'), 40),
          'level': _storedInt(buyerDoc.data(), 'level').clamp(0, 100) == 0
              ? 1
              : _storedInt(buyerDoc.data(), 'level').clamp(0, 100),
          'coins': 100000 + coins,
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
            .collection('coinResellerWalletLedger')
            .doc('${saleId}_reseller'),
        {
          'uid': reseller.uid,
          'type': 'coin_reseller_sale',
          'label': _clip(
            'Coins transferred to $buyerDisplay',
            140,
            fallback: 'Coin Reseller transfer',
          ),
          'amountCoins': -coins,
          'relatedId': saleId,
          'createdAt': FieldValue.serverTimestamp(),
        },
      );
      transaction
          .set(firestore.collection('walletLedger').doc('${saleId}_buyer'), {
            'uid': recipient.uid,
            'type': 'coin_reseller_recharge',
            'label': _clip(
              'Coin transfer from $resellerDisplay',
              140,
              fallback: 'Coin transfer',
            ),
            'amountCoins': coins,
            'amountBeans': 0,
            'relatedId': saleId,
            'createdAt': FieldValue.serverTimestamp(),
          });
      transaction.set(saleRef, {
        'resellerUid': reseller.uid,
        'resellerName': _clip(resellerName, 80),
        'resellerZomeoId': _clip(resellerZomeoId, 20),
        'buyerUid': recipient.uid,
        'buyerName': _clip(buyerName, 80),
        'buyerZomeoId': _clip(buyerZomeoId, 20),
        'totalCoins': coins,
        'kind': 'transfer',
        'note': cleanNote,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(notificationRef, {
        'recipientUid': recipient.uid,
        'actorUid': reseller.uid,
        'actorName': _clip(resellerDisplay, 40, fallback: 'Coin Reseller'),
        'type': 'coin_reseller_transfer',
        'title': 'Coin transfer',
        'body': _clip(
          'You received $coins coins from Coin Reseller '
          '$resellerDisplay.'
          '${cleanNote.isEmpty ? '' : ' Note: $cleanNote'}',
          180,
          fallback: 'You received coins from a Coin Reseller.',
        ),
        'relatedId': saleId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });

    if (existingSale != null) return existingSale!;
    return CoinResellerSale(
      id: saleId,
      resellerUid: reseller.uid,
      buyerUid: recipient.uid,
      buyerName: saleBuyerName,
      buyerZomeoId: saleBuyerZomeoId,
      totalCoins: coins,
      note: cleanNote,
      createdAt: DateTime.now(),
    );
  }
}
