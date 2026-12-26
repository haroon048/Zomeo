import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/agency_data.dart';
import '../models/user_profile.dart';
import 'commission_service.dart';

class AgencyException implements Exception {
  final String message;
  const AgencyException(this.message);

  @override
  String toString() => message;
}

class AgencyService {
  AgencyService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    return data.map((key, value) {
      if (value is Timestamp) return MapEntry(key, value.toDate());
      return MapEntry(key, value);
    });
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}';

  Map<String, dynamic> _eventData({
    required UserProfile actor,
    required String type,
    String targetUid = '',
    String targetName = '',
    int amountBeans = 0,
    int amountCoins = 0,
    String note = '',
  }) {
    return {
      'agencyOwnerUid': actor.uid,
      'actorUid': actor.uid,
      'actorName': actor.nickname,
      'type': type,
      'targetUid': targetUid,
      'targetName': targetName,
      'amountBeans': amountBeans,
      'amountCoins': amountCoins,
      'note': note.length > 240 ? note.substring(0, 240) : note,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  Stream<AgencyRecord?> agencyStream(String ownerUid) {
    if (!isReady || ownerUid.isEmpty) return Stream.value(null);
    return firestore.collection('agencies').doc(ownerUid).snapshots().map((
      snapshot,
    ) {
      if (!snapshot.exists || snapshot.data() == null) return null;
      return AgencyRecord.fromMap(snapshot.id, _withDates(snapshot.data()!));
    });
  }

  Future<void> ensureAgency(UserProfile profile, String name) async {
    if (!isReady) return;
    final ref = firestore.collection('agencies').doc(profile.uid);
    final snap = await ref.get();
    final agencyName = name.trim().isEmpty ? profile.nickname : name.trim();
    if (!snap.exists) {
      await ref.set({
        'ownerUid': profile.uid,
        'code': profile.agencyId.trim(),
        'name': agencyName,
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    final data = snap.data() ?? {};
    final updates = <String, dynamic>{};
    if ((data['code'] as String? ?? '') != profile.agencyId.trim()) {
      updates['code'] = profile.agencyId.trim();
    }
    if ((data['name'] as String? ?? '').isEmpty && agencyName.isNotEmpty) {
      updates['name'] = agencyName;
    }
    if (updates.isNotEmpty) {
      updates['updatedAt'] = FieldValue.serverTimestamp();
      await ref.update(updates);
    }
  }

  Stream<List<AgencyEvent>> eventsStream(String ownerUid) {
    if (!isReady || ownerUid.isEmpty) return Stream.value([]);
    return firestore
        .collection('agencyEvents')
        .where('agencyOwnerUid', isEqualTo: ownerUid)
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final items = snapshot.docs
              .map((doc) => AgencyEvent.fromMap(doc.id, _withDates(doc.data())))
              .toList();
          items.sort((a, b) {
            final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });
          return items;
        });
  }

  Future<Map<String, int>> hostClaimedBeans(String ownerUid) async {
    if (!isReady) return {};
    final snap = await firestore
        .collection('agencies')
        .doc(ownerUid)
        .collection('hostClaims')
        .limit(200)
        .get();
    return {
      for (final doc in snap.docs)
        doc.id: (doc.data()['claimedBeans'] as num?)?.toInt() ?? 0,
    };
  }

  Future<Map<String, AgencyWeeklyClaim>> weeklyClaims(String ownerUid) async {
    if (!isReady) return {};
    final snap = await firestore
        .collection('agencyWeeklyClaims')
        .where('ownerUid', isEqualTo: ownerUid)
        .limit(20)
        .get();
    final result = <String, AgencyWeeklyClaim>{};
    for (final doc in snap.docs) {
      final data = _withDates(doc.data());
      final taskId = data['taskId'] as String? ?? '';
      if (taskId.isEmpty) continue;
      final last = data['lastClaimedAt'];
      result[taskId] = AgencyWeeklyClaim(
        taskId: taskId,
        claimCount: (data['claimCount'] as num?)?.toInt() ?? 0,
        lastClaimedAt: last is DateTime ? last : null,
      );
    }
    return result;
  }

  Future<List<AgencyGiftRecord>> agencyGifts(String ownerUid) async {
    if (!isReady) return [];
    final snap = await firestore
        .collection('giftTransactions')
        .where('agencyOwnerUid', isEqualTo: ownerUid)
        .limit(1000)
        .get();
    return snap.docs.map((doc) {
      final data = _withDates(doc.data());
      final created = data['createdAt'];
      return AgencyGiftRecord(
        recipientUid: data['recipientUid'] as String? ?? '',
        totalCoins: (data['totalCoins'] as num?)?.toInt() ?? 0,
        beansEarned: (data['beansEarned'] as num?)?.toInt() ?? 0,
        createdAt: created is DateTime ? created : null,
      );
    }).toList();
  }

  Future<void> normalizeHosts(
    UserProfile profile,
    List<UserProfile> hosts,
  ) async {
    if (!isReady) return;
    final legacy = hosts
        .where(
          (h) => h.hostAgencyId.isNotEmpty && h.hostAgencyId != profile.uid,
        )
        .toList();
    if (legacy.isEmpty) return;
    final batch = firestore.batch();
    for (final host in legacy) {
      batch.update(firestore.collection('users').doc(host.uid), {
        'hostAgencyId': profile.uid,
        'hierarchyRole': 'host',
        'hierarchyParentUid': profile.uid,
        'hierarchyParentRole': 'agency',
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// New hierarchy commission (12% default) lands in the agency
  /// commission wallet at gift time. This summary also returns
  /// the gift coins already covered by commission entries per
  /// host, so legacy 15% salary is only paid on older gifts and
  /// never double-counted.
  Future<
    ({
      int walletBalance,
      Map<String, int> giftCoinsByHost,
      int monthCommission,
      bool entriesTruncated,
    })
  >
  commissionSummary(String ownerUid) async {
    if (!isReady) {
      return (
        walletBalance: 0,
        giftCoinsByHost: const <String, int>{},
        monthCommission: 0,
        entriesTruncated: false,
      );
    }
    final walletSnap = await firestore
        .collection('commissionWallets')
        .doc(ownerUid)
        .get();
    final entriesSnap = await firestore
        .collection('commissionEntries')
        .where('uid', isEqualTo: ownerUid)
        .limit(1000)
        .get();
    final giftCoinsByHost = <String, int>{};
    var monthCommission = 0;
    final monthStart = AgencyMath.monthStartPkt(DateTime.now().toUtc());
    for (final doc in entriesSnap.docs) {
      final data = doc.data();
      if (data['role'] != 'agency' || data['type'] != 'gift_commission') {
        continue;
      }
      final hostUid = data['hostUid'] is String
          ? data['hostUid'] as String
          : '';
      if (hostUid.isNotEmpty) {
        giftCoinsByHost[hostUid] =
            (giftCoinsByHost[hostUid] ?? 0) +
            ((data['giftCoins'] as num?)?.toInt() ?? 0);
      }
      final created = data['createdAt'];
      if (created is Timestamp && !created.toDate().isBefore(monthStart)) {
        monthCommission += (data['amountCoins'] as num?)?.toInt() ?? 0;
      }
    }
    return (
      walletBalance: (walletSnap.data()?['balanceCoins'] as num?)?.toInt() ?? 0,
      giftCoinsByHost: giftCoinsByHost,
      monthCommission: monthCommission,
      entriesTruncated: entriesSnap.docs.length >= 1000,
    );
  }

  Future<int> claimSalary(UserProfile profile, List<UserProfile> hosts) async {
    if (!isReady) throw const AgencyException('Agency is not ready yet.');
    // Read the commission coverage first and fail closed: if it
    // cannot be checked, legacy salary must not be paid on top
    // of gifts already split into the commission wallet.
    final summary = await commissionSummary(profile.uid).catchError(
      (_) => throw const AgencyException(
        'Salary could not be checked. Please try again in a moment.',
      ),
    );
    var totalClaimed = 0;
    // New 12% hierarchy commission wallet first.
    try {
      totalClaimed += await CommissionService().claim(
        actor: profile,
        walletUid: profile.uid,
        asBeans: true,
        canClaimOwnerPool: false,
      );
    } on CommissionException {
      // No new commission yet; legacy salary below may still exist.
    }
    // With more entries than one page, the legacy exclusion is
    // not provable, so only the commission wallet is claimed.
    final giftCoinsByHost = summary.entriesTruncated
        ? null
        : summary.giftCoinsByHost;
    if (giftCoinsByHost != null) {
      for (final host in hosts) {
        final claimed = await _claimHostSalary(
          profile,
          host,
          commissionGiftCoins: giftCoinsByHost[host.uid] ?? 0,
        );
        totalClaimed += claimed;
      }
    }
    if (totalClaimed <= 0) {
      throw const AgencyException(
        'No salary is available yet. Salary grows when your hosts receive gifts.',
      );
    }
    return totalClaimed;
  }

  Future<int> _claimHostSalary(
    UserProfile profile,
    UserProfile host, {
    int commissionGiftCoins = 0,
  }) async {
    final ledgerId = _newId('agency_salary_${host.uid}');
    final claimRef = firestore
        .collection('agencies')
        .doc(profile.uid)
        .collection('hostClaims')
        .doc(host.uid);
    final hostWalletRef = firestore.collection('wallets').doc(host.uid);
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    final eventRef = firestore.collection('agencyEvents').doc(ledgerId);
    var claimedNow = 0;
    await firestore.runTransaction((transaction) async {
      final reads = await Future.wait([
        transaction.get(hostWalletRef),
        transaction.get(claimRef),
        transaction.get(walletRef),
      ]);
      final hostWallet = reads[0];
      final claim = reads[1];
      final wallet = reads[2];
      if (!wallet.exists) {
        throw const AgencyException(
          'Your wallet is not ready yet. Open Wallet once, then try again.',
        );
      }
      final totalReceived =
          (hostWallet.data()?['totalGiftReceived'] as num?)?.toInt() ?? 0;
      // Legacy salary only: gifts already split into the
      // commission wallet are excluded, so the same gift is
      // never paid at both 12% and the old 15%.
      final legacyTotal = totalReceived > commissionGiftCoins
          ? totalReceived - commissionGiftCoins
          : 0;
      final earned = AgencyMath.legacyCommissionEarnedBeans(legacyTotal);
      final already = (claim.data()?['claimedBeans'] as num?)?.toInt() ?? 0;
      final available = earned - already;
      if (available <= 0) return;
      claimedNow = available;
      final beans = (wallet.data()?['beans'] as num?)?.toInt() ?? 0;
      transaction.set(claimRef, {
        'hostUid': host.uid,
        'claimedBeans': earned,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      transaction.update(walletRef, {
        'beans': beans + available,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'agency_salary',
        'label': 'Agency salary from ${host.nickname}',
        'amountCoins': 0,
        'amountBeans': available,
        'relatedId': host.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(
        eventRef,
        _eventData(
          actor: profile,
          type: 'salary_claim',
          targetUid: host.uid,
          targetName: host.nickname,
          amountBeans: available,
        ),
      );
    });
    return claimedNow;
  }

  Future<void> exchangeBeans(UserProfile profile, int amountBeans) async {
    if (amountBeans <= 0) {
      throw const AgencyException('Enter an amount to exchange.');
    }
    final ledgerId = _newId('agency_exchange');
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final ledgerRef = firestore.collection('walletLedger').doc(ledgerId);
    final eventRef = firestore.collection('agencyEvents').doc(ledgerId);
    await firestore.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      if (!wallet.exists) {
        throw const AgencyException('Your wallet is not ready yet.');
      }
      final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      final beans = (wallet.data()?['beans'] as num?)?.toInt() ?? 0;
      if (amountBeans > beans) {
        throw AgencyException(
          'You have $beans beans. Claim salary first or enter a smaller amount.',
        );
      }
      transaction.update(walletRef, {
        'coins': coins + amountBeans,
        'beans': beans - amountBeans,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': profile.uid,
        'type': 'agency_exchange',
        'label': 'Agency beans exchanged to coins',
        'amountCoins': amountBeans,
        'amountBeans': -amountBeans,
        'relatedId': ledgerId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(
        eventRef,
        _eventData(
          actor: profile,
          type: 'exchange',
          amountBeans: -amountBeans,
          amountCoins: amountBeans,
        ),
      );
    });
  }

  Future<void> sendReward(
    UserProfile profile,
    UserProfile host,
    int amountCoins,
  ) async {
    if (amountCoins <= 0) {
      throw const AgencyException('Enter a reward amount in coins.');
    }
    final eventId = _newId('agency_reward');
    final senderLedgerId = '${eventId}_sender';
    final recipientLedgerId = '${eventId}_recipient';
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    final hostWalletRef = firestore.collection('wallets').doc(host.uid);
    final eventRef = firestore.collection('agencyEvents').doc(eventId);
    final notificationRef = firestore
        .collection('notifications')
        .doc(host.uid)
        .collection('items')
        .doc(eventId);
    await firestore.runTransaction((transaction) async {
      final reads = await Future.wait([
        transaction.get(walletRef),
        transaction.get(hostWalletRef),
      ]);
      final wallet = reads[0];
      final hostWallet = reads[1];
      if (!wallet.exists) {
        throw const AgencyException('Your wallet is not ready yet.');
      }
      if (!hostWallet.exists) {
        throw AgencyException(
          '${host.nickname} has not opened a wallet yet. Ask the host to open Wallet once.',
        );
      }
      final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      if (amountCoins > coins) {
        throw AgencyException(
          'You have $coins coins. Enter a smaller reward amount.',
        );
      }
      final hostCoins = (hostWallet.data()?['coins'] as num?)?.toInt() ?? 0;
      transaction.update(walletRef, {
        'coins': coins - amountCoins,
        'lastTransactionId': senderLedgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(hostWalletRef, {
        'coins': hostCoins + amountCoins,
        'lastTransactionId': recipientLedgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction
          .set(firestore.collection('walletLedger').doc(senderLedgerId), {
            'uid': profile.uid,
            'type': 'agency_reward_sent',
            'label': 'Agency reward to ${host.nickname}',
            'amountCoins': -amountCoins,
            'amountBeans': 0,
            'relatedId': eventId,
            'createdAt': FieldValue.serverTimestamp(),
          });
      transaction
          .set(firestore.collection('walletLedger').doc(recipientLedgerId), {
            'uid': host.uid,
            'type': 'agency_reward_received',
            'label': 'Agency reward from ${profile.nickname}',
            'amountCoins': amountCoins,
            'amountBeans': 0,
            'relatedId': eventId,
            'createdAt': FieldValue.serverTimestamp(),
          });
      transaction.set(
        eventRef,
        _eventData(
          actor: profile,
          type: 'reward',
          targetUid: host.uid,
          targetName: host.nickname,
          amountCoins: amountCoins,
        ),
      );
      transaction.set(notificationRef, {
        'recipientUid': host.uid,
        'actorUid': profile.uid,
        'actorName': profile.nickname,
        'type': 'agency_reward',
        'title': 'Agency reward',
        'body': 'Your agency sent you $amountCoins coins as a reward.',
        'relatedId': eventId,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<UserProfile> addHostById(UserProfile profile, String zomeoId) async {
    final clean = zomeoId.trim();
    if (clean.isEmpty) {
      throw const AgencyException('Enter the host Mini Voice Party ID.');
    }
    final snap = await firestore
        .collection('users')
        .where('zomeoId', isEqualTo: clean)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) {
      throw const AgencyException(
        'No user was found with this ID. Check the ID and try again.',
      );
    }
    final host = UserProfile.fromMap(
      snap.docs.first.id,
      snap.docs.first.data(),
    );
    // The agency owner may also be a host in their own agency,
    // so adding their own Mini Voice Party ID is allowed.
    final ownAgencyCode = profile.agencyId.trim();
    if (host.hostAgencyId.isNotEmpty &&
        host.hostAgencyId != profile.uid &&
        host.hostAgencyId != ownAgencyCode) {
      throw AgencyException(
        '${host.nickname} is already assigned to another agency.',
      );
    }
    if (host.hostAgencyId == profile.uid) {
      throw AgencyException('${host.nickname} is already your host.');
    }
    final tags = host.tags.contains('Host')
        ? host.tags
        : [...host.tags, 'Host'];
    final batch = firestore.batch();
    batch.update(firestore.collection('users').doc(host.uid), {
      'hostAgencyId': profile.uid,
      'hierarchyRole': 'host',
      'hierarchyParentUid': profile.uid,
      'hierarchyParentRole': 'agency',
      'tags': tags,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      firestore.collection('agencyEvents').doc(_newId('agency_host_join')),
      _eventData(
        actor: profile,
        type: 'host_join',
        targetUid: host.uid,
        targetName: host.nickname,
      ),
    );
    await batch.commit();
    return host;
  }

  Future<void> removeHost(
    UserProfile profile,
    UserProfile host, {
    String reason = 'Removed by agency',
  }) async {
    final batch = firestore.batch();
    batch.update(firestore.collection('users').doc(host.uid), {
      'hostAgencyId': '',
      'hierarchyRole': '',
      'hierarchyParentUid': '',
      'hierarchyParentRole': '',
      // The Host tag goes with the assignment; leaving it in the
      // tags list kept it on the removed host's profile.
      'tags': host.tags.where((t) => t.trim().toLowerCase() != 'host').toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      firestore.collection('agencyEvents').doc(_newId('agency_host_exit')),
      _eventData(
        actor: profile,
        type: 'host_exit',
        targetUid: host.uid,
        targetName: host.nickname,
        note: reason,
      ),
    );
    await batch.commit();
  }

  Future<void> disband(UserProfile profile, List<UserProfile> hosts) async {
    final batch = firestore.batch();
    for (final host in hosts) {
      batch.update(firestore.collection('users').doc(host.uid), {
        'hostAgencyId': '',
        'hierarchyRole': '',
        'hierarchyParentUid': '',
        'hierarchyParentRole': '',
        'tags': host.tags
            .where((t) => t.trim().toLowerCase() != 'host')
            .toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        firestore
            .collection('agencyEvents')
            .doc(_newId('agency_host_exit_${host.uid}')),
        _eventData(
          actor: profile,
          type: 'host_exit',
          targetUid: host.uid,
          targetName: host.nickname,
          note: 'Agency disbanded',
        ),
      );
    }
    batch.update(firestore.collection('agencies').doc(profile.uid), {
      'status': 'disbanded',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      firestore.collection('agencyEvents').doc(_newId('agency_disband')),
      _eventData(actor: profile, type: 'disband'),
    );
    await batch.commit();
  }

  Future<void> reactivate(UserProfile profile) async {
    final batch = firestore.batch();
    batch.update(firestore.collection('agencies').doc(profile.uid), {
      'status': 'active',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(
      firestore.collection('agencyEvents').doc(_newId('agency_reactivate')),
      _eventData(actor: profile, type: 'reactivate'),
    );
    await batch.commit();
  }

  Future<void> claimWeeklyTask(
    UserProfile profile,
    AgencyWeeklyTask task,
  ) async {
    final claimId = '${profile.uid}_${task.id}';
    final claimRef = firestore.collection('agencyWeeklyClaims').doc(claimId);
    final walletRef = firestore.collection('wallets').doc(profile.uid);
    await firestore.runTransaction((transaction) async {
      final reads = await Future.wait([
        transaction.get(claimRef),
        transaction.get(walletRef),
      ]);
      final claim = reads[0];
      final wallet = reads[1];
      if (!wallet.exists) {
        throw const AgencyException('Your wallet is not ready yet.');
      }
      final count = (claim.data()?['claimCount'] as num?)?.toInt() ?? 0;
      final last = claim.data()?['lastClaimedAt'];
      if (last is Timestamp &&
          DateTime.now().difference(last.toDate()) < const Duration(days: 7)) {
        throw const AgencyException(
          'This weekly task reward was already claimed this week.',
        );
      }
      final nextCount = count + 1;
      final existingCreatedAt = claim.data()?['createdAt'];
      final ledgerId = '${claimId}_$nextCount';
      final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      transaction.set(claimRef, {
        'ownerUid': profile.uid,
        'taskId': task.id,
        'rewardCoins': task.rewardCoins,
        'claimCount': nextCount,
        'lastTransactionId': ledgerId,
        'lastClaimedAt': FieldValue.serverTimestamp(),
        'createdAt': existingCreatedAt ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.update(walletRef, {
        'coins': coins + task.rewardCoins,
        'lastTransactionId': ledgerId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(firestore.collection('walletLedger').doc(ledgerId), {
        'uid': profile.uid,
        'type': 'agency_weekly_reward',
        'label': 'Agency weekly task: ${task.title}',
        'amountCoins': task.rewardCoins,
        'amountBeans': 0,
        'relatedId': claimId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.set(
        firestore.collection('agencyEvents').doc(ledgerId),
        _eventData(
          actor: profile,
          type: 'weekly_task_claim',
          amountCoins: task.rewardCoins,
          note: task.title,
        ),
      );
    });
  }

  /// Host's real gift beans this month, from gift transactions.
  Future<int> hostMonthGiftBeans(String uid) async {
    if (!isReady || uid.isEmpty) return 0;
    final start = AgencyMath.monthStartPkt(DateTime.now().toUtc());
    final snap = await firestore
        .collection('giftTransactions')
        .where('recipientUid', isEqualTo: uid)
        .limit(1000)
        .get();
    var total = 0;
    for (final doc in snap.docs) {
      final data = _withDates(doc.data());
      final created = data['createdAt'];
      if (created is DateTime && !created.isBefore(start)) {
        total += (data['beansEarned'] as num?)?.toInt() ?? 0;
      }
    }
    return total;
  }
}
