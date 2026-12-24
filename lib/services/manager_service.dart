import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../data/economy_catalog.dart';
import '../models/admin_user.dart';
import '../models/report_item.dart';
import '../models/room_member.dart';
import '../models/room_model.dart';
import '../models/store_item.dart';
import '../models/user_profile.dart';
import 'email_index.dart';

class ManagerDashboard {
  final int totalUsers;
  final int vipUsers;
  final int svipUsers;
  final int liveRooms;
  final int totalRooms;
  final int onlineInRooms;
  final int? todayGiftCoins;
  final int? todayGiftCount;
  final bool todayBlocked;
  const ManagerDashboard({
    this.totalUsers = 0,
    this.vipUsers = 0,
    this.svipUsers = 0,
    this.liveRooms = 0,
    this.totalRooms = 0,
    this.onlineInRooms = 0,
    this.todayGiftCoins,
    this.todayGiftCount,
    this.todayBlocked = false,
  });
}

class EarningReport {
  final int totalCoins;
  final int totalBeans;
  final int giftCount;
  final List<MapEntry<String, int>> byHost;
  final List<MapEntry<String, int>> byRoom;
  const EarningReport({
    this.totalCoins = 0,
    this.totalBeans = 0,
    this.giftCount = 0,
    this.byHost = const [],
    this.byRoom = const [],
  });
}

class ManagerService {
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  Future<UserProfile?> findUser(String query) async {
    final q = query.trim();
    if (q.isEmpty) return null;
    if (q.contains('@')) {
      final index = await _db
          .collection('emailIndex')
          .doc(emailIndexId(q))
          .get();
      final uid = index.data()?['uid'] as String? ?? '';
      if (uid.isEmpty) return null;
      final snap = await _db.collection('users').doc(uid).get();
      if (!snap.exists) return null;
      final data = Map<String, dynamic>.from(snap.data()!);
      data['email'] = q.toLowerCase();
      return UserProfile.fromMap(snap.id, data);
    }
    var snap = await _db.collection('users').doc(q).get();
    if (snap.exists) return UserProfile.fromMap(snap.id, snap.data()!);
    var qs = await _db
        .collection('users')
        .where('zomeoId', isEqualTo: q)
        .limit(1)
        .get();
    if (qs.docs.isNotEmpty)
      return UserProfile.fromMap(qs.docs.first.id, qs.docs.first.data());
    qs = await _db
        .collection('users')
        .where('nicknameLower', isEqualTo: q.toLowerCase())
        .limit(1)
        .get();
    if (qs.docs.isNotEmpty)
      return UserProfile.fromMap(qs.docs.first.id, qs.docs.first.data());
    return null;
  }

  bool isOwner(AdminUser manager) => manager.role == 'superadmin';

  void _requireGlobal(AdminUser manager, String what) {
    if (!manager.isGlobalManager) {
      throw Exception('Only global manager can $what.');
    }
  }

  void _roomScope(AdminUser manager, RoomModel room) {
    if (!manager.canManageCountry(room.country)) {
      throw Exception(
        'This room is outside your country scope (${manager.country}).',
      );
    }
  }

  void _scope(AdminUser manager, UserProfile target) {
    if (!manager.canManageCountry(target.country)) {
      throw Exception(
        'This ID is outside your country scope (${manager.country}).',
      );
    }
  }

  Future<String> grantItem({
    required AdminUser manager,
    required UserProfile target,
    required StoreItem item,
    int days = 30,
    bool equip = false,
  }) async {
    _scope(manager, target);
    if (item.id == 'global-manager-frame' && !manager.isGlobalManager) {
      throw Exception(
        'Only global manager can grant the Global Manager frame.',
      );
    }
    if (item.id == 'owner-frame' && !manager.isGlobalManager) {
      throw Exception('Only global manager can grant the Owner frame.');
    }
    if ((item.category == 'VIP' || item.category == 'SVIP') &&
        !manager.isGlobalManager) {
      throw Exception('Only global manager can grant VIP/SVIP.');
    }
    final effectiveDays = item.perDay ? days : 0;
    final ref = _db
        .collection('users')
        .doc(target.uid)
        .collection('inventory')
        .doc(item.id);
    await ref.set({
      'itemId': item.id,
      'name': item.name,
      'category': item.category,
      'price': item.price,
      'perDay': item.perDay,
      'lastTransactionId':
          'manager_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}',
      'acquiredAt': FieldValue.serverTimestamp(),
      'expiresAt': effectiveDays <= 0
          ? null
          : Timestamp.fromDate(
              DateTime.now().add(Duration(days: effectiveDays)),
            ),
      'grantedBy': manager.uid,
      'grantSource': 'manager_panel',
    }, SetOptions(merge: true));
    if (equip && item.equipField.isNotEmpty) {
      try {
        await _db.collection('users').doc(target.uid).update({
          item.equipField: item.id,
          'updatedAt': FieldValue.serverTimestamp(),
        });
        return '${item.name} sent and equipped on ${target.nickname}.';
      } catch (_) {
        return '${item.name} sent to ${target.nickname} inventory. '
            'Auto-equip is blocked by the rules; the user will equip it from My Dress.';
      }
    }
    return '${item.name} sent to ${target.nickname} inventory.';
  }

  Future<String> revokeItem({
    required AdminUser manager,
    required UserProfile target,
    required StoreItem item,
  }) async {
    _scope(manager, target);
    if (item.id == 'global-manager-frame' && !manager.isGlobalManager) {
      throw Exception(
        'Only global manager can remove the Global Manager frame.',
      );
    }
    if (item.id == 'owner-frame' && !manager.isGlobalManager) {
      throw Exception('Only global manager can remove the Owner frame.');
    }
    if ((item.category == 'VIP' || item.category == 'SVIP') &&
        !manager.isGlobalManager) {
      throw Exception('Only global manager can remove VIP/SVIP.');
    }
    await _db
        .collection('users')
        .doc(target.uid)
        .collection('inventory')
        .doc(item.id)
        .set({
          'itemId': item.id,
          'name': item.name,
          'category': item.category,
          'price': item.price,
          'perDay': item.perDay,
          'lastTransactionId':
              'manager_revoke_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}',
          'acquiredAt': FieldValue.serverTimestamp(),
          'expiresAt': Timestamp.fromDate(
            DateTime.now().subtract(const Duration(minutes: 1)),
          ),
          'grantedBy': manager.uid,
          'grantSource': 'manager_panel_revoke',
        }, SetOptions(merge: true));
    if (item.equipField.isNotEmpty &&
        target.equippedIdFor(item.equipField) == item.id) {
      try {
        await _db.collection('users').doc(target.uid).update({
          item.equipField: '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        return '${item.name} removed from inventory. The equipped field could not '
            'be cleared because of the rules; it will sync as soon as the user opens the app.';
      }
    }
    return '${item.name} removed from ${target.nickname}.';
  }

  Future<String> grantTier({
    required AdminUser manager,
    required UserProfile target,
    required bool svip,
    required int tier,
    int days = 30,
    StoreItem? frameItem,
    StoreItem? entryItem,
  }) async {
    _requireGlobal(manager, 'grant VIP/SVIP');
    final label = svip ? 'SVIP $tier' : 'VIP $tier';
    await grantItem(
      manager: manager,
      target: target,
      item: svip ? EconomyCatalog.svipItem(tier) : EconomyCatalog.vipItem(tier),
      days: days,
    );
    final notes = <String>['$label added to inventory'];
    try {
      await _db.collection('users').doc(target.uid).update({
        svip ? 'svipTier' : 'vipTier': tier,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notes.add('frame+tag applied to the profile');
    } catch (_) {
      notes.add(
        'the users document tier field is blocked by the rules; '
        'the frame+tag will sync as soon as the user opens the app',
      );
    }
    if (frameItem != null) {
      notes.add(
        await grantItem(
          manager: manager,
          target: target,
          item: frameItem,
          days: days,
          equip: true,
        ),
      );
    }
    if (entryItem != null) {
      notes.add(
        await grantItem(
          manager: manager,
          target: target,
          item: entryItem,
          days: days,
          equip: true,
        ),
      );
    }
    return notes.join('. ');
  }

  Future<String> removeTier({
    required AdminUser manager,
    required UserProfile target,
    required bool svip,
    required int tier,
  }) async {
    _requireGlobal(manager, 'remove VIP/SVIP');
    final label = svip ? 'SVIP $tier' : 'VIP $tier';
    await revokeItem(
      manager: manager,
      target: target,
      item: svip ? EconomyCatalog.svipItem(tier) : EconomyCatalog.vipItem(tier),
    );
    try {
      await _db.collection('users').doc(target.uid).update({
        svip ? 'svipTier' : 'vipTier': 0,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return '$label removed; the profile frame+tag has been removed.';
    } catch (_) {
      return '$label removed from inventory. The profile tier field is '
          'blocked by the rules; the frame+tag will be removed when the user opens the app.';
    }
  }

  /// No tag limit: every panel tag can be ticked together
  /// (Global Manager, Admin, Super Admin, Host, Agency, BD, CS...).
  /// Only blanks and case-insensitive duplicates are dropped.
  static List<String> cleanTags(List<String> tags) {
    final seen = <String>{};
    final clean = <String>[];
    for (final tag in tags) {
      final value = tag.trim();
      if (value.isEmpty || !seen.add(value.toLowerCase())) continue;
      clean.add(value);
    }
    return clean;
  }

  Future<void> setTags({
    required AdminUser manager,
    required UserProfile target,
    required List<String> tags,
    String agencyId = '',
    String bdId = '',
  }) async {
    _scope(manager, target);
    final hasGm = tags.any((t) => t.trim().toLowerCase() == 'global manager');
    final hadGm = target.tags.any(
      (t) => t.trim().toLowerCase() == 'global manager',
    );
    if ((hasGm || hadGm) && !manager.isGlobalManager) {
      throw Exception(
        'Only global manager can grant or remove the Global Manager tag.',
      );
    }
    final hasOwner = tags.any((t) => t.trim().toLowerCase() == 'owner');
    final hadOwner = target.tags.any((t) => t.trim().toLowerCase() == 'owner');
    if ((hasOwner || hadOwner) && !manager.isGlobalManager) {
      throw Exception('Only global manager can grant or remove the Owner tag.');
    }
    await _db.collection('users').doc(target.uid).update({
      'tags': cleanTags(tags),
      'agencyId': agencyId.trim(),
      'bdId': bdId.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> ban({
    required AdminUser manager,
    required UserProfile target,
    required int days,
    required String reason,
  }) async {
    _scope(manager, target);
    if (days != 0 && days != 3 && days != 7) {
      throw Exception('Ban must be 3 days, 7 days or permanent.');
    }
    await _db.collection('moderation').doc(target.uid).set({
      'uid': target.uid,
      'status': 'suspended',
      'reason': reason.trim().isEmpty ? 'Manager panel ban' : reason.trim(),
      'suspendedBy': manager.uid,
      'suspendedAt': FieldValue.serverTimestamp(),
      'suspendedUntil': days == 0
          ? null
          : Timestamp.fromDate(DateTime.now().add(Duration(days: days))),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> setMuted({
    required AdminUser manager,
    required UserProfile target,
    required bool muted,
    int days = 1,
  }) async {
    _scope(manager, target);
    final ref = _db.collection('moderation').doc(target.uid);
    final snap = await ref.get();
    final data = snap.data() ?? const <String, dynamic>{};
    await ref.set({
      'uid': target.uid,
      'status': data['status'] as String? ?? 'active',
      'reason': data['reason'] as String? ?? '',
      'suspendedBy': data['suspendedBy'] as String? ?? manager.uid,
      'suspendedAt': data['suspendedAt'] ?? FieldValue.serverTimestamp(),
      'suspendedUntil': data['suspendedUntil'],
      'mutedUntil': muted
          ? Timestamp.fromDate(DateTime.now().add(Duration(days: days)))
          : null,
      'mutedBy': muted ? manager.uid : '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> grantFreeCoins({
    required AdminUser manager,
    required UserProfile target,
    required int amount,
  }) async {
    _requireGlobal(manager, 'send free coins');
    _scope(manager, target);
    if (amount < 1 || amount > 10000000) {
      throw Exception('Coins must be between 1 and 10,000,000.');
    }
    final txId =
        'manager_coins_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}';
    final walletRef = _db.collection('wallets').doc(target.uid);
    final ledgerRef = _db.collection('walletLedger').doc(txId);
    await _db.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      if (!wallet.exists) {
        throw Exception(
          'The user wallet is not ready yet. Please ask the user to open the app first.',
        );
      }
      final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
      transaction.update(walletRef, {
        'coins': coins + amount,
        'lastTransactionId': txId,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      transaction.set(ledgerRef, {
        'uid': target.uid,
        'type': 'manager_grant',
        'label': 'Free coins from manager panel',
        'amountCoins': amount,
        'amountBeans': 0,
        'relatedId': txId,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<String> setUserRole({
    required AdminUser manager,
    required UserProfile target,
    required String role,
  }) async {
    _scope(manager, target);
    switch (role) {
      case 'owner':
        await grantRole(
          manager: manager,
          target: target,
          role: 'superadmin',
          country: '',
        );
        return '${target.nickname} is now Owner (Super Admin).';
      case 'manager':
        await grantRole(
          manager: manager,
          target: target,
          role: 'globalmanager',
          country: '',
        );
        return '${target.nickname} is now Global Manager.';
      case 'admin':
        await grantRole(
          manager: manager,
          target: target,
          role: 'admin',
          country: target.country,
        );
        return '${target.nickname} is now Admin (${target.country}).';
      case 'host':
      case 'cohost':
        final tag = role == 'host' ? 'Host' : 'Co-Host';
        final tags = target.tags
            .where((t) => t != 'Host' && t != 'Co-Host')
            .toList();
        tags.add(tag);
        await setTags(
          manager: manager,
          target: target,
          tags: tags,
          agencyId: target.agencyId,
          bdId: target.bdId,
        );
        return 'The $tag tag has been applied to ${target.nickname}.';
      case 'none':
        final tags = target.tags
            .where((t) => t != 'Host' && t != 'Co-Host')
            .toList();
        await setTags(
          manager: manager,
          target: target,
          tags: tags,
          agencyId: target.agencyId,
          bdId: target.bdId,
        );
        if (manager.isGlobalManager && target.uid != manager.uid) {
          await revokeRole(
            manager: manager,
            targetUid: target.uid,
            targetNickname: target.nickname,
          );
        }
        return 'The role/tag has been removed from ${target.nickname}.';
      default:
        throw Exception('Select a valid role.');
    }
  }

  Future<void> unban({
    required AdminUser manager,
    required UserProfile target,
  }) async {
    _scope(manager, target);
    await _db.collection('moderation').doc(target.uid).set({
      'uid': target.uid,
      'status': 'active',
      'reason': '',
      'suspendedBy': manager.uid,
      'suspendedAt': FieldValue.serverTimestamp(),
      'suspendedUntil': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setGoldenId({
    required AdminUser manager,
    required UserProfile target,
    required bool golden,
  }) async {
    _requireGlobal(manager, 'change Golden ID');
    await _db.collection('users').doc(target.uid).update({
      'goldenId': golden,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> changeZomeoId({
    required AdminUser manager,
    required UserProfile target,
    required String newId,
  }) async {
    if (!manager.isGlobalManager)
      throw Exception('Only global manager can change ID number.');
    final id = newId.trim();
    if (!RegExp(r'^[1-9]\d{3,11}$').hasMatch(id))
      throw Exception('ID must be 4-12 digits and not start with 0.');
    if (id == target.zomeoId) return;
    await _db.runTransaction((transaction) async {
      final userRef = _db.collection('users').doc(target.uid);
      final current = await transaction.get(userRef);
      final oldId = current.data()?['zomeoId']?.toString() ?? '';
      final reservation = _db.collection('zomeoIds').doc(id);
      final reserved = await transaction.get(reservation);
      if (reserved.exists && reserved.data()?['uid'] != target.uid) {
        throw Exception('This ID is already taken.');
      }
      if (!reserved.exists) {
        transaction.set(reservation, {
          'uid': target.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      if (oldId.isNotEmpty && oldId != id) {
        transaction.delete(_db.collection('zomeoIds').doc(oldId));
      }
      transaction.update(userRef, {
        'zomeoId': id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> transfer({
    required AdminUser manager,
    required UserProfile target,
    required String field,
    required String value,
  }) async {
    if (!manager.isGlobalManager)
      throw Exception(
        'Only global manager can remove/transfer host, agency or BD.',
      );
    if (!['hostAgencyId', 'agencyId', 'bdId'].contains(field))
      throw Exception('Invalid transfer field.');
    await _db.collection('users').doc(target.uid).update({
      field: value.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AdminUser>> panelUsersStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db.collection('adminUsers').limit(100).snapshots().map((snap) {
      final users = snap.docs
          .map((d) => AdminUser.fromMap(d.id, d.data()))
          .where((u) => u.isManager)
          .toList();
      users.sort((a, b) => a.roleLabel.compareTo(b.roleLabel));
      return users;
    });
  }

  Stream<List<Map<String, dynamic>>> auditStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db
        .collection('adminAuditLog')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.data()).toList());
  }

  Future<void> grantRole({
    required AdminUser manager,
    required UserProfile target,
    required String role,
    required String country,
  }) async {
    if (!manager.isGlobalManager) {
      throw Exception(
        'Only Super Admin / Global Manager can give panel access.',
      );
    }
    if (target.uid == manager.uid) {
      throw Exception('You cannot change your own panel access.');
    }
    final cleanRole = AdminUser.normalizeRole(role);
    if (!isOwner(manager)) {
      if (AdminUser.isGlobalRole(cleanRole)) {
        throw Exception(
          'A Manager cannot give Owner/Global Manager access; only the Owner can.',
        );
      }
      final existing = await _db.collection('adminUsers').doc(target.uid).get();
      final existingRole = AdminUser.normalizeRole(
        existing.data()?['role'] as String?,
      );
      if (AdminUser.isGlobalRole(existingRole)) {
        throw Exception(
          'A Manager cannot change the Owner or another Manager.',
        );
      }
    }
    if (!AdminUser.managerRoles.contains(cleanRole)) {
      throw Exception('Select a valid role.');
    }
    final isGlobal = AdminUser.isGlobalRole(cleanRole);
    final cleanCountry = isGlobal
        ? ''
        : (country.trim().isEmpty ? target.country : country.trim());
    if (!isGlobal && cleanCountry.isEmpty) {
      throw Exception('Select a country for this role.');
    }
    final batch = _db.batch();
    batch.set(_db.collection('adminUsers').doc(target.uid), {
      'role': cleanRole,
      'country': cleanCountry,
      'global': isGlobal,
      'email': target.email.trim().toLowerCase(),
      'nickname': target.nickname,
      'grantedBy': manager.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (cleanRole == 'globalmanager' &&
        !target.tags.any((t) => t.toLowerCase() == 'global manager')) {
      final tags = cleanTags([...target.tags, 'Global Manager']);
      batch.update(_db.collection('users').doc(target.uid), {
        'tags': tags,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.set(_db.collection('adminAuditLog').doc(), {
      'action': 'grant_role',
      'actorUid': manager.uid,
      'targetUid': target.uid,
      'targetNickname': target.nickname,
      'role': cleanRole,
      'country': cleanCountry,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> revokeRole({
    required AdminUser manager,
    required String targetUid,
    String targetNickname = '',
  }) async {
    if (!manager.isGlobalManager) {
      throw Exception(
        'Only Super Admin / Global Manager can remove panel access.',
      );
    }
    if (targetUid == manager.uid) {
      throw Exception('You cannot remove your own panel access.');
    }
    if (!isOwner(manager)) {
      final existing = await _db.collection('adminUsers').doc(targetUid).get();
      final existingRole = AdminUser.normalizeRole(
        existing.data()?['role'] as String?,
      );
      if (AdminUser.isGlobalRole(existingRole)) {
        throw Exception(
          'A Manager cannot remove access from the Owner or another Manager.',
        );
      }
    }
    final batch = _db.batch();
    batch.delete(_db.collection('adminUsers').doc(targetUid));
    batch.set(_db.collection('adminAuditLog').doc(), {
      'action': 'revoke_role',
      'actorUid': manager.uid,
      'targetUid': targetUid,
      'targetNickname': targetNickname,
      'role': '',
      'country': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<ManagerDashboard> dashboard() async {
    if (Firebase.apps.isEmpty) return const ManagerDashboard();
    final users = _db.collection('users');
    final counts = await Future.wait([
      users.count().get(),
      users.where('vipTier', isGreaterThan: 0).count().get(),
      users.where('svipTier', isGreaterThan: 0).count().get(),
    ]);
    final roomsSnap = await _db.collection('rooms').limit(200).get();
    var live = 0;
    var online = 0;
    for (final doc in roomsSnap.docs) {
      final count = (doc.data()['onlineCount'] as num?)?.toInt() ?? 0;
      online += count;
      if (count > 0) live++;
    }
    int? todayCoins;
    int? todayCount;
    var todayBlocked = false;
    try {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final gifts = await _db
          .collection('giftTransactions')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .limit(500)
          .get();
      todayCount = gifts.docs.length;
      todayCoins = gifts.docs.fold<int>(
        0,
        (sum, doc) => sum + ((doc.data()['totalCoins'] as num?)?.toInt() ?? 0),
      );
    } catch (_) {
      todayBlocked = true;
    }
    return ManagerDashboard(
      totalUsers: counts[0].count ?? 0,
      vipUsers: counts[1].count ?? 0,
      svipUsers: counts[2].count ?? 0,
      liveRooms: live,
      totalRooms: roomsSnap.docs.length,
      onlineInRooms: online,
      todayGiftCoins: todayCoins,
      todayGiftCount: todayCount,
      todayBlocked: todayBlocked,
    );
  }

  Future<Map<String, dynamic>> userExtras(String uid) async {
    if (Firebase.apps.isEmpty) return const {};
    final result = <String, dynamic>{};
    try {
      final wallet = await _db.collection('wallets').doc(uid).get();
      if (wallet.exists) result['wallet'] = wallet.data();
    } catch (_) {}
    try {
      final moderation = await _db.collection('moderation').doc(uid).get();
      if (moderation.exists) result['moderation'] = moderation.data();
    } catch (_) {}
    try {
      final admin = await _db.collection('adminUsers').doc(uid).get();
      if (admin.exists) result['admin'] = admin.data();
    } catch (_) {}
    return result;
  }

  Stream<List<RoomModel>> roomsStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db.collection('rooms').limit(100).snapshots().map((snap) {
      final rooms = snap.docs
          .map((doc) => RoomModel.fromMap(doc.id, doc.data()))
          .toList();
      rooms.sort((a, b) => b.online.compareTo(a.online));
      return rooms;
    });
  }

  Stream<List<RoomMember>> roomMembersStream(String roomId) {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db
        .collection('rooms')
        .doc(roomId)
        .collection('members')
        .snapshots()
        .map((snap) {
          final members = snap.docs
              .map((doc) => RoomMember.fromMap(doc.id, doc.data()))
              .where((member) => member.online)
              .toList();
          members.sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
          return members;
        });
  }

  Future<void> updateRoom({
    required AdminUser manager,
    required RoomModel room,
    String? title,
    String? announcement,
    int? themeIndex,
    String? themeImageUrl,
    bool? isLocked,
  }) async {
    _roomScope(manager, room);
    final data = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
    if (title != null) {
      final clean = title.trim();
      if (clean.length < 3 || clean.length > 60) {
        throw Exception('Room name 3-60 characters ho.');
      }
      data['title'] = clean;
      data['titleLower'] = clean.toLowerCase();
    }
    if (announcement != null) data['announcement'] = announcement.trim();
    if (themeIndex != null) data['themeIndex'] = themeIndex;
    if (themeImageUrl != null) data['themeImageUrl'] = themeImageUrl.trim();
    if (isLocked != null) data['isLocked'] = isLocked;
    await _db.collection('rooms').doc(room.id).update(data);
  }

  Future<void> changeRoomHost({
    required AdminUser manager,
    required RoomModel room,
    required UserProfile newHost,
  }) async {
    _requireGlobal(manager, 'change room host');
    await _db.collection('rooms').doc(room.id).update({
      'hostUid': newHost.uid,
      'hostName': newHost.nickname,
      'hostZomeoId': newHost.zomeoId,
      'hostCountry': newHost.country,
      'hostLevel': newHost.level,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> closeRoom({
    required AdminUser manager,
    required RoomModel room,
  }) async {
    _roomScope(manager, room);
    // Delete the useless/duplicate room and free its room number so
    // no orphan reservation is left behind.
    final batch = _db.batch();
    batch.delete(_db.collection('rooms').doc(room.id));
    if (room.roomNumber.trim().isNotEmpty) {
      batch.delete(_db.collection('roomNumbers').doc(room.roomNumber.trim()));
    }
    await batch.commit();
  }

  Future<void> kickRoomUser({
    required AdminUser manager,
    required RoomModel room,
    required String uid,
    String nickname = '',
  }) async {
    _roomScope(manager, room);
    final roomRef = _db.collection('rooms').doc(room.id);
    final batch = _db.batch();
    batch.set(roomRef.collection('kickedUsers').doc(uid), {
      'uid': uid,
      'nickname': nickname,
      'kickedBy': manager.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'kickedUntil': Timestamp.fromDate(
        DateTime.now().add(RoomModeration.kickRejoinBlock),
      ),
    });
    batch.update(roomRef.collection('members').doc(uid), {
      'online': false,
      'seatIndex': -1,
      'muted': true,
      'seatSinceAt': null,
      'seatRequestIndex': -1,
      'seatInviteIndex': -1,
      'seatInviteFromUid': '',
      'reactionEmoji': '',
      'reactionAt': null,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> banRoomUser({
    required AdminUser manager,
    required RoomModel room,
    required RoomMember member,
    String reason = '',
  }) async {
    _roomScope(manager, room);
    await _db
        .collection('rooms')
        .doc(room.id)
        .collection('bannedUsers')
        .doc(member.uid)
        .set({
          'uid': member.uid,
          'nickname': member.nickname,
          'reason': reason.trim(),
          'bannedBy': manager.uid,
          'createdAt': FieldValue.serverTimestamp(),
        });
    await kickRoomUser(
      manager: manager,
      room: room,
      uid: member.uid,
      nickname: member.nickname,
    );
  }

  Future<void> unbanRoomUser({
    required AdminUser manager,
    required RoomModel room,
    required String uid,
  }) async {
    _roomScope(manager, room);
    await _db
        .collection('rooms')
        .doc(room.id)
        .collection('bannedUsers')
        .doc(uid)
        .delete();
  }

  Future<void> setRoomMemberMuted({
    required AdminUser manager,
    required RoomModel room,
    required String uid,
    required bool muted,
  }) async {
    _roomScope(manager, room);
    await _db
        .collection('rooms')
        .doc(room.id)
        .collection('members')
        .doc(uid)
        .update({'muted': muted, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Future<void> setRoomMemberRole({
    required AdminUser manager,
    required RoomModel room,
    required String uid,
    required String role,
  }) async {
    _roomScope(manager, room);
    if (!['host', 'cohost', 'member'].contains(role)) {
      throw Exception('Select a valid room role.');
    }
    await _db
        .collection('rooms')
        .doc(room.id)
        .collection('members')
        .doc(uid)
        .update({'role': role, 'updatedAt': FieldValue.serverTimestamp()});
  }

  Stream<Map<String, dynamic>> configStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const {});
    return _db
        .collection('appConfig')
        .doc('global')
        .snapshots()
        .map((snap) => snap.data() ?? const <String, dynamic>{});
  }

  Future<void> saveConfig({
    required AdminUser manager,
    required Map<String, dynamic> values,
  }) async {
    _requireGlobal(manager, 'change app settings');
    await _db.collection('appConfig').doc('global').set({
      ...values,
      'updatedBy': manager.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<List<ReportItem>> reportsStream() {
    if (Firebase.apps.isEmpty) return Stream.value(const []);
    return _db.collection('reports').limit(50).snapshots().map((snap) {
      final items = snap.docs.map((doc) {
        final data = doc.data().map(
          (key, value) =>
              MapEntry(key, value is Timestamp ? value.toDate() : value),
        );
        return ReportItem.fromMap(doc.id, data);
      }).toList();
      items.sort(
        (a, b) => (b.createdAt ?? DateTime(2000)).compareTo(
          a.createdAt ?? DateTime(2000),
        ),
      );
      return items;
    });
  }

  void _requireReportRole(AdminUser manager) {
    if (!AdminUser.roleCanModerate(manager.role)) {
      throw Exception('Only an Admin or Global Manager can review reports.');
    }
  }

  Future<void> reviewReport({
    required AdminUser manager,
    required String reportId,
    required String status,
  }) async {
    _requireReportRole(manager);
    await _db.collection('reports').doc(reportId).update({
      'status': status,
      'reviewedBy': manager.uid,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Act on a reported user from the panel: global mute for a day,
  /// or a 3-day / 7-day / permanent ban, using the same moderation
  /// document the panel ban/mute buttons write. The report is then
  /// marked actioned. Country scope is enforced by ban/setMuted.
  Future<String> actOnReport({
    required AdminUser manager,
    required ReportItem report,
    required String action,
  }) async {
    _requireReportRole(manager);
    final targetUid = report.targetUid.isNotEmpty
        ? report.targetUid
        : (report.targetType == 'user' ? report.targetId : '');
    if (targetUid.isEmpty) {
      throw Exception(
        'This report has no user to act on. '
        'You can dismiss it or mark it reviewed.',
      );
    }
    if (targetUid == manager.uid) {
      throw Exception('You cannot act on a report about yourself.');
    }
    final target = await findUser(targetUid);
    if (target == null) {
      throw Exception('The reported user was not found.');
    }
    final reason = report.reason.trim().isEmpty
        ? 'Report action from manager panel'
        : 'Report: ${report.reason.trim()}';
    final String done;
    switch (action) {
      case 'mute1':
        await setMuted(manager: manager, target: target, muted: true, days: 1);
        done = '${target.nickname} is muted for 1 day.';
      case 'ban3':
        await ban(manager: manager, target: target, days: 3, reason: reason);
        done = '${target.nickname} is banned for 3 days.';
      case 'ban7':
        await ban(manager: manager, target: target, days: 7, reason: reason);
        done = '${target.nickname} is banned for 7 days.';
      case 'banPermanent':
        await ban(manager: manager, target: target, days: 0, reason: reason);
        done = '${target.nickname} is banned permanently.';
      default:
        throw Exception('Select a valid report action.');
    }
    await reviewReport(
      manager: manager,
      reportId: report.id,
      status: 'actioned',
    );
    return done;
  }

  Future<EarningReport> earningReport({required int days}) async {
    if (Firebase.apps.isEmpty) return const EarningReport();
    final now = DateTime.now();
    final start = days <= 1
        ? DateTime(now.year, now.month, now.day)
        : now.subtract(Duration(days: days - 1));
    final snap = await _db
        .collection('giftTransactions')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .limit(500)
        .get();
    var coins = 0;
    var beans = 0;
    final byHost = <String, int>{};
    final byRoom = <String, int>{};
    for (final doc in snap.docs) {
      final data = doc.data();
      final total = (data['totalCoins'] as num?)?.toInt() ?? 0;
      coins += total;
      beans += (data['beansEarned'] as num?)?.toInt() ?? 0;
      final host = data['recipientName'] as String? ?? 'Unknown host';
      final room = data['roomId'] as String? ?? 'Unknown room';
      byHost[host] = (byHost[host] ?? 0) + total;
      byRoom[room] = (byRoom[room] ?? 0) + total;
    }
    List<MapEntry<String, int>> sorted(Map<String, int> map) {
      final entries = map.entries.toList();
      entries.sort((a, b) => b.value.compareTo(a.value));
      return entries.take(10).toList();
    }

    return EarningReport(
      totalCoins: coins,
      totalBeans: beans,
      giftCount: snap.docs.length,
      byHost: sorted(byHost),
      byRoom: sorted(byRoom),
    );
  }
}
