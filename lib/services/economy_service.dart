import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/economy_catalog.dart';
import '../models/gift_model.dart';
import '../models/room_model.dart';
import '../models/store_item.dart';
import '../models/user_profile.dart';
import '../models/wallet_model.dart';

class EconomyException implements Exception {
  final String message;
  const EconomyException(this.message);

  @override
  String toString() => message;
}

class EconomyService {
  EconomyService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  bool get isReady => Firebase.apps.isNotEmpty;

  DocumentReference<Map<String, dynamic>> _walletRef(String uid) =>
      firestore.collection('wallets').doc(uid);

  Map<String, dynamic> _walletData(
    UserProfile profile, {
    required int coins,
    required int beans,
    required int totalGiftSent,
    required int totalGiftReceived,
    required String lastTransactionId,
  }) {
    return {
      'uid': profile.uid,
      'nickname': profile.nickname,
      'country': profile.country,
      'level': profile.level,
      'coins': coins,
      'beans': beans,
      'totalGiftSent': totalGiftSent,
      'totalGiftReceived': totalGiftReceived,
      'lastDailyCheckInDate': '',
      'lastTransactionId': lastTransactionId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<void> ensureWallet(UserProfile profile) async {
    // Guest wallets are blocked by rules (coin farming). Never start a
    // transaction that is guaranteed to end in permission-denied.
    if (!isReady || profile.uid.isEmpty || profile.needsSetup) return;
    if (profile.isAnonymous) return;
    final walletRef = _walletRef(profile.uid);
    final ledgerId = '${profile.uid}_welcome';
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    final topUpId = '${profile.uid}_test_topup_v1';
    final topUpRef = firestore.collection('walletLedger').doc(topUpId);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      if (!wallet.exists) {
        transaction.set(
          walletRef,
          _walletData(
            profile,
            coins: EconomyCatalog.welcomeCoins,
            beans: 0,
            totalGiftSent: 0,
            totalGiftReceived: 0,
            lastTransactionId: ledgerId,
          ),
        );
        transaction.set(ledgerRef, {
          'uid': profile.uid,
          'type': 'welcome',
          'label': 'Welcome testing coins',
          'amountCoins': EconomyCatalog.welcomeCoins,
          'amountBeans': 0,
          'relatedId': 'welcome',
          'createdAt': FieldValue.serverTimestamp(),
        });
        return;
      }
      final topUp = await transaction.get(topUpRef);
      if (topUp.exists || profile.isAnonymous) return;
      final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      transaction.update(walletRef, {
        'coins': coins + EconomyCatalog.testTopUpCoins,
        'lastTransactionId': topUpId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(topUpRef, {
        'uid': profile.uid,
        'type': 'test_topup',
        'label': 'One-time testing coins top-up',
        'amountCoins': EconomyCatalog.testTopUpCoins,
        'amountBeans': 0,
        'relatedId': 'test_topup_v1',
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Stream<WalletModel?> walletStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(null);
    return _walletRef(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      return data == null ? null : WalletModel.fromMap(uid, data);
    });
  }

  Stream<List<LedgerEntry>> ledgerStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('walletLedger')
        .where('uid', isEqualTo: uid)
        .limit(200)
        .snapshots()
        .map((snapshot) {
          final entries = snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            final created = data['createdAt'];
            if (created is Timestamp) data['createdAt'] = created.toDate();
            return LedgerEntry.fromMap(doc.id, data);
          }).toList();
          entries.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return entries.take(100).toList();
        });
  }

  Stream<List<InventoryItem>> inventoryStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('users')
        .doc(uid)
        .collection('inventory')
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            for (final key in ['expiresAt', 'acquiredAt']) {
              final value = data[key];
              if (value is Timestamp) data[key] = value.toDate();
            }
            return InventoryItem.fromMap(doc.id, data);
          }).toList();
        });
  }

  Stream<List<WalletModel>> rankingStream(String field) {
    if (!isReady) return Stream.value([]);
    return firestore
        .collection('wallets')
        .orderBy(field, descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => WalletModel.fromMap(doc.id, doc.data()))
              .where(
                (wallet) => field == 'totalGiftSent'
                    ? wallet.totalGiftSent > 0
                    : wallet.totalGiftReceived > 0,
              )
              .toList(),
        );
  }

  Stream<List<RoomModel>> roomRankingStream() {
    if (!isReady) return Stream.value([]);
    return firestore
        .collection('rooms')
        .orderBy('giftCoinsTotal', descending: true)
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) {
                final data = Map<String, dynamic>.from(doc.data());
                final created = data['createdAt'];
                if (created is Timestamp) data['createdAt'] = created.toDate();
                return RoomModel.fromMap(doc.id, data);
              })
              .where((room) => room.coins > 0)
              .toList(),
        );
  }

  Future<void> claimDailyReward(UserProfile profile) async {
    if (!isReady) throw const EconomyException('Wallet is not ready yet.');
    await ensureWallet(profile);
    final dateKey = EconomyCatalog.pktDateKey(DateTime.now().toUtc());
    final ledgerId = '${profile.uid}_daily_$dateKey';
    final walletRef = _walletRef(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      final ledger = await transaction.get(ledgerRef);
      if (!wallet.exists) {
        throw const EconomyException('Wallet is not ready yet.');
      }
      if (ledger.exists || wallet.data()?['lastDailyCheckInDate'] == dateKey) {
        throw const EconomyException('Daily reward already claimed today.');
      }
      final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      transaction.update(walletRef, {
        'coins': coins + EconomyCatalog.dailyRewardCoins,
        'lastDailyCheckInDate': dateKey,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'daily',
        'label': 'Daily check-in reward',
        'amountCoins': EconomyCatalog.dailyRewardCoins,
        'amountBeans': 0,
        'relatedId': dateKey,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> sendGift({
    required UserProfile sender,
    required String recipientUid,
    required String recipientName,
    required RoomModel room,
    required GiftModel gift,
    required int quantity,
    required String idempotencyKey,
    int? days,
    String? label,
  }) async {
    if (!isReady) throw const EconomyException('Wallet is not ready yet.');
    if (sender.isAnonymous) {
      throw const EconomyException(
        'Guest mode mein gift nahi bhej sakte. Email se login karo.',
      );
    }
    if (recipientUid.isEmpty || recipientUid == sender.uid) {
      throw const EconomyException('You cannot send a gift to yourself.');
    }
    if (quantity < 1 || quantity > 1314) {
      throw const EconomyException('Choose a valid gift quantity.');
    }
    await ensureWallet(sender);
    final total = gift.price * quantity;
    final beans = EconomyCatalog.beansForGift(total);
    final rebate = EconomyCatalog.rebateForGift(gift, total);
    final giftId = idempotencyKey;
    final giftRef = firestore.collection('giftTransactions').doc(giftId);
    final senderWalletRef = _walletRef(sender.uid);
    final recipientWalletRef = _walletRef(recipientUid);
    final recipientProfileRef = firestore.collection('users').doc(recipientUid);
    final senderProfileRef = firestore.collection('users').doc(sender.uid);
    final roomRef = firestore.collection('rooms').doc(room.id);
    final messageRef = roomRef.collection('messages').doc(giftId);
    final senderLedgerRef = firestore
        .collection('walletLedger')
        .doc('${giftId}_sender');
    final recipientLedgerRef = firestore
        .collection('walletLedger')
        .doc('${giftId}_recipient');
    final notificationRef = firestore
        .collection('notifications')
        .doc(recipientUid)
        .collection('items')
        .doc(giftId);
    await firestore.runTransaction((transaction) async {
      final existingGift = await transaction.get(giftRef);
      if (existingGift.exists) return;
      final senderWallet = await transaction.get(senderWalletRef);
      final recipientWallet = await transaction.get(recipientWalletRef);
      final recipientProfile = await transaction.get(recipientProfileRef);
      final senderProfile = await transaction.get(senderProfileRef);
      final roomSnapshot = await transaction.get(roomRef);
      if (!senderWallet.exists) {
        throw const EconomyException('Your wallet is not ready yet.');
      }
      if (!recipientProfile.exists) {
        throw const EconomyException('Gift recipient was not found.');
      }
      if (!roomSnapshot.exists) {
        throw const EconomyException('This room is no longer available.');
      }
      final senderCoins = (senderWallet.data()?['coins'] as num?)?.toInt() ?? 0;
      if (senderCoins < total) {
        throw EconomyException(
          'Not enough coins. You need ${total - senderCoins} more.',
        );
      }
      final recipientData = recipientProfile.data() ?? {};
      final senderData = senderProfile.data() ?? {};
      // Rules compare names exactly with the stored profile nickname.
      // Never trim or use a stale in-memory nickname here, otherwise
      // the whole gift transaction is permission-denied.
      final safeRecipientName =
          recipientData['nickname'] as String? ?? recipientName;
      final safeSenderName =
          senderData['nickname'] as String? ?? sender.nickname;
      final safeSenderCountry =
          senderData['country'] as String? ?? sender.country;
      final safeSenderLevel =
          (senderData['level'] as num?)?.toInt() ?? sender.level;
      final recipientProfileModel = UserProfile(
        uid: recipientUid,
        email: '',
        nickname: safeRecipientName,
        gender: recipientData['gender'] as String? ?? '',
        country: recipientData['country'] as String? ?? '',
        level: (recipientData['level'] as num?)?.toInt() ?? 1,
        bio: recipientData['bio'] as String? ?? '',
        isAnonymous: recipientData['isAnonymous'] as bool? ?? false,
      );
      transaction.set(giftRef, {
        'senderUid': sender.uid,
        'senderName': safeSenderName,
        'recipientUid': recipientUid,
        'recipientName': safeRecipientName,
        'roomId': room.id,
        'giftId': gift.id,
        'giftName': gift.name,
        'unitPrice': gift.price,
        'quantity': quantity,
        'totalCoins': total,
        'beansEarned': beans,
        'rebateCoins': rebate,
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(senderWalletRef, {
        'coins': senderCoins - total + rebate,
        'totalGiftSent':
            ((senderWallet.data()?['totalGiftSent'] as num?)?.toInt() ?? 0) +
            total,
        'lastTransactionId': giftId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (recipientWallet.exists) {
        transaction.update(recipientWalletRef, {
          'beans':
              ((recipientWallet.data()?['beans'] as num?)?.toInt() ?? 0) +
              beans,
          'totalGiftReceived':
              ((recipientWallet.data()?['totalGiftReceived'] as num?)
                      ?.toInt() ??
                  0) +
              total,
          'lastTransactionId': giftId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(
          recipientWalletRef,
          _walletData(
            recipientProfileModel,
            coins: EconomyCatalog.welcomeCoins,
            beans: beans,
            totalGiftSent: 0,
            totalGiftReceived: total,
            lastTransactionId: giftId,
          ),
        );
      }
      final roomGiftTotal =
          (roomSnapshot.data()?['giftCoinsTotal'] as num?)?.toInt() ?? 0;
      transaction.update(roomRef, {
        'giftCoinsTotal': roomGiftTotal + total,
        'lastGiftTransactionId': giftId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(senderLedgerRef, {
        'uid': sender.uid,
        'type': 'gift_sent',
        'label':
            'Gift: ${gift.name} x$quantity to $safeRecipientName'.length > 140
            ? 'Gift: ${gift.name} x$quantity'
            : 'Gift: ${gift.name} x$quantity to $safeRecipientName',
        'amountCoins': -total + rebate,
        'amountBeans': 0,
        'relatedId': giftId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(recipientLedgerRef, {
        'uid': recipientUid,
        'type': 'gift_received',
        'label':
            'Gift: ${gift.name} x$quantity from $safeSenderName'.length > 140
            ? 'Gift: ${gift.name} x$quantity'
            : 'Gift: ${gift.name} x$quantity from $safeSenderName',
        'amountCoins': 0,
        'amountBeans': beans,
        'relatedId': giftId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(messageRef, {
        'senderUid': sender.uid,
        'senderName': safeSenderName,
        'senderCountry': safeSenderCountry,
        'senderLevel': safeSenderLevel,
        'text': rebate > 0
            ? 'sent ${gift.name} x$quantity to $safeRecipientName (${total} coins) rebate $rebate'
            : 'sent ${gift.name} x$quantity to $safeRecipientName (${total} coins)',
        'type': 'gift',
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(notificationRef, {
        'recipientUid': recipientUid,
        'actorUid': sender.uid,
        'actorName': safeSenderName.length > 40
            ? safeSenderName.substring(0, 40)
            : safeSenderName,
        'type': 'gift_received',
        'title': 'Gift received',
        'body':
            ('$safeSenderName sent you ${gift.name} x$quantity.').length > 180
            ? 'You received ${gift.name} x$quantity.'
            : '$safeSenderName sent you ${gift.name} x$quantity.',
        'relatedId': giftId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> buyStoreItem({
    required UserProfile profile,
    required StoreItem item,
    required String idempotencyKey,
    int? days,
    String? label,
  }) async {
    if (!isReady) throw const EconomyException('Wallet is not ready yet.');
    if (profile.isAnonymous) {
      throw const EconomyException(
        'Guest mode mein frame/item nahi khareed sakte. '
        'Email se login karke try karo.',
      );
    }
    await ensureWallet(profile);
    final ledgerId = idempotencyKey;
    final walletRef = _walletRef(profile.uid);
    final inventoryRef = firestore
        .collection('users')
        .doc(profile.uid)
        .collection('inventory')
        .doc(item.id);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    try {
      await firestore.runTransaction((transaction) async {
        final existingLedger = await transaction.get(ledgerRef);
        if (existingLedger.exists) return;
        final wallet = await transaction.get(walletRef);
        final inventory = await transaction.get(inventoryRef);
        if (!wallet.exists) {
          throw const EconomyException('Your wallet is not ready yet.');
        }
        if (inventory.exists) {
          final expires = inventory.data()?['expiresAt'];
          final active =
              expires == null ||
              (expires is Timestamp &&
                  expires.toDate().isAfter(DateTime.now()));
          if (active) {
            throw const EconomyException('You already own this item.');
          }
        }
        final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
        if (coins < item.price) {
          throw EconomyException(
            'Not enough coins. You need ${item.price - coins} more.',
          );
        }
        transaction.update(walletRef, {
          'coins': coins - item.price,
          'lastTransactionId': ledgerId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        transaction.set(inventoryRef, {
          'itemId': item.id,
          'name': item.name,
          'category': item.category,
          'price': item.price,
          'perDay': item.perDay,
          'lastTransactionId': ledgerId,
          'acquiredAt': FieldValue.serverTimestamp(),
          'expiresAt': item.perDay
              ? Timestamp.fromDate(
                  DateTime.now().add(
                    Duration(days: days ?? EconomyCatalog.rentalDays),
                  ),
                )
              : null,
        });
        transaction.set(ledgerRef, {
          'uid': profile.uid,
          'type': 'store',
          'label':
              label ??
              (item.perDay
                  ? '${item.name} rented for ${days ?? EconomyCatalog.rentalDays} days'
                  : '${item.name} bought'),
          'amountCoins': -item.price,
          'amountBeans': 0,
          'relatedId': item.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw EconomyException(
          'Purchase permission denied (${item.id}, ${item.price} coins). '
          'Login dobara karke try karo; phir bhi aye to ye message '
          'screenshot bhej do.',
        );
      }
      rethrow;
    }
  }

  static const _equippedFields = [
    'equippedFrameId',
    'equippedSeatFrameId',
    'equippedMicWaveId',
    'equippedVehicleId',
    'equippedEntryId',
  ];

  bool _inventoryActive(Map<String, dynamic>? data) {
    if (data == null) return false;
    final expires = data['expiresAt'];
    if (expires == null) return true;
    if (expires is Timestamp) return expires.toDate().isAfter(DateTime.now());
    return false;
  }

  /// Equipped fields (other than [keepField]) whose value is deleted,
  /// expired, not owned, or the wrong type. Clearing them in the same
  /// write stops one stale cosmetic from denying every equip.
  Future<Map<String, dynamic>> _invalidEquippedClears(
    String uid,
    Map<String, dynamic> profileData,
    String keepField,
  ) async {
    final clears = <String, dynamic>{};
    for (final field in _equippedFields) {
      if (field == keepField) continue;
      final value = profileData[field];
      if (value == null || value == '') continue;
      var valid = false;
      if (value is String) {
        final catalogItem = EconomyCatalog.storeItemById(value);
        if (catalogItem != null && catalogItem.equipField == field) {
          final inventory = await firestore
              .collection('users')
              .doc(uid)
              .collection('inventory')
              .doc(value)
              .get();
          valid = inventory.exists && _inventoryActive(inventory.data());
        }
      }
      if (!valid) clears[field] = '';
    }
    return clears;
  }

  Future<void> _writeEquipped(
    UserProfile profile,
    Map<String, dynamic> minimal,
    Map<String, dynamic> profileData,
    String itemLabel,
  ) async {
    final ref = firestore.collection('users').doc(profile.uid);
    try {
      await ref.update(minimal);
      return;
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
    }
    // Published rules may still be the older general profile-update rule,
    // which denies the write when a legacy email field is present or
    // nicknameLower is stale. Retry once with those repairs included.
    final nickname = (profileData['nickname'] as String? ?? profile.nickname)
        .trim();
    try {
      await ref.update({
        ...minimal,
        'email': FieldValue.delete(),
        if (nickname.isNotEmpty) 'nickname': nickname,
        if (nickname.isNotEmpty) 'nicknameLower': nickname.toLowerCase(),
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw EconomyException(
          'Permission denied: $itemLabel lag nahi saka '
          '(${profile.isAnonymous ? 'guest' : 'email'} account). '
          'Ye message screenshot bhej do.',
        );
      }
      rethrow;
    }
  }

  Future<void> equipItem(UserProfile profile, StoreItem item) async {
    if (!isReady || item.equipField.isEmpty) {
      throw const EconomyException('This item cannot be equipped.');
    }
    final userRef = firestore.collection('users').doc(profile.uid);
    final profileSnap = await userRef.get();
    if (!profileSnap.exists) {
      throw const EconomyException(
        'Profile nahi mila. Logout karke dobara login karo.',
      );
    }
    final inventorySnap = await userRef
        .collection('inventory')
        .doc(item.id)
        .get();
    if (!inventorySnap.exists) {
      throw EconomyException(
        '${item.name} owned nahi hai. Pehle Store se purchase karo.',
      );
    }
    if (!_inventoryActive(inventorySnap.data())) {
      throw EconomyException(
        '${item.name} expire ho gaya hai. Dobara purchase karo.',
      );
    }
    final profileData = profileSnap.data() ?? {};
    final clears = await _invalidEquippedClears(
      profile.uid,
      profileData,
      item.equipField,
    );
    await _writeEquipped(
      profile,
      {
        item.equipField: item.id,
        ...clears,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      profileData,
      item.name,
    );
  }

  Future<void> unequipField(UserProfile profile, String field) async {
    if (!isReady) return;
    final userRef = firestore.collection('users').doc(profile.uid);
    final profileSnap = await userRef.get();
    final profileData = profileSnap.data() ?? {};
    final clears = profileSnap.exists
        ? await _invalidEquippedClears(profile.uid, profileData, field)
        : <String, dynamic>{};
    await _writeEquipped(
      profile,
      {field: '', ...clears, 'updatedAt': FieldValue.serverTimestamp()},
      profileData,
      'Frame',
    );
  }
}
