import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/economy_catalog.dart';
import '../models/app_config.dart';
import '../models/commission_plan.dart';
import '../models/salary_plan.dart';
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

  // Wallets already repaired this session. ensureWallet is a full
  // transaction; running it before every gift added a whole round
  // trip to Send. Once it has succeeded for a uid it never needs
  // to run again in this session.
  final Set<String> _walletReadyUids = {};

  // One stable stream object per uid. Screens build their
  // StreamBuilder inside build(), so returning a brand-new stream
  // on every call made the builder unsubscribe/resubscribe on
  // every rebuild (room speaking updates rebuild constantly) and
  // another user's wallet could stay unloaded, hiding their
  // Sending/Receiving level badges. The cached object is the
  // plain snapshots stream, not a broadcast controller: each new
  // listener still gets a fresh Firestore listener and the current
  // document, so an old permission error cannot kill it forever.
  // The shared cached stream below also replays the last wallet
  // to a new listener (seat chip, chat card, popup, Fans row
  // for the same user share one Firestore listener), so levels
  // do not flicker back to a placeholder on every new row.
  final Map<String, Stream<WalletModel?>> _walletStreams = {};
  static final Map<String, _CachedWalletStream> _sharedWalletStreams = {};

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  bool get isReady => Firebase.apps.isNotEmpty;

  static int _intValue(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? 0;
    return 0;
  }

  static String _stringValue(Object? value, String fallback) =>
      value is String ? value : fallback;

  static bool _boolValue(Object? value, bool fallback) =>
      value is bool ? value : fallback;

  void _requirePurchaseSession(UserProfile profile) {
    if (!isReady) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != profile.uid) {
      throw const EconomyException(
        'Your session does not match. Please log in again and try again.',
      );
    }
    if (user.isAnonymous || profile.isAnonymous) {
      throw const EconomyException(
        'You cannot buy frames or items in guest mode. '
        'Please log in with email and try again.',
      );
    }
  }

  static String _safeAvatarUrl(String url) {
    final clean = url.trim();
    final ok =
        clean.startsWith('https://res.cloudinary.com/lvjjcyef/') ||
        clean.startsWith('https://res.cloudinary.com/jevhaphy/');
    return ok && clean.length <= 500 ? clean : '';
  }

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
    // Rules cap a created wallet at nickname 80 / country 40 /
    // level 0-100. A legacy profile outside those caps (long
    // nickname, level 999) made wallet creation - and therefore
    // the gift to a fresh recipient - permission-denied. Clip to
    // the caps; the profile document itself is untouched.
    String clip(String value, int max) =>
        value.length <= max ? value : value.substring(0, max);
    return {
      'uid': profile.uid,
      'nickname': clip(profile.nickname, 80),
      'country': clip(profile.country, 40),
      'level': profile.level.clamp(0, 100),
      'coins': coins,
      // Host gift diamonds start pending; valid beans stay 0
      // on a fresh wallet until monthly settlement. The
      // [beans] argument is that pending amount.
      'beans': 0,
      'pendingBeans': beans,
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
    if (_walletReadyUids.contains(profile.uid)) return;
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null ||
        authUser.uid != profile.uid ||
        authUser.isAnonymous) {
      return;
    }
    final walletRef = _walletRef(profile.uid);
    final ledgerId = '${profile.uid}_welcome';
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    final topUpId = '${profile.uid}_test_topup_v1';
    final topUpRef = firestore.collection('walletLedger').doc(topUpId);
    final profileRef = firestore.collection('users').doc(profile.uid);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      final profileSnap = await transaction.get(profileRef);
      final profileData = profileSnap.data() ?? const <String, dynamic>{};
      // Wallet-create rules compare nickname/country/level exactly with
      // profileData(uid).get(field, default). When the profile doc
      // exists, mirror those defaults ('' / '' / 1) instead of the
      // in-memory profile, and never cast legacy fields blindly: a
      // wrong-typed nickname/level/isAnonymous must not crash the
      // repair step and block every purchase.
      final exactProfile = UserProfile(
        uid: profile.uid,
        email: profile.email,
        nickname: profileSnap.exists
            ? _stringValue(profileData['nickname'], '')
            : profile.nickname,
        gender: _stringValue(profileData['gender'], profile.gender),
        country: profileSnap.exists
            ? _stringValue(profileData['country'], '')
            : profile.country,
        level: profileSnap.exists
            ? (_intValue(profileData['level']) == 0
                  ? 1
                  : _intValue(profileData['level']))
            : profile.level,
        bio: _stringValue(profileData['bio'], profile.bio),
        isAnonymous: _boolValue(
          profileData['isAnonymous'],
          profile.isAnonymous,
        ),
        profileComplete: profile.profileComplete,
      );
      if (!wallet.exists) {
        transaction.set(
          walletRef,
          _walletData(
            exactProfile,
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
      if (topUp.exists || exactProfile.isAnonymous) return;
      final coins = _intValue(wallet.data()?['coins']);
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
    _walletReadyUids.add(profile.uid);
  }

  Stream<WalletModel?> walletStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(null);
    // Stable identity per uid (see _walletStreams): the same
    // stream object on every rebuild, so StreamBuilder keeps its
    // subscription and a gift updates the other user's profile,
    // seat card, chat card and Fans row live. Listening again
    // after an error still opens a fresh Firestore listener.
    Stream<WalletModel?> source() =>
        _walletRef(uid).snapshots().map((snapshot) {
          final data = snapshot.data();
          return data == null ? null : WalletModel.fromMap(uid, data);
        });
    if (_firestore != null) {
      return _walletStreams.putIfAbsent(uid, source);
    }
    return _walletStreams.putIfAbsent(
      uid,
      () => _sharedWalletStreams
          .putIfAbsent(uid, () => _CachedWalletStream(source))
          .stream,
    );
  }

  Stream<List<LedgerEntry>> ledgerStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value([]);
    return firestore
        .collection('walletLedger')
        .where('uid', isEqualTo: uid)
        .limit(50)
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
          return entries.take(50).toList();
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
          (snapshot) => RoomModel.dedupe(
            snapshot.docs
                .map((doc) {
                  final data = Map<String, dynamic>.from(doc.data());
                  final created = data['createdAt'];
                  if (created is Timestamp) {
                    data['createdAt'] = created.toDate();
                  }
                  return RoomModel.fromMap(doc.id, data);
                })
                .where((room) => room.coins > 0)
                .toList(),
          ),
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

  Future<int> sendGift({
    required UserProfile sender,
    required String recipientUid,
    required String recipientName,
    RoomModel? room,
    required GiftModel gift,
    required int quantity,
    required String idempotencyKey,
    int? days,
    String? label,
    AppConfig? knownConfig,
  }) async {
    if (!isReady) throw const EconomyException('Wallet is not ready yet.');
    if (sender.isAnonymous) {
      throw const EconomyException(
        'You cannot send gifts in guest mode. Please log in with email.',
      );
    }
    if (recipientUid.isEmpty) {
      throw const EconomyException('Choose who to send the gift to.');
    }
    if (quantity < 1 || quantity > 1314) {
      throw const EconomyException('Choose a valid gift quantity.');
    }
    // Gift ON/OFF and price are set by the Global Manager Panel in
    // appConfig/global and the rules validate against that same
    // document, so read it fresh instead of trusting the price that
    // happened to be on screen. Canonical catalog name/art stay.
    final catalogGift = EconomyCatalog.giftById(gift.id) ?? gift;
    var effectiveGift = catalogGift;
    var giftConfig = knownConfig ?? const AppConfig();
    if (gift.isCustom) {
      // Custom gift: price/name/media come fresh from its live
      // document, exactly what the rules validate against. A
      // hidden/deleted gift cannot be sent any more.
      final snap = await firestore
          .collection('customGifts')
          .doc(gift.id)
          .get();
      final data = snap.data();
      if (!snap.exists || data == null || data['enabled'] == false) {
        throw const EconomyException(
          'This gift is not available right now. Please choose another gift.',
        );
      }
      effectiveGift = GiftModel(
        id: gift.id,
        name: data['name'] is String ? data['name'] as String : gift.name,
        icon: 'gift',
        price: data['price'] is num
            ? (data['price'] as num).toInt()
            : gift.price,
        category: data['category'] is String
            ? data['category'] as String
            : gift.category,
        badge: 'New',
        mediaUrl: data['mediaUrl'] is String
            ? data['mediaUrl'] as String
            : gift.mediaUrl,
        mediaType: data['mediaType'] is String
            ? data['mediaType'] as String
            : gift.mediaType,
        animation: data['animation'] is String
            ? data['animation'] as String
            : gift.animation,
        isCustom: true,
      );
      if (effectiveGift.price < 10) {
        throw const EconomyException(
          'This gift is not available right now. Please choose another gift.',
        );
      }
    } else try {
      // AppState already streams appConfig/global live, so the
      // caller passes it in and Send pays no extra read for it.
      final config =
          knownConfig ??
          AppConfig.fromMap(
            (await firestore.collection('appConfig').doc('global').get())
                .data(),
          );
      if (!config.giftEnabled(catalogGift.id)) {
        throw const EconomyException(
          'This gift is not available right now. Please choose another gift.',
        );
      }
      giftConfig = config;
      effectiveGift = config.pricedGift(catalogGift);
    } on EconomyException {
      rethrow;
    } catch (_) {
      // Config unreadable: catalog price applies, which is also what
      // the rules use when no override is saved.
    }
    gift = effectiveGift;
    try {
      await ensureWallet(sender);
    } catch (_) {
      // Wallet repair must never block a gift when an existing
      // wallet already has balance; the gift transaction below
      // is the real check (same guard as buyStoreItem).
    }
    final total = gift.price * quantity;
    final rebate = EconomyCatalog.rebateForGift(gift, total);
    final giftId = idempotencyKey;
    final giftRef = firestore.collection('giftTransactions').doc(giftId);
    final senderWalletRef = _walletRef(sender.uid);
    final recipientWalletRef = _walletRef(recipientUid);
    final recipientProfileRef = firestore.collection('users').doc(recipientUid);
    final senderProfileRef = firestore.collection('users').doc(sender.uid);
    final commissionSettingsRef = firestore
        .collection('commissionSettings')
        .doc('global');
    // Personal gift (from a profile): room is null, the recipient
    // does not need to be seated or even in a room. No room message
    // or room total is written; coins/beans/ledger/notification
    // work exactly like a room gift.
    final roomRef = room == null
        ? null
        : firestore.collection('rooms').doc(room.id);
    final messageRef = roomRef?.collection('messages').doc(giftId);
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
      // All reads in parallel: six sequential round trips was most
      // of the Send delay. Still all reads before any write.
      final reads = await Future.wait([
        transaction.get(giftRef),
        transaction.get(senderWalletRef),
        transaction.get(recipientWalletRef),
        transaction.get(recipientProfileRef),
        transaction.get(senderProfileRef),
        transaction.get(commissionSettingsRef),
        if (roomRef != null) transaction.get(roomRef),
      ]);
      final existingGift = reads[0];
      if (existingGift.exists) return;
      final senderWallet = reads[1];
      final recipientWallet = reads[2];
      final recipientProfile = reads[3];
      final senderProfile = reads[4];
      final roomSnapshot = roomRef == null ? null : reads[6];
      if (!senderWallet.exists) {
        throw const EconomyException('Your wallet is not ready yet.');
      }
      if (!recipientProfile.exists) {
        throw const EconomyException('Gift recipient was not found.');
      }
      if (roomSnapshot != null && !roomSnapshot.exists) {
        throw const EconomyException('This room is no longer available.');
      }
      final senderCoins = _intValue(senderWallet.data()?['coins']);
      if (senderCoins < total) {
        throw EconomyException(
          'Not enough coins. You need ${total - senderCoins} more.',
        );
      }
      final recipientData = recipientProfile.data() ?? {};
      final senderData = senderProfile.data() ?? {};
      // Rules compare names exactly with the stored profile doc
      // (profileData(uid).get('nickname', '')). Mirror that stored
      // string, or '' when missing/wrong-typed: never trim, never
      // substitute a stale in-memory nickname, and never blind-cast
      // a legacy field (one wrong-typed nickname/country/tags field
      // crashed the transaction callback and failed every gift).
      String storedString(Map<String, dynamic> data, String key) {
        final value = data[key];
        return value is String ? value : '';
      }

      int storedInt(Map<String, dynamic> data, String key, int fallback) {
        final value = data[key];
        if (value is num) return value.toInt();
        return int.tryParse('$value') ?? fallback;
      }

      final safeRecipientName = storedString(recipientData, 'nickname');
      final safeSenderName = storedString(senderData, 'nickname');
      final recipientDisplayName = safeRecipientName.trim().isEmpty
          ? recipientName
          : safeRecipientName;
      final senderDisplayName = safeSenderName.trim().isEmpty
          ? sender.nickname
          : safeSenderName;
      final safeSenderCountry = storedString(senderData, 'country');
      // Room chat level is the Sending (LV) level after this gift,
      // from the same wallet total + thresholds as the profile
      // badge, not the static profile.level (that mismatch showed
      // Lv.1 in chat/seat while the profile showed the real LV).
      final safeSenderLevel = giftConfig.levelForCoins(
        receiving: false,
        coins: storedInt(senderWallet.data() ?? {}, 'totalGiftSent', 0) + total,
      );
      final recipientProfileModel = UserProfile(
        uid: recipientUid,
        email: '',
        nickname: safeRecipientName,
        gender: storedString(recipientData, 'gender'),
        country: storedString(recipientData, 'country'),
        level: recipientData['level'] is num
            ? (recipientData['level'] as num).toInt()
            : 1,
        bio: storedString(recipientData, 'bio'),
        isAnonymous: recipientData['isAnonymous'] == true,
      );
      final hostAgencyId = storedString(recipientData, 'hostAgencyId');

      // Hierarchy commission: live Owner Commission Settings
      // percentages (defaults Host 35%, Owner 20%, Agency 20%,
      // Admin 6%, Super Admin 5%, Manager 4%, Global 5%, BD 5%).
      // The chain mirrors the Firestore rules exactly, because
      // any difference permission-denies the whole gift: parent
      // links are hierarchyParentUid, then hostAgencyId, read
      // from the recipient upward; a person's role is their
      // exact stored tag. A normal sender cannot read other
      // users' admin role docs or commission wallets, so
      // neither is read here. A missing parent share goes to
      // the Owner wallet/pool with the reason in history; it
      // never disappears and the split totals the gift coins.
      final commissionSettings = CommissionSettings.fromMap(reads[5].data());
      final commissionAmounts = CommissionPlan.amountsForSending(
        total,
        commissionSettings.percents,
        poolPercent: commissionSettings.diamondPoolPercent,
      );
      final beans = commissionAmounts['host'] ?? 0;
      bool uidLike(String value) => value.length >= 20 && value.length <= 128;
      String classify(Map<String, dynamic> data) {
        final tags = data['tags'] is List
            ? (data['tags'] as List).whereType<String>().toList()
            : const <String>[];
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
        return '';
      }

      String parentOf(Map<String, dynamic> data) {
        final hierarchyParent = storedString(data, 'hierarchyParentUid');
        if (uidLike(hierarchyParent)) return hierarchyParent;
        final agencyParent = storedString(data, 'hostAgencyId');
        if (uidLike(agencyParent)) return agencyParent;
        return '';
      }

      final roleUids = <String, String>{'host': recipientUid};
      if (uidLike(hostAgencyId)) {
        // The agency share belongs to the recorded agency even
        // when the host is their own agency. A stale link to a
        // deleted agency falls back to the Owner pool instead.
        if (hostAgencyId == recipientUid) {
          roleUids['agency'] = hostAgencyId;
        } else {
          final agencySnap = await transaction.get(
            firestore.collection('users').doc(hostAgencyId),
          );
          if (agencySnap.exists) roleUids['agency'] = hostAgencyId;
        }
      } else if (classify(recipientData) == 'agency') {
        roleUids['agency'] = recipientUid;
      }
      var currentData = recipientData;
      final visited = <String>{recipientUid};
      for (var step = 0; step < 8; step++) {
        final parentUid = parentOf(currentData);
        if (!uidLike(parentUid) || visited.contains(parentUid)) break;
        visited.add(parentUid);
        final parentSnap = await transaction.get(
          firestore.collection('users').doc(parentUid),
        );
        if (!parentSnap.exists) break;
        currentData = parentSnap.data() ?? {};
        final parentRole = classify(currentData);
        if (parentRole.isNotEmpty && !roleUids.containsKey(parentRole)) {
          roleUids[parentRole] = parentUid;
        }
        if (parentRole == 'owner') break;
      }
      final settingsOwnerUid = commissionSettings.ownerUid;
      final ownerUid =
          settingsOwnerUid.length >= 5 && settingsOwnerUid.length <= 128
          ? settingsOwnerUid
          : (roleUids['owner'] ?? CommissionPlan.ownerPoolUid);
      roleUids['owner'] = ownerUid;
      final fallbackRoles = <String>[];
      for (final role in CommissionPlan.commissionRoles) {
        if ((roleUids[role] ?? '').isEmpty) {
          roleUids[role] = ownerUid;
          fallbackRoles.add(role);
        }
      }
      final commissionMonthKey = DollarMath.monthKeyPkt(DateTime.now().toUtc());
      transaction.set(giftRef, {
        // Only written for an agency host: an empty field would
        // still break gift creation on older published rules that
        // do not know this key yet, rolling the whole gift (and
        // its level Exp) back.
        if (RegExp(r'^[A-Za-z0-9]{20,}$').hasMatch(hostAgencyId))
          'agencyOwnerUid': hostAgencyId,
        'senderUid': sender.uid,
        'senderName': safeSenderName,
        'recipientUid': recipientUid,
        'recipientName': safeRecipientName,
        'roomId': room?.id ?? '',
        'giftId': gift.id,
        'giftName': gift.name,
        'unitPrice': gift.price,
        'quantity': quantity,
        'totalCoins': total,
        'beansEarned': beans,
        'commissionPercents': commissionSettings.percents,
        'commissionAmounts': commissionAmounts,
        'commissionUids': roleUids,
        'commissionFallbackRoles': fallbackRoles,
        'commissionMonthKey': commissionMonthKey,
        'rebateCoins': rebate,
        'status': 'completed',
        'createdAt': FieldValue.serverTimestamp(),
      });
      final isSelfGift = recipientUid == sender.uid;
      if (isSelfGift) {
        // One combined wallet update: two updates to the same doc in a
        // transaction would lose fields, and rules have a self-gift
        // branch for exactly this shape.
        transaction.update(senderWalletRef, {
          'coins': senderCoins - total + rebate,
          'pendingBeans':
              _intValue(senderWallet.data()?['pendingBeans']) + beans,
          'totalGiftSent':
              _intValue(senderWallet.data()?['totalGiftSent']) + total,
          'totalGiftReceived':
              _intValue(senderWallet.data()?['totalGiftReceived']) + total,
          'lastTransactionId': giftId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        transaction.update(senderWalletRef, {
          'coins': senderCoins - total + rebate,
          'totalGiftSent':
              _intValue(senderWallet.data()?['totalGiftSent']) + total,
          'lastTransactionId': giftId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      if (!isSelfGift && recipientWallet.exists) {
        transaction.update(recipientWalletRef, {
          // Pending until monthly settlement; valid beans are
          // untouched so withdraw/exchange only use settled.
          'pendingBeans':
              _intValue(recipientWallet.data()?['pendingBeans']) + beans,
          'totalGiftReceived':
              _intValue(recipientWallet.data()?['totalGiftReceived']) + total,
          'lastTransactionId': giftId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else if (!isSelfGift) {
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

      // Commission wallets + history, same transaction as the
      // gift: a gift can never land without its split, and the
      // idempotency gift doc above prevents a double split.
      final commissionByUid = <String, int>{};
      for (final role in CommissionPlan.commissionRoles) {
        final amount = commissionAmounts[role] ?? 0;
        if (amount <= 0) continue;
        final uid = roleUids[role]!;
        commissionByUid[uid] = (commissionByUid[uid] ?? 0) + amount;
        final fallback = fallbackRoles.contains(role);
        transaction.set(
          firestore.collection('commissionEntries').doc('${giftId}_$role'),
          {
            'uid': uid,
            'role': role,
            'type': 'gift_commission',
            'amountCoins': amount,
            'percent': commissionSettings.percentFor(role),
            'giftCoins': total,
            'giftId': giftId,
            'senderUid': sender.uid,
            'hostUid': recipientUid,
            'sourceRoleUid': recipientUid,
            'fallbackReason': fallback
                ? 'No ${CommissionPlan.labelForRole(role)} parent in '
                      'the hierarchy chain; share kept in Owner wallet.'
                : '',
            'monthKey': commissionMonthKey,
            'label':
                '${CommissionPlan.labelForRole(role)} commission '
                '${commissionSettings.percentFor(role)}% from gift '
                '${gift.name} x$quantity',
            'createdAt': FieldValue.serverTimestamp(),
          },
        );
      }
      commissionByUid.forEach((uid, amount) {
        // Increment, never read: the sender cannot read another
        // role's commission wallet, so reading it here would
        // permission-deny the whole gift for a normal sender.
        transaction.set(firestore.collection('commissionWallets').doc(uid), {
          'uid': uid,
          // Pending until monthly settlement; the valid
          // balanceCoins is not touched by a new gift, so old
          // settled commission stays claimable exactly as before.
          'balanceCoins': FieldValue.increment(0),
          'pendingCoins': FieldValue.increment(amount),
          'totalEarnedCoins': FieldValue.increment(amount),
          'totalClaimedCoins': FieldValue.increment(0),
          'lastTransactionId': giftId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      });
      if (roomRef != null && roomSnapshot != null) {
        final roomGiftTotal = _intValue(roomSnapshot.data()?['giftCoinsTotal']);
        transaction.update(roomRef, {
          'giftCoinsTotal': roomGiftTotal + total,
          'lastGiftTransactionId': giftId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(senderLedgerRef, {
        'uid': sender.uid,
        'type': 'gift_sent',
        'label':
            'Gift: ${gift.name} x$quantity to $recipientDisplayName'.length >
                140
            ? 'Gift: ${gift.name} x$quantity'
            : 'Gift: ${gift.name} x$quantity to $recipientDisplayName',
        'amountCoins': -total + rebate,
        'amountBeans': 0,
        'relatedId': giftId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(recipientLedgerRef, {
        'uid': recipientUid,
        'type': 'gift_received',
        'label':
            'Gift: ${gift.name} x$quantity from $senderDisplayName'.length > 140
            ? 'Gift: ${gift.name} x$quantity'
            : 'Gift: ${gift.name} x$quantity from $senderDisplayName',
        'amountCoins': 0,
        'amountBeans': beans,
        'relatedId': giftId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (messageRef != null)
        transaction.set(messageRef, {
          'senderUid': sender.uid,
          'senderName': senderDisplayName,
          'senderCountry': safeSenderCountry,
          'senderLevel': safeSenderLevel,
          // Rules compare senderTags exactly with the profile doc
          // tags; the in-memory profile can carry auto-added tags
          // (Global Manager etc.) or a different order, which
          // permission-denied the whole gift. Mirror the stored
          // profile doc for every identity field, like the name.
          'vipTier': storedInt(
            senderData,
            'vipTier',
            sender.vipTier,
          ).clamp(0, 8),
          'goldenId': senderData['goldenId'] == true,
          // Exact stored list: filtering non-strings here made the
          // message tags differ from the profile doc and rules
          // denied the whole gift.
          'senderTags': senderData['tags'] is List
              ? List<dynamic>.from(senderData['tags'] as List)
              : List<String>.from(sender.tags),
          'senderZomeoId': storedString(senderData, 'zomeoId'),
          'svipTier': storedInt(
            senderData,
            'svipTier',
            sender.svipTier,
          ).clamp(0, 5),
          'avatarUrl': _safeAvatarUrl(storedString(senderData, 'avatarUrl')),
          'equippedFrameId': storedString(senderData, 'equippedFrameId'),
          'recipientUid': recipientUid,
          'recipientName': recipientDisplayName,
          'giftName': gift.name,
          'giftQuantity': quantity,
          // Custom-gift media snapshot: old history keeps its
          // art even after the gift is hidden or deleted.
          if (gift.isCustom) 'giftId': gift.id,
          if (gift.isCustom) 'giftMediaUrl': gift.mediaUrl,
          if (gift.isCustom) 'giftMediaType': gift.mediaType,
          if (gift.isCustom) 'giftAnimation': gift.animation,
          // Message text is capped at 500 by rules: a very long
          // legacy nickname in the line denied the whole gift.
          // Only the chat line clips the name; recipientUid/name
          // fields and the gift receipt keep the exact identity.
          'text': () {
            final name = recipientDisplayName.length <= 120
                ? recipientDisplayName
                : recipientDisplayName.substring(0, 120);
            return rebate > 0
                ? 'sent ${gift.name} x$quantity to $name (${total} coins) rebate $rebate'
                : 'sent ${gift.name} x$quantity to $name (${total} coins)';
          }(),
          'type': 'gift',
          'createdAt': FieldValue.serverTimestamp(),
        });
      if (!isSelfGift)
        transaction.set(notificationRef, {
          'recipientUid': recipientUid,
          'actorUid': sender.uid,
          'actorName': senderDisplayName.trim().isEmpty
              ? 'Mini Voice Party'
              : senderDisplayName.length > 40
              ? senderDisplayName.substring(0, 40)
              : senderDisplayName,
          'type': 'gift_received',
          'title': 'Gift received',
          'body':
              ('$senderDisplayName sent you ${gift.name} x$quantity.').length >
                  180
              ? 'You received ${gift.name} x$quantity.'
              : '$senderDisplayName sent you ${gift.name} x$quantity.',
          'relatedId': giftId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
    });
    return total;
  }

  Future<void> buyStoreItem({
    required UserProfile profile,
    required StoreItem item,
    required String idempotencyKey,
    int? days,
    String? label,
  }) async {
    if (!isReady) throw const EconomyException('Wallet is not ready yet.');
    _requirePurchaseSession(profile);
    // Canonical catalog values: rules compare inventory name/category/
    // price/perDay and the ledger amount exactly with the store maps,
    // so a stale UI item object must never reach the transaction.
    var canonical = EconomyCatalog.storeItemById(item.id) ?? item;
    // VIP/SVIP prices are set by the Global Manager Panel in
    // appConfig/global and the rules validate the purchase against
    // that same document, so read it fresh here instead of trusting
    // a possibly stale price shown on screen.
    if (canonical.category == 'VIP' || canonical.category == 'SVIP') {
      final tier = int.tryParse(canonical.id.split('-').last) ?? 0;
      if (tier > 0) {
        try {
          final snap = await firestore
              .collection('appConfig')
              .doc('global')
              .get();
          final config = AppConfig.fromMap(snap.data());
          final price = config.priceFor(
            svip: canonical.category == 'SVIP',
            tier: tier,
            fallback: canonical.price,
          );
          if (price != canonical.price) {
            canonical = StoreItem(
              id: canonical.id,
              name: canonical.name,
              price: price,
              category: canonical.category,
              icon: canonical.icon,
              colors: canonical.colors,
              perDay: canonical.perDay,
            );
          }
        } catch (_) {
          // Config unreadable: fall back to the catalog price, which
          // is also what the rules use when no price is saved.
        }
      }
    }
    try {
      await ensureWallet(profile);
    } catch (_) {
      // Wallet create/top-up is only a repair step. A legacy profile or
      // wallet field can make that repair fail even when an existing
      // wallet has enough balance; the purchase transaction below is
      // the real check and must still get its chance.
    }
    final ledgerId = idempotencyKey;
    final walletRef = _walletRef(profile.uid);
    final inventoryRef = firestore
        .collection('users')
        .doc(profile.uid)
        .collection('inventory')
        .doc(canonical.id);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    final rentalDays = days ?? EconomyCatalog.rentalDays;
    final rawLabel =
        label ??
        (canonical.perDay
            ? '${canonical.name} rented for $rentalDays days'
            : '${canonical.name} bought');
    final safeLabel = rawLabel.length > 140
        ? rawLabel.substring(0, 140)
        : rawLabel;

    // One purchase attempt. [expiryDays] shifts the inventory expiry
    // window; [repairWalletUid] adds the legacy wallet uid repair.
    Future<void> attempt({
      required int expiryDays,
      required bool repairWalletUid,
    }) {
      return firestore.runTransaction((transaction) async {
        final existingLedger = await transaction.get(ledgerRef);
        if (existingLedger.exists) return;
        final wallet = await transaction.get(walletRef);
        final inventory = await transaction.get(inventoryRef);
        if (!wallet.exists) {
          throw const EconomyException('Your wallet is not ready yet.');
        }
        if (inventory.exists && _inventoryActive(inventory.data())) {
          throw const EconomyException('You already own this item.');
        }
        final coins = _intValue(wallet.data()?['coins']);
        if (coins < canonical.price) {
          throw EconomyException(
            'Not enough coins. You need ${canonical.price - coins} more.',
          );
        }
        transaction.update(walletRef, {
          'coins': coins - canonical.price,
          'lastTransactionId': ledgerId,
          'updatedAt': FieldValue.serverTimestamp(),
          if (repairWalletUid &&
              wallet.data()?['uid'] != null &&
              wallet.data()?['uid'] != profile.uid)
            'uid': profile.uid,
        });
        transaction.set(inventoryRef, {
          'itemId': canonical.id,
          'name': canonical.name,
          'category': canonical.category,
          'price': canonical.price,
          'perDay': canonical.perDay,
          'lastTransactionId': ledgerId,
          'acquiredAt': FieldValue.serverTimestamp(),
          'expiresAt': canonical.perDay
              ? Timestamp.fromDate(
                  DateTime.now().add(Duration(days: expiryDays)),
                )
              : null,
        });
        transaction.set(ledgerRef, {
          'uid': profile.uid,
          'type': 'store',
          'label': safeLabel,
          'amountCoins': -canonical.price,
          'amountBeans': 0,
          'relatedId': canonical.id,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
    }

    // Published rules have drifted from the local file before, and a
    // skewed phone clock can push expiresAt outside the rules window
    // (1-30 days, VIP/SVIP 20-40). A permission-denied transaction
    // writes nothing, so retry the same idempotency key with the
    // shapes most likely to be accepted: minimal wallet update first
    // (coins/lastTransactionId/updatedAt only), then shifted expiry
    // windows, then the legacy wallet-uid repair shape.
    final isVipCategory =
        canonical.category == 'VIP' || canonical.category == 'SVIP';
    final expiryOffsets = !canonical.perDay
        ? const [0]
        : isVipCategory
        ? [rentalDays, 25, 35, 22, 38]
        : [rentalDays, 3, 14, 2, 21, 28];
    FirebaseException? lastDenied;
    for (final repairWalletUid in const [false, true]) {
      for (final expiryDays in expiryOffsets) {
        try {
          await attempt(
            expiryDays: expiryDays,
            repairWalletUid: repairWalletUid,
          );
          return;
        } on FirebaseException catch (error) {
          if (error.code != 'permission-denied') rethrow;
          lastDenied = error;
        }
      }
    }
    if (lastDenied != null) {
      throw EconomyException(
        'This purchase could not be completed. Please try again in a moment.',
      );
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
    if (expires is String) {
      final parsed = DateTime.tryParse(expires);
      return parsed != null && parsed.isAfter(DateTime.now());
    }
    if (expires is num) {
      return DateTime.fromMillisecondsSinceEpoch(
        expires.toInt(),
      ).isAfter(DateTime.now());
    }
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
    final nickname = _stringValue(
      profileData['nickname'],
      profile.nickname,
    ).trim();
    try {
      final avatar = profileData['avatarUrl'];
      final avatarValid =
          avatar == null ||
          avatar == '' ||
          (avatar is String &&
              (avatar.startsWith('https://res.cloudinary.com/lvjjcyef/') ||
                  avatar.startsWith('https://res.cloudinary.com/jevhaphy/')));
      await ref.update({
        ...minimal,
        'email': FieldValue.delete(),
        if (!avatarValid) 'avatarUrl': '',
        if (profileData['settings'] != null && profileData['settings'] is! Map)
          'settings': FieldValue.delete(),
        if (nickname.isNotEmpty) 'nickname': nickname,
        if (nickname.isNotEmpty) 'nicknameLower': nickname.toLowerCase(),
      });
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        throw EconomyException(
          '$itemLabel could not be equipped. Please try again in a moment.',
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
        'Could not load your profile. Please try again in a little while.',
      );
    }
    final inventorySnap = await userRef
        .collection('inventory')
        .doc(item.id)
        .get();
    if (!inventorySnap.exists) {
      throw EconomyException(
        'You do not own ${item.name}. Please purchase it from the Store first.',
      );
    }
    if (!_inventoryActive(inventorySnap.data())) {
      throw EconomyException(
        '${item.name} has expired. Please purchase it again.',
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

/// Shared replaying wallet stream: one Firestore listener per
/// uid while anyone is listening, last wallet replayed to new
/// listeners, source released when the last listener leaves
/// (so a reopened screen never shows a stale level), and a
/// fresh source after an error.
class _CachedWalletStream {
  _CachedWalletStream(this._sourceFactory) {
    _controller = StreamController<WalletModel?>.broadcast(
      onListen: _start,
      onCancel: _stopIfIdle,
    );
  }

  final Stream<WalletModel?> Function() _sourceFactory;
  late final StreamController<WalletModel?> _controller;
  StreamSubscription<WalletModel?>? _sourceSub;
  WalletModel? _last;
  bool _hasValue = false;

  Stream<WalletModel?> get stream => _controller.stream;

  void _start() {
    if (_hasValue) {
      final value = _last;
      scheduleMicrotask(() {
        if (!_controller.isClosed && _controller.hasListener) {
          _controller.add(value);
        }
      });
    }
    if (_sourceSub != null) return;
    _sourceSub = _sourceFactory().listen(
      (value) {
        _last = value;
        _hasValue = true;
        if (!_controller.isClosed) _controller.add(value);
      },
      onError: (Object error, StackTrace stack) {
        _sourceSub?.cancel();
        _sourceSub = null;
        _last = null;
        _hasValue = false;
        if (!_controller.isClosed) _controller.addError(error, stack);
      },
    );
  }

  void _stopIfIdle() {
    if (_controller.hasListener) return;
    _sourceSub?.cancel();
    _sourceSub = null;
    _last = null;
    _hasValue = false;
  }
}
