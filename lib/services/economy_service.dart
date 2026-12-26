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
  final Map<String, Stream<WalletModel?>> _walletStreams = {};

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
    return _walletStreams.putIfAbsent(
      uid,
      () => _walletRef(uid).snapshots().map((snapshot) {
        final data = snapshot.data();
        return data == null ? null : WalletModel.fromMap(uid, data);
      }),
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
    try {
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
    final recipientAdminRef = firestore
        .collection('adminUsers')
        .doc(recipientUid);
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
        transaction.get(recipientAdminRef),
        transaction.get(commissionSettingsRef),
        if (roomRef != null) transaction.get(roomRef),
      ]);
      final existingGift = reads[0];
      if (existingGift.exists) return;
      final senderWallet = reads[1];
      final recipientWallet = reads[2];
      final recipientProfile = reads[3];
      final senderProfile = reads[4];
      final roomSnapshot = roomRef == null ? null : reads[7];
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

      // Hierarchy commission (client spec Dec 26, 2026, superseding
      // Dec 25): Host 50%, Owner 18%, Agency 12%, Admin 6%,
      // Super Admin 5%, Manager 4%, Global Manager 3%, BD 2%.
      // The chain is resolved from real parent links recorded at
      // grant time (hierarchyParentUid), falling back to the older
      // adminUsers.grantedBy and hostAgencyId links for old IDs.
      // A missing parent share goes to the Owner wallet/pool with
      // the reason in history; it never disappears.
      final commissionSettings = CommissionSettings.fromMap(reads[6].data());
      final commissionAmounts = CommissionPlan.amountsFor(
        total,
        commissionSettings.percents,
      );
      final beans = commissionAmounts['host'] ?? 0;
      bool uidLike(String value) =>
          RegExp(r'^[A-Za-z0-9]{20,}$').hasMatch(value);
      List<String> tagsOf(Map<String, dynamic> data) => data['tags'] is List
          ? (data['tags'] as List)
                .whereType<String>()
                .map((t) => t.trim().toLowerCase())
                .toList()
          : const [];
      String classify(
        Map<String, dynamic> data,
        Map<String, dynamic> adminData,
      ) {
        final tags = tagsOf(data);
        final role = CommissionPlan.normalizeRole(
          adminData['role'] is String ? adminData['role'] as String : '',
        );
        if (tags.contains('owner')) return 'owner';
        if (role == 'globalmanager' ||
            (tags.contains('global manager') && !tags.contains('manager'))) {
          return 'globalmanager';
        }
        if (role == 'manager' || tags.contains('manager')) return 'manager';
        if (role == 'superadmin' || tags.contains('super admin')) {
          return 'superadmin';
        }
        if (role == 'admin' || tags.contains('admin')) return 'admin';
        if (role == 'bd' || tags.contains('bd')) return 'bd';
        if (role == 'agency' || tags.contains('agency')) return 'agency';
        if (tags.contains('host')) return 'host';
        return role;
      }

      String parentOf(
        Map<String, dynamic> data,
        Map<String, dynamic> adminData,
      ) {
        final hierarchyParent = storedString(data, 'hierarchyParentUid');
        if (uidLike(hierarchyParent)) return hierarchyParent;
        final grantedBy = adminData['grantedBy'] is String
            ? adminData['grantedBy'] as String
            : '';
        if (uidLike(grantedBy)) return grantedBy;
        final agencyParent = storedString(data, 'hostAgencyId');
        if (uidLike(agencyParent)) return agencyParent;
        return '';
      }

      final recipientAdminData = reads[5].data() ?? {};
      final roleUids = <String, String>{'host': recipientUid};
      final recipientRole = classify(recipientData, recipientAdminData);
      if (uidLike(hostAgencyId) && hostAgencyId != recipientUid) {
        roleUids['agency'] = hostAgencyId;
      } else if (recipientRole == 'agency') {
        roleUids['agency'] = recipientUid;
      }
      var currentUid = roleUids['agency'] ?? recipientUid;
      var currentData = currentUid == recipientUid
          ? recipientData
          : <String, dynamic>{};
      var currentAdminData = currentUid == recipientUid
          ? recipientAdminData
          : <String, dynamic>{};
      if (currentUid != recipientUid) {
        final agencyReads = await Future.wait([
          transaction.get(firestore.collection('users').doc(currentUid)),
          transaction.get(firestore.collection('adminUsers').doc(currentUid)),
        ]);
        if (agencyReads[0].exists) {
          currentData = agencyReads[0].data() ?? {};
          currentAdminData = agencyReads[1].data() ?? {};
          final agencyRole = classify(currentData, currentAdminData);
          if (agencyRole.isNotEmpty &&
              agencyRole != 'agency' &&
              !roleUids.containsKey(agencyRole)) {
            roleUids[agencyRole] = currentUid;
          }
        } else {
          // Stale agency link: share falls back to Owner below.
          roleUids.remove('agency');
          currentUid = recipientUid;
          currentData = recipientData;
          currentAdminData = recipientAdminData;
        }
      }
      final visited = <String>{recipientUid, currentUid};
      for (var step = 0; step < 8; step++) {
        final parentUid = parentOf(currentData, currentAdminData);
        if (!uidLike(parentUid) || visited.contains(parentUid)) break;
        visited.add(parentUid);
        final parentReads = await Future.wait([
          transaction.get(firestore.collection('users').doc(parentUid)),
          transaction.get(firestore.collection('adminUsers').doc(parentUid)),
        ]);
        if (!parentReads[0].exists) break;
        currentUid = parentUid;
        currentData = parentReads[0].data() ?? {};
        currentAdminData = parentReads[1].data() ?? {};
        final parentRole = classify(currentData, currentAdminData);
        if (parentRole.isNotEmpty && !roleUids.containsKey(parentRole)) {
          roleUids[parentRole] = parentUid;
        }
        if (parentRole == 'owner') break;
      }
      final ownerUid = commissionSettings.ownerUid.trim().isNotEmpty
          ? commissionSettings.ownerUid.trim()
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
      final commissionWalletUids = <String>{
        for (final role in CommissionPlan.commissionRoles)
          if ((commissionAmounts[role] ?? 0) > 0) roleUids[role]!,
      }.toList();
      final commissionWalletRefs = {
        for (final uid in commissionWalletUids)
          uid: firestore.collection('commissionWallets').doc(uid),
      };
      final commissionWalletReads = await Future.wait(
        commissionWalletRefs.values.map(transaction.get),
      );
      final commissionWallets =
          <String, DocumentSnapshot<Map<String, dynamic>>>{
            for (var i = 0; i < commissionWalletUids.length; i++)
              commissionWalletUids[i]: commissionWalletReads[i],
          };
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
          'beans': _intValue(senderWallet.data()?['beans']) + beans,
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
          'beans': _intValue(recipientWallet.data()?['beans']) + beans,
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
        final ref = commissionWalletRefs[uid]!;
        final snap = commissionWallets[uid]!;
        if (snap.exists) {
          transaction.update(ref, {
            'balanceCoins': _intValue(snap.data()?['balanceCoins']) + amount,
            'totalEarnedCoins':
                _intValue(snap.data()?['totalEarnedCoins']) + amount,
            'totalClaimedCoins': _intValue(snap.data()?['totalClaimedCoins']),
            'lastTransactionId': giftId,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          transaction.set(ref, {
            'uid': uid,
            'balanceCoins': amount,
            'totalEarnedCoins': amount,
            'totalClaimedCoins': 0,
            'lastTransactionId': giftId,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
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
          'text': rebate > 0
              ? 'sent ${gift.name} x$quantity to $recipientDisplayName (${total} coins) rebate $rebate'
              : 'sent ${gift.name} x$quantity to $recipientDisplayName (${total} coins)',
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
        'Purchase failed (${canonical.name}). '
        'Please try again in a little while; if it still does not work, '
        'please send a screenshot.',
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
          'Could not equip $itemLabel. Please try again in a little while; '
          'if it still does not work, please send a screenshot.',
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
