import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../data/economy_catalog.dart';
import '../models/admin_user.dart';
import '../models/app_config.dart';
import '../models/commission_plan.dart';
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

/// One Global Manager Panel reward package: coins plus a VIP
/// tier for a fixed duration, sent to a searched ID in a single
/// transaction. A Manager cannot send reward packages.
class RewardPackage {
  final String name;
  final int coins;
  final int vipTier;
  final int days;
  const RewardPackage({
    required this.name,
    required this.coins,
    required this.vipTier,
    required this.days,
  });
  String get durationLabel => days <= 0 ? 'Permanent' : '$days days';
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
      final uidValue = index.data()?['uid'];
      final uid = uidValue is String ? uidValue : '';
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
    // Legacy profiles stored zomeoId as a number: a string query
    // never matches them, so the recipient looked "not found".
    final numericId = int.tryParse(q);
    if (numericId != null) {
      qs = await _db
          .collection('users')
          .where('zomeoId', isEqualTo: numericId)
          .limit(1)
          .get();
      if (qs.docs.isNotEmpty)
        return UserProfile.fromMap(qs.docs.first.id, qs.docs.first.data());
    }
    qs = await _db
        .collection('users')
        .where('nicknameLower', isEqualTo: q.toLowerCase())
        .limit(1)
        .get();
    if (qs.docs.isNotEmpty)
      return UserProfile.fromMap(qs.docs.first.id, qs.docs.first.data());
    return null;
  }

  // The Global Manager is the top role. Super Admin is a separate
  // limited panel role granted by the Global Manager.
  bool isOwner(AdminUser manager) => manager.isGlobalManager;

  /// Commission hierarchy parent role for the actor. The role doc
  /// is the source; tag-only centers keep their center role.
  String hierarchyActorRole(AdminUser manager) {
    final role = AdminUser.normalizeRole(manager.role);
    return role.isEmpty ? 'globalmanager' : role;
  }

  static const Map<String, String> hierarchyTagRoles = {
    'owner': 'owner',
    'global manager': 'globalmanager',
    'manager': 'manager',
    'super admin': 'superadmin',
    'admin': 'admin',
    'bd': 'bd',
    'agency': 'agency',
    'host': 'host',
  };

  /// Role tag+frame bundles a Super Admin may give. Host is not
  /// available to a Super Admin. Giving Admin/BD/Agency also opens
  /// that center.
  static const Map<String, (String, String)> superAdminBundles = {
    'admin': ('Admin', 'admin-frame'),
    'agency': ('Agency', 'agency-frame'),
    'bd': ('BD', 'bd-frame'),
  };

  /// Every hierarchy bundle, including Host for the Global Manager
  /// and the existing Agency host flow.
  static const Map<String, (String, String)> managerBundles = {
    'superadmin': ('Super Admin', 'super-admin-frame'),
    'admin': ('Admin', 'admin-frame'),
    'bd': ('BD', 'bd-frame'),
    'agency': ('Agency', 'agency-frame'),
  };

  /// Reward packages only the Global Manager can send, from the
  /// Global Manager Panel. These are separate from the Coin
  /// Seller recharge: package coins go to the personal wallet
  /// together with the VIP tier and duration.
  static const List<RewardPackage> rewardPackages = [
    RewardPackage(name: 'Starter Reward', coins: 100000, vipTier: 1, days: 7),
    RewardPackage(name: 'Silver Reward', coins: 250000, vipTier: 2, days: 30),
    RewardPackage(name: 'Gold Reward', coins: 500000, vipTier: 3, days: 30),
    RewardPackage(name: 'Royal Reward', coins: 1000000, vipTier: 4, days: 30),
    RewardPackage(name: 'Crown Reward', coins: 2500000, vipTier: 5, days: 90),
    RewardPackage(name: 'Legend Reward', coins: 5000000, vipTier: 6, days: 90),
  ];

  /// Reward packages are Global Manager only. A Manager keeps the
  /// normal VIP 1 to VIP 6 grant, but can never send a package.
  static bool canSendRewardPackage(AdminUser manager) =>
      manager.isGlobalManager;

  /// Only the exact packages above can be sent; amounts, VIP
  /// tiers and durations cannot be changed at send time.
  static bool isRewardPackage(RewardPackage package) => rewardPackages.any(
    (p) =>
        p.name == package.name &&
        p.coins == package.coins &&
        p.vipTier == package.vipTier &&
        p.days == package.days,
  );

  static const Map<String, (String, String)> hierarchyBundles = {
    ...managerBundles,
    'host': ('Host', 'host-frame'),
  };

  /// Bundle roles an actor role may create. Tag-based access is
  /// added at runtime in [_allowedBundleRoles].
  static Set<String> bundleRolesForActorRole(String role) {
    switch (AdminUser.normalizeRole(role)) {
      case 'globalmanager':
        return {'manager', 'superadmin', 'admin', 'agency', 'bd', 'host'};
      case 'manager':
        return {'superadmin', 'admin', 'bd', 'agency'};
      case 'superadmin':
        return {'admin', 'agency', 'bd'};
      case 'admin':
        return {'bd', 'agency'};
      case 'bd':
        return {'agency'};
      default:
        return {};
    }
  }

  Future<Set<String>> _allowedBundleRoles(AdminUser manager) async {
    final allowed = {...bundleRolesForActorRole(manager.role)};
    if (manager.isGlobalManager ||
        manager.isPanelManager ||
        manager.isSuperAdmin)
      return allowed;
    final actor = await findUser(manager.uid);
    final tags = actor?.tags.map((t) => t.trim().toLowerCase()).toSet() ?? {};
    if (tags.contains('manager')) {
      allowed.addAll({'superadmin', 'admin', 'bd', 'agency'});
    }
    if (tags.contains('admin')) allowed.addAll({'bd', 'agency'});
    if (tags.contains('bd')) allowed.add('agency');
    return allowed;
  }

  Future<bool> _isHierarchyActor(AdminUser manager) async =>
      manager.isGlobalManager ||
      manager.isPanelManager ||
      manager.isSuperAdmin ||
      (await _allowedBundleRoles(manager)).isNotEmpty;

  /// Frames a Super Admin may send: the three role frames above plus
  /// the regular supplied store frames. No official/owner/global
  /// manager/super admin frames, no entries, cars or other items.
  static bool superAdminCanGrantItem(StoreItem item) {
    if (item.category == 'VIP') {
      final tier = int.tryParse(item.id.replaceFirst('vip-', '')) ?? 0;
      return tier >= 1 && tier <= 5;
    }
    if (item.category != 'Frame') return false;
    if (superAdminBundles.values.any((b) => b.$2 == item.id)) return true;
    return EconomyCatalog.storeItemsFor(
      'Frame',
    ).any((frame) => frame.id == item.id);
  }

  static bool managerCanGrantItem(StoreItem item) {
    if (item.category == 'VIP') {
      final tier = int.tryParse(item.id.replaceFirst('vip-', '')) ?? 0;
      return tier >= 1 && tier <= 6;
    }
    if (item.category != 'Frame') return false;
    if (managerBundles.values.any((b) => b.$2 == item.id)) return true;
    return EconomyCatalog.storeItemsFor(
      'Frame',
    ).any((frame) => frame.id == item.id);
  }

  void _requireSuperAdminItem(AdminUser manager, StoreItem item) {
    if (manager.isSuperAdmin && !superAdminCanGrantItem(item)) {
      throw Exception(
        'A Super Admin can only send Admin, Agency and BD '
        'frames, regular frames and VIP 1 to VIP 5. No Host, VIP 6 to VIP 8, or SVIP.',
      );
    }
    if (item.id == 'super-admin-frame' &&
        !manager.isGlobalManager &&
        !manager.isPanelManager) {
      throw Exception(
        'Only a Global Manager or Manager can grant or remove the Super Admin frame.',
      );
    }
  }

  Future<void> _requireHierarchyItem(AdminUser manager, StoreItem item) async {
    _requireSuperAdminItem(manager, item);
    if (manager.isPanelManager && !managerCanGrantItem(item)) {
      throw Exception(
        'A Manager can only send Super Admin, Admin, BD and Agency '
        'frames, regular frames and VIP 1 to VIP 6. No SVIP.',
      );
    }
    if (manager.isGlobalManager ||
        manager.isPanelManager ||
        manager.isSuperAdmin) {
      return;
    }
    final allowed = await _allowedBundleRoles(manager);
    if (allowed.isEmpty) return;
    final allowedFrames = allowed.map((role) => hierarchyBundles[role]!.$2);
    if (!allowedFrames.contains(item.id)) {
      throw Exception(
        'This center can only give its hierarchy role tag and frame.',
      );
    }
  }

  Future<String> _adminRoleOf(String uid) async {
    final snap = await _db.collection('adminUsers').doc(uid).get();
    return AdminUser.normalizeRole(snap.data()?['role'] as String?);
  }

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
    bool syncSuperAdmin = true,
  }) async {
    _scope(manager, target);
    await _requireNotProtectedTarget(manager, target, 'change items on');
    await _requireHierarchyItem(manager, item);
    if (item.id == 'global-manager-frame' && !manager.isGlobalManager) {
      throw Exception(
        'Only global manager can grant the Global Manager frame.',
      );
    }
    if (item.id == 'owner-frame' && !manager.isGlobalManager) {
      throw Exception('Only global manager can grant the Owner frame.');
    }
    if (item.category == 'SVIP' && !manager.isGlobalManager) {
      throw Exception('Only global manager can grant SVIP.');
    }
    if (item.category == 'VIP' &&
        !manager.isGlobalManager &&
        !manager.isPanelManager &&
        !manager.isSuperAdmin) {
      throw Exception(
        'Only a Global Manager, Manager or Super Admin can grant VIP.',
      );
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
        await _syncSuperAdminAfterGrant(manager, target, item, syncSuperAdmin);
        return '${item.name} sent and equipped on ${target.nickname}.';
      } catch (e) {
        if (item.id == 'super-admin-frame') rethrow;
        return '${item.name} has been sent to ${target.nickname}. '
            'They can equip it from My Dress.';
      }
    }
    await _syncSuperAdminAfterGrant(manager, target, item, syncSuperAdmin);
    return '${item.name} has been sent to ${target.nickname}.';
  }

  Future<String> revokeItem({
    required AdminUser manager,
    required UserProfile target,
    required StoreItem item,
    bool syncSuperAdmin = true,
  }) async {
    _scope(manager, target);
    await _requireNotProtectedTarget(manager, target, 'change items on');
    await _requireHierarchyItem(manager, item);
    if (item.id == 'global-manager-frame' && !manager.isGlobalManager) {
      throw Exception(
        'Only global manager can remove the Global Manager frame.',
      );
    }
    if (item.id == 'owner-frame' && !manager.isGlobalManager) {
      throw Exception('Only global manager can remove the Owner frame.');
    }
    if (item.category == 'SVIP' && !manager.isGlobalManager) {
      throw Exception('Only global manager can remove SVIP.');
    }
    if (item.category == 'VIP' &&
        !manager.isGlobalManager &&
        !manager.isPanelManager &&
        !manager.isSuperAdmin) {
      throw Exception(
        'Only a Global Manager, Manager or Super Admin can remove VIP.',
      );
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
        return '${item.name} has been removed. '
            'It will disappear from the profile shortly.';
      }
    }
    if (syncSuperAdmin &&
        item.id == 'super-admin-frame' &&
        (manager.isGlobalManager || manager.isPanelManager)) {
      await _syncSuperAdminAfterRevoke(manager, target);
    }
    return '${item.name} removed from ${target.nickname}.';
  }

  // Giving the Super Admin tag or frame also gives the Super Admin
  // panel; removing either one removes the panel again.
  Future<void> _syncSuperAdminAfterGrant(
    AdminUser manager,
    UserProfile target,
    StoreItem item,
    bool sync,
  ) async {
    if (!sync || item.id != 'super-admin-frame') return;
    if (!manager.isGlobalManager && !manager.isPanelManager) return;
    if (await _adminRoleOf(target.uid) != 'superadmin') {
      await grantRole(
        manager: manager,
        target: target,
        role: 'superadmin',
        country: '',
      );
    }
  }

  Future<void> _syncSuperAdminAfterRevoke(
    AdminUser manager,
    UserProfile target,
  ) async {
    if (await _adminRoleOf(target.uid) == 'superadmin') {
      await revokeRole(
        manager: manager,
        targetUid: target.uid,
        targetNickname: target.nickname,
      );
    } else if (target.tags.any(
      (t) => t.trim().toLowerCase() == 'super admin',
    )) {
      await setTags(
        manager: manager,
        target: target,
        tags: target.tags
            .where((t) => t.trim().toLowerCase() != 'super admin')
            .toList(),
        agencyId: target.agencyId,
        bdId: target.bdId,
        syncSuperAdmin: false,
      );
    }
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
    if (svip) {
      _requireGlobal(manager, 'grant SVIP');
    } else if (tier < 1 || tier > 8) {
      throw Exception('VIP level must be between 1 and 8.');
    } else if (!manager.isGlobalManager &&
        !manager.isPanelManager &&
        !manager.isSuperAdmin) {
      throw Exception(
        'Only a Global Manager, Manager or Super Admin can grant VIP.',
      );
    } else if (manager.isPanelManager && tier > 6) {
      throw Exception('A Manager can only grant VIP 1 to VIP 6.');
    } else if (manager.isSuperAdmin && tier > 5) {
      throw Exception('A Super Admin can only grant VIP 1 to VIP 5.');
    }
    if ((manager.isSuperAdmin || manager.isPanelManager) && entryItem != null) {
      throw Exception('This panel cannot grant entries.');
    }
    final label = svip ? 'SVIP $tier' : 'VIP $tier';
    await grantItem(
      manager: manager,
      target: target,
      item: svip ? EconomyCatalog.svipItem(tier) : EconomyCatalog.vipItem(tier),
      days: days,
    );
    final notes = <String>['$label has been applied'];
    try {
      await _db.collection('users').doc(target.uid).update({
        svip ? 'svipTier' : 'vipTier': tier,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      notes.add('The tag and frame have been applied to the profile');
    } catch (_) {
      notes.add('The tag and frame will appear on the profile shortly');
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
    if (svip) {
      _requireGlobal(manager, 'remove SVIP');
    } else if (tier < 1 || tier > 8) {
      throw Exception('VIP level must be between 1 and 8.');
    } else if (!manager.isGlobalManager &&
        !manager.isPanelManager &&
        !manager.isSuperAdmin) {
      throw Exception(
        'Only a Global Manager, Manager or Super Admin can remove VIP.',
      );
    } else if (manager.isPanelManager && tier > 6) {
      throw Exception('A Manager can only remove VIP 1 to VIP 6.');
    } else if (manager.isSuperAdmin && tier > 5) {
      throw Exception('A Super Admin can only remove VIP 1 to VIP 5.');
    }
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
      return '$label has been removed from the profile.';
    } catch (_) {
      return '$label has been removed. '
          'The tag and frame will disappear from the profile shortly.';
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

  /// User Management role selection to panel role. Manager and
  /// Global Manager are different roles: 'manager' must never map
  /// to 'globalmanager' (that mapping put the Global Manager tag
  /// and panel on IDs that were only given Manager).
  static String? panelRoleForUserRole(String role) => switch (role) {
    'owner' || 'globalmanager' => 'globalmanager',
    'manager' => 'manager',
    'superadmin' => 'superadmin',
    'admin' => 'admin',
    _ => null,
  };

  /// Tags after giving a panel role. Manager keeps only the
  /// Manager tag (any Global Manager tag is removed) and Global
  /// Manager keeps only the Global Manager tag (any Manager tag
  /// is removed), so the two can never show together. Other tags
  /// are preserved. This is also the correction for an ID that
  /// already carries the wrong Global Manager tag: granting
  /// Manager again cleans it.
  static List<String> tagsForPanelRole(List<String> existing, String role) {
    final cleanRole = AdminUser.normalizeRole(role);
    if (cleanRole != 'manager' &&
        cleanRole != 'globalmanager' &&
        cleanRole != 'superadmin') {
      return cleanTags(existing);
    }
    final wanted = switch (cleanRole) {
      'manager' => 'Manager',
      'globalmanager' => 'Global Manager',
      _ => 'Super Admin',
    };
    final removed = switch (cleanRole) {
      'manager' => 'global manager',
      'globalmanager' => 'manager',
      _ => '',
    };
    return cleanTags([
      ...existing.where((t) => t.trim().toLowerCase() != removed),
      wanted,
    ]);
  }

  /// Canonical profile tag for every panel/center role.
  static const Map<String, String> roleTags = {
    'globalmanager': 'Global Manager',
    'manager': 'Manager',
    'superadmin': 'Super Admin',
    'admin': 'Admin',
    'bd': 'BD',
    'agency': 'Agency',
    'cs': 'CS',
    'csleader': 'CS Leader',
    'moderator': 'Moderator',
  };

  /// Role frame for every panel/center role that has one.
  /// Manager has no supplied frame artwork, so it has no entry:
  /// a Manager ID must never wear the Global Manager frame.
  static const Map<String, String> roleFrameIds = {
    'owner': 'owner-frame',
    'globalmanager': 'global-manager-frame',
    'superadmin': 'super-admin-frame',
    'admin': 'admin-frame',
    'bd': 'bd-frame',
    'agency': 'agency-frame',
    'host': 'host-frame',
  };

  /// Role frames that must come off when [role] is granted: every
  /// frame belonging to a higher role than the new one. A
  /// downgrade (Owner/Global Manager to Manager, Admin to BD,
  /// and so on) used to clean the tag but leave the higher role
  /// frame equipped and owned, so the old rank kept showing on
  /// the profile, seat and chat of the other phone.
  static List<String> roleFramesToRemoveOnGrant(String role) {
    final cleanRole = AdminUser.normalizeRole(role);
    const rank = <String, int>{
      'owner': 110,
      'globalmanager': 100,
      'manager': 90,
      'superadmin': 80,
      'admin': 70,
      'bd': 50,
      'agency': 40,
      'host': 30,
    };
    final newRank = rank[cleanRole];
    if (newRank == null) return const [];
    return [
      for (final entry in roleFrameIds.entries)
        if ((rank[entry.key] ?? 0) > newRank) entry.value,
    ];
  }

  /// Role frame that belongs to a removed profile [tag], if any.
  static String? roleFrameForRemovedTag(String tag) {
    final clean = tag.trim().toLowerCase();
    for (final entry in roleTags.entries) {
      if (entry.value.toLowerCase() == clean) {
        return roleFrameIds[entry.key];
      }
    }
    if (clean == 'owner') return roleFrameIds['owner'];
    if (clean == 'host') return roleFrameIds['host'];
    return null;
  }

  /// Expire and unequip [frameIds] on [target] when the ID owns
  /// or wears them. A lower panel may not be allowed to expire
  /// an Owner/Global Manager frame in inventory; the frame must
  /// still come off the profile, so a failed revoke falls back
  /// to clearing the equipped field alone. Never throws: the
  /// role/tag change that called this has already landed.
  Future<void> _expireRoleFrames(
    AdminUser manager,
    UserProfile target,
    Iterable<String> frameIds,
  ) async {
    for (final frameId in frameIds.toSet()) {
      try {
        final frameRef = _db
            .collection('users')
            .doc(target.uid)
            .collection('inventory')
            .doc(frameId);
        final refreshed = await findUser(target.uid) ?? target;
        final wearing =
            refreshed.equippedFrameId == frameId ||
            refreshed.equippedSeatFrameId == frameId;
        if (!(await frameRef.get()).exists && !wearing) continue;
        final frame = EconomyCatalog.storeItems.firstWhere(
          (item) => item.id == frameId,
        );
        try {
          await revokeItem(
            manager: manager,
            target: refreshed,
            item: frame,
            syncSuperAdmin: false,
          );
        } catch (_) {
          if (wearing) {
            await _db.collection('users').doc(target.uid).update({
              if (refreshed.equippedFrameId == frameId) 'equippedFrameId': '',
              if (refreshed.equippedSeatFrameId == frameId)
                'equippedSeatFrameId': '',
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      } catch (_) {
        // Role and tag are already corrected.
      }
    }
  }

  /// Tags after granting [role] as the ID's one panel/center role.
  /// The new role's tag is added and every higher hierarchy tag is
  /// removed in the same write, so a downgrade (for example Global
  /// Manager to Super Admin, or Manager to Admin) can never leave
  /// the old higher tag behind to keep the old panel open. Lower
  /// tags are kept. The Owner tag only survives a Global Manager
  /// grant. CS/CS Leader/Moderator are side roles: they only clear
  /// Owner/Global Manager/Manager.
  static List<String> tagsForRoleGrant(List<String> existing, String role) {
    final cleanRole = AdminUser.normalizeRole(role);
    final wanted = roleTags[cleanRole];
    if (wanted == null) return cleanTags(existing);
    const rank = <String, int>{
      'global manager': 100,
      'manager': 90,
      'super admin': 80,
      'admin': 70,
      'bd': 50,
      'agency': 40,
    };
    final newRank = switch (cleanRole) {
      'globalmanager' => 100,
      'manager' => 90,
      'superadmin' => 80,
      'admin' => 70,
      'bd' => 50,
      'agency' => 40,
      _ => 95,
    };
    return cleanTags([
      ...existing.where((t) {
        final tag = t.trim().toLowerCase();
        if (tag == 'owner') return cleanRole == 'globalmanager';
        // Manager and Global Manager tags never show together.
        if (tag == 'manager') return cleanRole == 'manager';
        if (tag == 'global manager') {
          return cleanRole == 'globalmanager';
        }
        final tagRank = rank[tag];
        return tagRank == null || tagRank <= newRank;
      }),
      wanted,
    ]);
  }

  /// The one panel role a tag set asks for, highest first. Ticking
  /// Global Manager and Super Admin together is a Global Manager,
  /// never a Super Admin role doc under a Global Manager tag.
  static String? desiredPanelRoleForTags(List<String> tags) {
    final lower = tags.map((t) => t.trim().toLowerCase()).toSet();
    if (lower.contains('global manager') && !lower.contains('manager')) {
      return 'globalmanager';
    }
    if (lower.contains('manager')) return 'manager';
    if (lower.contains('super admin')) return 'superadmin';
    return null;
  }

  /// True when [tags]/[role] mark an ID a lower panel must never
  /// ban, mute or strip: Owner, Global Manager or Manager.
  static bool isProtectedPanelTarget(List<String> tags, String role) {
    final lower = tags.map((t) => t.trim().toLowerCase()).toSet();
    return lower.contains('owner') ||
        lower.contains('global manager') ||
        lower.contains('manager') ||
        const [
          'globalmanager',
          'manager',
        ].contains(AdminUser.normalizeRole(role));
  }

  Future<void> _requireNotProtectedTarget(
    AdminUser manager,
    UserProfile target,
    String what,
  ) async {
    if (manager.isGlobalManager) return;
    final role = await _adminRoleOf(target.uid);
    if (isProtectedPanelTarget(target.tags, role)) {
      throw Exception(
        'Only the Global Manager can $what this ID. '
        'Please contact the Global Manager.',
      );
    }
  }

  Future<void> setTags({
    required AdminUser manager,
    required UserProfile target,
    required List<String> tags,
    String agencyId = '',
    String bdId = '',
    bool syncSuperAdmin = true,
    bool syncRoles = true,
  }) async {
    _scope(manager, target);
    if (!manager.isGlobalManager) {
      final allowedRoles = await _allowedBundleRoles(manager);
      if (allowedRoles.isNotEmpty) {
        final before = target.tags.map((t) => t.trim().toLowerCase()).toSet();
        final after = tags.map((t) => t.trim().toLowerCase()).toSet();
        final changed = before
            .difference(after)
            .union(after.difference(before));
        final allowedTags = allowedRoles
            .map((role) => hierarchyBundles[role]!.$1.toLowerCase())
            .toSet();
        if (!changed.every(allowedTags.contains)) {
          throw Exception(
            'This center can only give or remove its hierarchy tags: '
            '${allowedTags.join(', ')}.',
          );
        }
        if (agencyId.trim() != target.agencyId.trim() &&
            !allowedRoles.contains('agency')) {
          throw Exception('This center cannot change the agency code.');
        }
        if (bdId.trim() != target.bdId.trim() && !allowedRoles.contains('bd')) {
          throw Exception('This center cannot change the BD code.');
        }
      }
    }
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
    final hasSuperAdmin = tags.any(
      (t) => t.trim().toLowerCase() == 'super admin',
    );
    final hadSuperAdmin = target.tags.any(
      (t) => t.trim().toLowerCase() == 'super admin',
    );
    if (hasSuperAdmin != hadSuperAdmin &&
        !manager.isGlobalManager &&
        !manager.isPanelManager) {
      throw Exception(
        'Only a Global Manager or Manager can grant or remove the Super Admin tag.',
      );
    }
    // Coin Seller and Coin Reseller tags open money panels:
    // only the Global Manager can give or remove them. A lower
    // panel (Manager, Super Admin, Admin, BD, Agency) can
    // never grant them, even by ticking the tag tile.
    for (final moneyTag in const [
      'coin seller',
      'coin seller vip',
      'coin reseller',
    ]) {
      final has = tags.any((t) => t.trim().toLowerCase() == moneyTag);
      final had = target.tags.any((t) => t.trim().toLowerCase() == moneyTag);
      if (has != had && !manager.isGlobalManager) {
        throw Exception(
          'Only a Global Manager can grant or remove the '
          '${moneyTag == 'coin reseller' ? 'Coin Reseller' : 'Coin Seller'} tag.',
        );
      }
    }
    final hasManager = tags.any((t) => t.trim().toLowerCase() == 'manager');
    final hadManager = target.tags.any(
      (t) => t.trim().toLowerCase() == 'manager',
    );
    if (hasManager != hadManager && !manager.isGlobalManager) {
      throw Exception(
        'Only a Global Manager can grant or remove the Manager tag.',
      );
    }
    // Removing a tag must also clear the field that used to
    // re-create it on the profile. The panel passes the old
    // Agency/BD code text back in, so honour the untick over the
    // stale code. Host assignment is cleared by the Global
    // Manager, the only actor allowed to remove the Host tag.
    // Manager and Global Manager tags are mutually exclusive:
    // ticking one removes the other in the same write.
    var effectiveTags = tags;
    if (manager.isGlobalManager && hasGm) {
      effectiveTags = tagsForPanelRole(tags, 'globalmanager');
    } else if (manager.isGlobalManager && hasManager) {
      effectiveTags = tagsForPanelRole(tags, 'manager');
    }
    final removedTags = target.tags
        .map((t) => t.trim().toLowerCase())
        .toSet()
        .difference(effectiveTags.map((t) => t.trim().toLowerCase()).toSet());
    final addedTags = effectiveTags
        .map((t) => t.trim().toLowerCase())
        .toSet()
        .difference(target.tags.map((t) => t.trim().toLowerCase()).toSet());
    // An ID can never downgrade itself from here: unticking your
    // own Owner/Global Manager/Manager tag (or your own role tag)
    // used to write the tags first and only then fail on the role
    // sync, leaving the profile downgraded. Block it before any
    // write. Cleaning a wrong extra Manager tag off a Global
    // Manager ID (both ticked) still works.
    if (target.uid == manager.uid) {
      final ownRoleTag = roleTags[AdminUser.normalizeRole(manager.role)]
          ?.toLowerCase();
      final protectedRemoved = removedTags.intersection({
        'owner',
        'global manager',
        'manager',
        if (ownRoleTag != null) ownRoleTag,
      });
      if (protectedRemoved.isNotEmpty) {
        throw Exception(
          'Your own panel access cannot be changed from here. '
          'Please ask another Global Manager to change it.',
        );
      }
    }
    if (!manager.isGlobalManager &&
        removedTags.union(addedTags).isNotEmpty &&
        (await _allowedBundleRoles(manager)).isEmpty) {
      throw Exception(
        'This center cannot change tags. '
        'Please contact the Global Manager.',
      );
    }
    String? addedHierarchyRole;
    for (final tag in hierarchyTagRoles.keys) {
      if (addedTags.contains(tag)) {
        addedHierarchyRole = hierarchyTagRoles[tag];
        break;
      }
    }
    final removedHierarchyRole = hierarchyTagRoles.entries
        .where((e) => removedTags.contains(e.key))
        .map((e) => e.value)
        .contains(target.hierarchyRole);
    // Repair older grants too: tag already present but the
    // adminUsers panel role missing must still be created.
    // Role sync runs BEFORE the tag write, as one desired panel
    // role (highest tag wins). Before, tags were written first and
    // Global Manager + Super Admin ticked together ended with a
    // Super Admin role doc under a Global Manager tag, and a
    // failed role write left a tag-only Global Manager behind.
    final desiredRole = desiredPanelRoleForTags(effectiveTags);
    final canSyncDesired =
        desiredRole != null &&
        (manager.isGlobalManager ||
            (desiredRole == 'superadmin' && manager.isPanelManager));
    var syncedRole = false;
    if (syncRoles && syncSuperAdmin) {
      final existingRole = await _adminRoleOf(target.uid);
      if (canSyncDesired && existingRole != desiredRole) {
        await grantRole(
          manager: manager,
          target: target,
          role: desiredRole,
          country: '',
        );
        syncedRole = true;
      } else {
        // A removed role tag must also close its panel/center,
        // before the tag write, so the role doc never keeps the
        // center open after the tag is gone.
        final removedRoles = removedTags
            .map(
              (tag) => roleTags.entries
                  .where((e) => e.value.toLowerCase() == tag)
                  .map((e) => e.key)
                  .firstOrNull,
            )
            .whereType<String>()
            .toSet();
        if (removedRoles.contains(existingRole)) {
          final allowedSync = manager.isGlobalManager
              ? removedRoles
              : await _allowedBundleRoles(manager);
          if (allowedSync.contains(existingRole)) {
            await revokeRole(
              manager: manager,
              targetUid: target.uid,
              targetNickname: target.nickname,
            );
            syncedRole = true;
          }
        }
      }
    }
    final panelTagChanged = addedTags.union(removedTags).intersection({
      'global manager',
      'manager',
      'super admin',
    }).isNotEmpty;
    await _db.collection('users').doc(target.uid).update({
      'tags': cleanTags(effectiveTags),
      'agencyId': removedTags.contains('agency') ? '' : agencyId.trim(),
      'bdId': removedTags.contains('bd') ? '' : bdId.trim(),
      if (removedTags.contains('host') && manager.isGlobalManager)
        'hostAgencyId': '',
      // Commission parent link: whoever grants the role tag is
      // the parent commission flows up to. A panel-role change
      // points the link at that role; removing the hierarchy
      // role clears only its own link.
      if (panelTagChanged && desiredRole != null && syncedRole) ...{
        'hierarchyRole': desiredRole,
        'hierarchyParentUid': manager.uid,
        'hierarchyParentRole': hierarchyActorRole(manager),
      } else if (addedHierarchyRole != null && !panelTagChanged) ...{
        'hierarchyRole': addedHierarchyRole,
        'hierarchyParentUid': manager.uid,
        'hierarchyParentRole': hierarchyActorRole(manager),
      } else if (removedHierarchyRole) ...{
        'hierarchyRole': '',
        'hierarchyParentUid': '',
        'hierarchyParentRole': '',
      },
      'updatedAt': FieldValue.serverTimestamp(),
    });
    // A removed role tag takes its role frame with it, even
    // when there was no role doc to revoke (tag-only Admin/BD/
    // Agency/Host grants): otherwise the tag disappeared but
    // the frame kept showing the old rank everywhere.
    final removedFrames = removedTags
        .map(roleFrameForRemovedTag)
        .whereType<String>()
        .toList();
    if (removedFrames.isNotEmpty) {
      final refreshed = await findUser(target.uid) ?? target;
      await _expireRoleFrames(manager, refreshed, removedFrames);
    }
  }

  /// Give or remove one hierarchy tag+frame bundle. Admin opens
  /// the Admin Center, BD opens the BD Center and Agency opens
  /// the Agency Center (role + tag + frame together, with an
  /// agency/BD code assigned when missing). Host is tag+frame
  /// only and is not available to a Super Admin. Super Admin:
  /// Admin/Agency/BD. Admin Center: BD/Agency. BD Center: Agency.
  Future<String> setRoleBundle({
    required AdminUser manager,
    required UserProfile target,
    required String role,
    required bool grant,
  }) async {
    final bundle = hierarchyBundles[role];
    if (bundle == null) throw Exception('Select a valid role.');
    if (!(await _allowedBundleRoles(manager)).contains(role)) {
      throw Exception(
        'This center cannot give or remove the ${bundle.$1} role.',
      );
    }
    if (target.uid == manager.uid && role != 'host') {
      throw Exception('You cannot change your own center access.');
    }
    _scope(manager, target);
    final frame = EconomyCatalog.storeItems.firstWhere(
      (item) => item.id == bundle.$2,
    );
    if (grant) {
      if (role != 'host') {
        await grantRole(
          manager: manager,
          target: target,
          role: role,
          country: target.country,
        );
      }
      final refreshed = await findUser(target.uid) ?? target;
      final ownCode = refreshed.zomeoId.trim().isNotEmpty
          ? refreshed.zomeoId.trim()
          : refreshed.uid;
      await setTags(
        manager: manager,
        target: refreshed,
        tags: cleanTags([...refreshed.tags, bundle.$1]),
        agencyId: role == 'agency' && refreshed.agencyId.trim().isEmpty
            ? ownCode
            : refreshed.agencyId,
        bdId: role == 'bd' && refreshed.bdId.trim().isEmpty
            ? ownCode
            : refreshed.bdId,
      );
      final afterTags = await findUser(target.uid) ?? refreshed;
      await _db.collection('users').doc(target.uid).update({
        'hierarchyRole': role,
        'hierarchyParentUid': manager.uid,
        'hierarchyParentRole': hierarchyActorRole(manager),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      await grantItem(
        manager: manager,
        target: afterTags,
        item: frame,
        equip: true,
      );
      final center = switch (role) {
        'superadmin' => ' Super Admin panel is open for this ID.',
        'admin' => ' Admin Center is open for this ID.',
        'bd' => ' BD Center is open for this ID.',
        'agency' => ' Agency Center is open for this ID.',
        _ => '',
      };
      return '${bundle.$1} tag and frame applied to ${target.nickname}.$center';
    }
    await setTags(
      manager: manager,
      target: target,
      tags: target.tags
          .where((t) => t.trim().toLowerCase() != bundle.$1.toLowerCase())
          .toList(),
      // Removing the bundle clears its code whatever value was
      // saved; a leftover custom code used to bring the tag back.
      agencyId: role == 'agency' ? '' : target.agencyId,
      bdId: role == 'bd' ? '' : target.bdId,
      syncRoles: false,
    );
    if (role == 'host' && target.hostAgencyId.trim().isNotEmpty) {
      final refreshedHost = await findUser(target.uid) ?? target;
      await transfer(
        manager: manager,
        target: refreshedHost,
        field: 'hostAgencyId',
        value: '',
      );
    }
    final refreshed = await findUser(target.uid) ?? target;
    await revokeItem(manager: manager, target: refreshed, item: frame);
    if (role != 'host' && await _adminRoleOf(target.uid) == role) {
      await revokeRole(
        manager: manager,
        targetUid: target.uid,
        targetNickname: target.nickname,
      );
    }
    return '${bundle.$1} tag and frame removed from ${target.nickname}.';
  }

  Future<void> ban({
    required AdminUser manager,
    required UserProfile target,
    required int days,
    required String reason,
  }) async {
    if (!manager.isGlobalManager && !manager.isPanelManager) {
      throw Exception('Only a Global Manager or Manager can ban an ID.');
    }
    if (target.uid == manager.uid) {
      throw Exception('You cannot ban your own ID.');
    }
    await _requireNotProtectedTarget(manager, target, 'ban');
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
    if (!manager.isGlobalManager && !manager.isPanelManager) {
      throw Exception(
        'Only a Global Manager or Manager can mute an ID. '
        'Please contact the Global Manager.',
      );
    }
    await _requireNotProtectedTarget(manager, target, 'mute');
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

  /// Send a reward package (coins + VIP tier + duration) to the
  /// searched ID. Global Manager only; a Manager is blocked here
  /// and in the Firestore rules. Wallet credit, wallet ledger,
  /// VIP inventory, the profile VIP tier and the recipient
  /// notification are written in ONE transaction, so the package
  /// either lands completely or not at all. A longer or
  /// permanent VIP the ID already holds is never shortened, and a
  /// higher VIP tier already on the profile is never lowered.
  Future<String> sendRewardPackage({
    required AdminUser manager,
    required UserProfile target,
    required RewardPackage package,
    String? idempotencyKey,
  }) async {
    _requireGlobal(manager, 'send reward packages');
    _scope(manager, target);
    if (!isRewardPackage(package)) {
      throw Exception('This reward package is not available.');
    }
    final item = EconomyCatalog.vipItem(package.vipTier);
    // One confirm intent = one package. A double-tap or timeout
    // retry with the same key finds its ledger entry and does
    // not credit the coins/VIP twice.
    final txId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'global_reward_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}'
        : idempotencyKey;
    final walletRef = _db.collection('wallets').doc(target.uid);
    final ledgerRef = _db.collection('walletLedger').doc(txId);
    final profileRef = _db.collection('users').doc(target.uid);
    final inventoryRef = profileRef.collection('inventory').doc(item.id);
    final notificationRef = _db
        .collection('notifications')
        .doc(target.uid)
        .collection('items')
        .doc(txId);
    await _db.runTransaction((transaction) async {
      final existingReward = await transaction.get(ledgerRef);
      if (existingReward.exists) {
        final data = existingReward.data() ?? const {};
        final moved = data['amountCoins'] is num
            ? (data['amountCoins'] as num).toInt()
            : int.tryParse('${data['amountCoins']}') ?? 0;
        if (moved != package.coins || data['uid'] != target.uid) {
          throw Exception(
            'This reward was already sent with different details. '
            'Please start a new send.',
          );
        }
        return;
      }
      final wallet = await transaction.get(walletRef);
      final profile = await transaction.get(profileRef);
      final inventory = await transaction.get(inventoryRef);
      if (!profile.exists) throw Exception('User ID not found.');
      if (wallet.exists) {
        final coins = (wallet.data()?['coins'] as num?)?.toInt() ?? 0;
        transaction.update(walletRef, {
          'coins': coins + package.coins,
          'lastTransactionId': txId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Fresh ID that never opened its wallet: create it with
        // the welcome balance plus the package coins, mirroring
        // the stored profile identity exactly as the rules
        // compare it, so the package lands in one send.
        final stored = profile.data() ?? const <String, dynamic>{};
        transaction.set(walletRef, {
          'uid': target.uid,
          'nickname': stored['nickname'] is String
              ? (stored['nickname'] as String).length > 80
                    ? (stored['nickname'] as String).substring(0, 80)
                    : stored['nickname']
              : '',
          'country': stored['country'] is String
              ? (stored['country'] as String).length > 40
                    ? (stored['country'] as String).substring(0, 40)
                    : stored['country']
              : '',
          'level': stored['level'] is int
              ? (stored['level'] as int).clamp(0, 100)
              : 1,
          'coins': 100000 + package.coins,
          'beans': 0,
          'totalGiftSent': 0,
          'totalGiftReceived': 0,
          'lastDailyCheckInDate': '',
          'lastTransactionId': txId,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(ledgerRef, {
        'uid': target.uid,
        'type': 'manager_grant',
        'label':
            'Reward package: ${package.coins} coins + '
            'VIP ${package.vipTier} (${package.durationLabel})',
        'amountCoins': package.coins,
        'amountBeans': 0,
        'relatedId': txId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      final existingExpiry = inventory.data()?['expiresAt'];
      final newExpiry = package.days <= 0
          ? null
          : Timestamp.fromDate(
              DateTime.now().add(Duration(days: package.days)),
            );
      final keepExisting =
          inventory.exists &&
          (existingExpiry == null ||
              (existingExpiry is Timestamp &&
                  newExpiry != null &&
                  existingExpiry.toDate().isAfter(newExpiry.toDate())));
      transaction.set(inventoryRef, {
        'itemId': item.id,
        'name': item.name,
        'category': item.category,
        'price': item.price,
        'perDay': item.perDay,
        'lastTransactionId': txId,
        'acquiredAt': FieldValue.serverTimestamp(),
        'expiresAt': keepExisting ? existingExpiry : newExpiry,
        'grantedBy': manager.uid,
        'grantSource': 'global_reward_package',
      }, SetOptions(merge: true));
      final currentTier = (profile.data()?['vipTier'] as num?)?.toInt() ?? 0;
      transaction.update(profileRef, {
        'vipTier': currentTier > package.vipTier
            ? currentTier
            : package.vipTier,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      if (target.uid != manager.uid) {
        transaction.set(notificationRef, {
          'recipientUid': target.uid,
          'actorUid': manager.uid,
          'actorName': manager.nickname.trim().isEmpty
              ? 'Global Manager'
              : (manager.nickname.trim().length > 40
                    ? manager.nickname.trim().substring(0, 40)
                    : manager.nickname.trim()),
          'type': 'reward_package',
          'title': 'Reward package received',
          'body':
              '${package.name} received: ${package.coins} coins + '
              'VIP ${package.vipTier} (${package.durationLabel}) '
              'added to your ID.',
          'relatedId': txId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
    return '${package.name} sent to ${target.nickname}: '
        '${package.coins} coins + VIP ${package.vipTier} '
        '(${package.durationLabel}).';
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

  /// Load a Coin Seller's separate selling wallet. This is the
  /// stock a Coin Seller sells/transfers from; it never touches
  /// the seller's personal wallet balance.
  Future<void> loadCoinSellerWallet({
    required AdminUser manager,
    required UserProfile target,
    required int amount,
    String? idempotencyKey,
  }) async {
    _requireGlobal(manager, 'load a Coin Seller wallet');
    _scope(manager, target);
    if (amount < 1 || amount > 100000000) {
      throw Exception('Coins must be between 1 and 100,000,000.');
    }
    final txId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'coin_seller_load_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}'
        : idempotencyKey;
    final profileRef = _db.collection('users').doc(target.uid);
    final walletRef = _db.collection('coinSellerWallets').doc(target.uid);
    final ledgerRef = _db.collection('coinSellerWalletLedger').doc(txId);
    final notificationRef = _db
        .collection('notifications')
        .doc(target.uid)
        .collection('items')
        .doc(txId);
    await _db.runTransaction((transaction) async {
      final existingLoad = await transaction.get(ledgerRef);
      if (existingLoad.exists) {
        final data = existingLoad.data() ?? const {};
        final moved = data['amountCoins'] is num
            ? (data['amountCoins'] as num).toInt()
            : int.tryParse('${data['amountCoins']}') ?? 0;
        if (moved != amount || data['uid'] != target.uid) {
          throw Exception(
            'This load was already completed with different details. '
            'Please start a new load.',
          );
        }
        return;
      }
      final profile = await transaction.get(profileRef);
      final wallet = await transaction.get(walletRef);
      if (!profile.exists) throw Exception('User ID not found.');
      // Loading the seller wallet also opens the portal: without
      // the Coin Seller tag the Me row never shows and the loaded
      // coins are stranded.
      final storedTags = profile.data()?['tags'];
      final tags = storedTags is List
          ? storedTags.map((t) => '$t').toList()
          : <String>[];
      final lower = tags.map((t) => t.trim().toLowerCase()).toSet();
      if (!lower.contains('coin seller') &&
          !lower.contains('coin seller vip')) {
        transaction.update(profileRef, {
          'tags': cleanTags([...tags, 'Coin Seller']),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      int num_(String key) {
        final value = wallet.data()?[key];
        if (value is num) return value.toInt();
        return int.tryParse('$value') ?? 0;
      }

      final data = {
        'uid': target.uid,
        'coins': num_('coins') + amount,
        'totalLoaded': num_('totalLoaded') + amount,
        'totalSold': num_('totalSold'),
        'lastTransactionId': txId,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (wallet.exists) {
        transaction.update(walletRef, data);
      } else {
        transaction.set(walletRef, {
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(ledgerRef, {
        'uid': target.uid,
        'type': 'manager_load',
        'label': 'Coin Seller wallet loaded by Global Manager',
        'amountCoins': amount,
        'relatedId': txId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (target.uid != manager.uid) {
        transaction.set(notificationRef, {
          'recipientUid': target.uid,
          'actorUid': manager.uid,
          'actorName': manager.nickname.trim().isEmpty
              ? 'Global Manager'
              : (manager.nickname.trim().length > 40
                    ? manager.nickname.trim().substring(0, 40)
                    : manager.nickname.trim()),
          'type': 'coin_seller_load',
          'title': 'Coin Seller wallet loaded',
          'body':
              '$amount coins were added to your Coin Seller wallet. '
              'Your Coin Seller portal is open in the Me menu.',
          'relatedId': txId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  /// Exact recharge rate from the final policy sheet.
  static const int rechargeCoinsPerDollar = 60000;

  /// Abuse guard only: one Send can load at most 100,000,000
  /// coins (the existing Coin Seller wallet cap) at 60,000/$1.
  static const int rechargeMaxDollars = 1666;

  static const List<int> rechargeQuickDollars = [
    10,
    50,
    100,
    150,
    300,
    500,
    1000,
  ];

  static int rechargeCoinsForDollars(int dollars) =>
      dollars * rechargeCoinsPerDollar;

  /// Recharge / Send from the Global Manager Panel: the searched
  /// ID gets the Coin Seller portal (Coin Seller tag, so the Me
  /// menu shows the Coin Seller Panel row) and dollars x 60,000
  /// coins in the separate Coin Seller wallet, in one
  /// transaction. The personal wallet is never touched. An ID
  /// that is already a Coin Seller keeps its portal and only the
  /// coins are added. No payment is taken in the app; this is
  /// the Global Manager's manual send after payment is confirmed
  /// outside the app. Global Manager only.
  Future<({int coins, bool portalOpened})> rechargeCoinSellerPortal({
    required AdminUser manager,
    required UserProfile target,
    required int dollars,
    String? idempotencyKey,
  }) async {
    _requireGlobal(manager, 'send a Coin Seller recharge');
    _scope(manager, target);
    if (dollars < 1 || dollars > rechargeMaxDollars) {
      throw Exception(
        'Recharge must be between \$1 and \$$rechargeMaxDollars.',
      );
    }
    var coins = rechargeCoinsForDollars(dollars);
    final txId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'coin_seller_recharge_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}'
        : idempotencyKey;
    final profileRef = _db.collection('users').doc(target.uid);
    final walletRef = _db.collection('coinSellerWallets').doc(target.uid);
    final ledgerRef = _db.collection('coinSellerWalletLedger').doc(txId);
    final notificationRef = _db
        .collection('notifications')
        .doc(target.uid)
        .collection('items')
        .doc(txId);
    var portalOpened = false;
    await _db.runTransaction((transaction) async {
      // Live Owner rate (default 60,000), ek hi rate sab jagah.
      final settingsSnap = await transaction.get(
        _db.collection('commissionSettings').doc('global'),
      );
      coins =
          dollars *
          CommissionSettings.fromMap(settingsSnap.data()).coinsPerDollar;
      final existingRecharge = await transaction.get(ledgerRef);
      if (existingRecharge.exists) {
        final data = existingRecharge.data() ?? const {};
        final moved = data['amountCoins'] is num
            ? (data['amountCoins'] as num).toInt()
            : int.tryParse('${data['amountCoins']}') ?? 0;
        if (moved != coins || data['uid'] != target.uid) {
          throw Exception(
            'This recharge was already completed with different '
            'details. Please start a new recharge.',
          );
        }
        return;
      }
      // Sequential reads: parallel transaction.get calls can race
      // on the platform channel and abort the whole send.
      final profile = await transaction.get(profileRef);
      final wallet = await transaction.get(walletRef);
      if (!profile.exists) throw Exception('User ID not found.');
      final storedTags = profile.data()?['tags'];
      final tags = storedTags is List
          ? storedTags.map((t) => '$t').toList()
          : <String>[];
      final lower = tags.map((t) => t.trim().toLowerCase()).toSet();
      portalOpened =
          !lower.contains('coin seller') && !lower.contains('coin seller vip');
      if (portalOpened) {
        transaction.update(profileRef, {
          'tags': cleanTags([...tags, 'Coin Seller']),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      int num_(String key) {
        final value = wallet.data()?[key];
        if (value is num) return value.toInt();
        return int.tryParse('$value') ?? 0;
      }

      final data = {
        'uid': target.uid,
        'coins': num_('coins') + coins,
        'totalLoaded': num_('totalLoaded') + coins,
        'totalSold': num_('totalSold'),
        'lastTransactionId': txId,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (wallet.exists) {
        transaction.update(walletRef, data);
      } else {
        transaction.set(walletRef, {
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(ledgerRef, {
        'uid': target.uid,
        'type': 'manager_recharge',
        'label': 'Recharge \$$dollars by Global Manager',
        'amountCoins': coins,
        'relatedId': txId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (target.uid != manager.uid) {
        transaction.set(notificationRef, {
          'recipientUid': target.uid,
          'actorUid': manager.uid,
          'actorName': manager.nickname.trim().isEmpty
              ? 'Global Manager'
              : (manager.nickname.trim().length > 40
                    ? manager.nickname.trim().substring(0, 40)
                    : manager.nickname.trim()),
          'type': 'coin_seller_recharge',
          'title': 'Coin Seller recharge received',
          'body':
              '\$$dollars recharge: $coins coins added to your Coin Seller wallet. Your Coin Seller portal is open in the Me menu.',
          'relatedId': txId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
    return (coins: coins, portalOpened: portalOpened);
  }

  /// Give or remove the Coin Reseller tag (Global Manager
  /// only). The tag opens the Coin Reseller Panel in that
  /// ID's Me menu and shows on profile, chat and room;
  /// removing it closes the panel again. The separate
  /// reseller wallet balance is kept, so re-granting the tag
  /// restores the same wallet.
  Future<String> setCoinResellerTag({
    required AdminUser manager,
    required UserProfile target,
    required bool grant,
  }) async {
    _requireGlobal(manager, 'grant or remove the Coin Reseller tag');
    _scope(manager, target);
    final profileRef = _db.collection('users').doc(target.uid);
    await _db.runTransaction((transaction) async {
      final profile = await transaction.get(profileRef);
      if (!profile.exists) throw Exception('User ID not found.');
      final storedTags = profile.data()?['tags'];
      final tags = storedTags is List
          ? storedTags.map((t) => '$t').toList()
          : <String>[];
      final next = grant
          ? cleanTags([...tags, 'Coin Reseller'])
          : cleanTags(
              tags.where((t) => t.trim().toLowerCase() != 'coin reseller').toList(),
            );
      transaction.update(profileRef, {
        'tags': next,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
    return grant
        ? 'Coin Reseller tag given to ${target.nickname}. '
              'The Coin Reseller Panel is now open in their Me menu.'
        : 'Coin Reseller tag removed from ${target.nickname}. '
              'Their Coin Reseller Panel is closed.';
  }

  /// Load a Coin Reseller's separate selling wallet (Global
  /// Manager only). Loading also gives the Coin Reseller tag
  /// if it is missing, so the loaded coins are never stranded
  /// without a panel. The personal wallet is never touched.
  Future<void> loadCoinResellerWallet({
    required AdminUser manager,
    required UserProfile target,
    required int amount,
    String? idempotencyKey,
  }) async {
    _requireGlobal(manager, 'load a Coin Reseller wallet');
    _scope(manager, target);
    if (amount < 1 || amount > 100000000) {
      throw Exception('Coins must be between 1 and 100,000,000.');
    }
    final txId = (idempotencyKey == null || idempotencyKey.isEmpty)
        ? 'coin_reseller_load_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}'
        : idempotencyKey;
    final profileRef = _db.collection('users').doc(target.uid);
    final walletRef = _db.collection('coinResellerWallets').doc(target.uid);
    final ledgerRef = _db.collection('coinResellerWalletLedger').doc(txId);
    final notificationRef = _db
        .collection('notifications')
        .doc(target.uid)
        .collection('items')
        .doc(txId);
    await _db.runTransaction((transaction) async {
      final existingLoad = await transaction.get(ledgerRef);
      if (existingLoad.exists) {
        final data = existingLoad.data() ?? const {};
        final moved = data['amountCoins'] is num
            ? (data['amountCoins'] as num).toInt()
            : int.tryParse('${data['amountCoins']}') ?? 0;
        if (moved != amount || data['uid'] != target.uid) {
          throw Exception(
            'This load was already completed with different details. '
            'Please start a new load.',
          );
        }
        return;
      }
      final profile = await transaction.get(profileRef);
      final wallet = await transaction.get(walletRef);
      if (!profile.exists) throw Exception('User ID not found.');
      final storedTags = profile.data()?['tags'];
      final tags = storedTags is List
          ? storedTags.map((t) => '$t').toList()
          : <String>[];
      if (!tags.any((t) => t.trim().toLowerCase() == 'coin reseller')) {
        transaction.update(profileRef, {
          'tags': cleanTags([...tags, 'Coin Reseller']),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      int num_(String key) {
        final value = wallet.data()?[key];
        if (value is num) return value.toInt();
        return int.tryParse('$value') ?? 0;
      }

      final data = {
        'uid': target.uid,
        'coins': num_('coins') + amount,
        'totalLoaded': num_('totalLoaded') + amount,
        'totalSold': num_('totalSold'),
        'lastTransactionId': txId,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (wallet.exists) {
        transaction.update(walletRef, data);
      } else {
        transaction.set(walletRef, {
          ...data,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(ledgerRef, {
        'uid': target.uid,
        'type': 'manager_load',
        'label': 'Coin Reseller wallet loaded by Global Manager',
        'amountCoins': amount,
        'relatedId': txId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (target.uid != manager.uid) {
        transaction.set(notificationRef, {
          'recipientUid': target.uid,
          'actorUid': manager.uid,
          'actorName': manager.nickname.trim().isEmpty
              ? 'Global Manager'
              : (manager.nickname.trim().length > 40
                    ? manager.nickname.trim().substring(0, 40)
                    : manager.nickname.trim()),
          'type': 'coin_reseller_load',
          'title': 'Coin Reseller wallet loaded',
          'body':
              '$amount coins were added to your Coin Reseller wallet. '
              'Your Coin Reseller Panel is open in the Me menu.',
          'relatedId': txId,
          'read': false,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  /// Lifetime Exp total that puts an ID exactly on [level].
  /// Level 0 clears the Exp back to zero, so the Global Manager
  /// can move any ID up or down. Every level surface (profile,
  /// Me, seat card, room chat, Fans) reads the wallet totals
  /// through a live stream, so writing the totals is what makes
  /// the assigned badge show on the ID in real time, and later
  /// gifts keep adding Exp on top of the assigned level.
  static int expForAssignedLevel(
    AppConfig config, {
    required bool receiving,
    required int level,
  }) {
    if (level <= 0) return 0;
    return config.levelThreshold(receiving: receiving, level: level);
  }

  /// Assign any Sending (LV) and Receiving (heart) level, 0-70,
  /// to any ID. Global Manager only.
  Future<void> assignLevels({
    required AdminUser manager,
    required UserProfile target,
    required int sendingLevel,
    required int receivingLevel,
    required AppConfig config,
  }) async {
    _requireGlobal(manager, 'assign levels');
    _scope(manager, target);
    if (sendingLevel < 0 ||
        sendingLevel > AppConfig.maxLevel ||
        receivingLevel < 0 ||
        receivingLevel > AppConfig.maxLevel) {
      throw Exception('Level must be between 0 and ${AppConfig.maxLevel}.');
    }
    final sentTotal = expForAssignedLevel(
      config,
      receiving: false,
      level: sendingLevel,
    );
    final receivedTotal = expForAssignedLevel(
      config,
      receiving: true,
      level: receivingLevel,
    );
    final txId =
        'manager_level_${manager.uid}_${DateTime.now().millisecondsSinceEpoch}';
    final walletRef = _db.collection('wallets').doc(target.uid);
    final profileRef = _db.collection('users').doc(target.uid);
    final ledgerRef = _db.collection('walletLedger').doc(txId);
    await _db.runTransaction((transaction) async {
      final wallet = await transaction.get(walletRef);
      final profile = await transaction.get(profileRef);
      if (!profile.exists) throw Exception('User ID not found.');
      if (wallet.exists) {
        transaction.update(walletRef, {
          'totalGiftSent': sentTotal,
          'totalGiftReceived': receivedTotal,
          'lastTransactionId': txId,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Fresh ID that never opened its wallet: create it with
        // the welcome balance and the assigned Exp, mirroring the
        // stored profile identity exactly as the rules compare it.
        final stored = profile.data() ?? const <String, dynamic>{};
        transaction.set(walletRef, {
          'uid': target.uid,
          // Clamp legacy profile values to what the wallet rules
          // accept, so a fresh ID assign never fails on them.
          'nickname': stored['nickname'] is String
              ? (stored['nickname'] as String).length > 80
                    ? (stored['nickname'] as String).substring(0, 80)
                    : stored['nickname']
              : '',
          'country': stored['country'] is String
              ? (stored['country'] as String).length > 40
                    ? (stored['country'] as String).substring(0, 40)
                    : stored['country']
              : '',
          'level': stored['level'] is int
              ? (stored['level'] as int).clamp(0, 100)
              : 1,
          'coins': 100000,
          'beans': 0,
          'totalGiftSent': sentTotal,
          'totalGiftReceived': receivedTotal,
          'lastDailyCheckInDate': '',
          'lastTransactionId': txId,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      transaction.set(ledgerRef, {
        'uid': target.uid,
        'type': 'manager_level',
        'label':
            'Level assigned by Global Manager: '
            'Sending LV$sendingLevel, Receiving LV$receivingLevel',
        'amountCoins': 0,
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
    if (target.uid == manager.uid && role != 'host' && role != 'cohost') {
      throw Exception(
        'Your own panel access cannot be changed from here. '
        'Please ask another Global Manager to change it.',
      );
    }
    switch (role) {
      case 'owner':
        await grantRole(
          manager: manager,
          target: target,
          role: 'globalmanager',
          country: '',
        );
        // Owner is Global Manager plus the Owner tag; the grant
        // alone only applied the Global Manager tag.
        final refreshed = await findUser(target.uid) ?? target;
        await setTags(
          manager: manager,
          target: refreshed,
          tags: cleanTags([...refreshed.tags, 'Owner']),
          agencyId: refreshed.agencyId,
          bdId: refreshed.bdId,
        );
        // Owner tag and Owner frame together, like every other
        // role bundle; the Global Manager frame alone left the
        // Owner ID looking like a plain Global Manager.
        final ownerTarget = await findUser(target.uid) ?? refreshed;
        await grantItem(
          manager: manager,
          target: ownerTarget,
          item: EconomyCatalog.storeItems.firstWhere(
            (item) => item.id == 'owner-frame',
          ),
          equip: true,
        );
        return '${target.nickname} is now Owner (Global Manager).';
      case 'superadmin':
        await grantRole(
          manager: manager,
          target: target,
          role: 'superadmin',
          country: '',
        );
        return '${target.nickname} is now Super Admin. '
            'The Super Admin panel, tag and frame are applied.';
      case 'globalmanager':
        await grantRole(
          manager: manager,
          target: target,
          role: 'globalmanager',
          country: '',
        );
        return '${target.nickname} is now Global Manager. '
            'The Global Manager tag and panel are applied.';
      case 'manager':
        await grantRole(
          manager: manager,
          target: target,
          role: 'manager',
          country: '',
        );
        return '${target.nickname} is now Manager. '
            'The Manager tag and Manager Panel are applied.';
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
        if (!manager.isGlobalManager) {
          throw Exception(
            'Only the Global Manager can remove a role completely. '
            'Please contact the Global Manager.',
          );
        }
        // Remove the role doc first (it also removes its tag and
        // role frame), then every remaining panel/hierarchy tag,
        // so no tag is left behind to reopen a panel. Coin Seller,
        // Official and Assistant tags are not roles and stay.
        if ((await _adminRoleOf(target.uid)).isNotEmpty) {
          await revokeRole(
            manager: manager,
            targetUid: target.uid,
            targetNickname: target.nickname,
          );
        }
        final refreshed = await findUser(target.uid) ?? target;
        const roleTagNames = {
          'owner',
          'global manager',
          'manager',
          'super admin',
          'admin',
          'bd',
          'agency',
          'cs',
          'cs leader',
          'moderator',
          'host',
          'co-host',
        };
        await setTags(
          manager: manager,
          target: refreshed,
          tags: refreshed.tags
              .where((t) => !roleTagNames.contains(t.trim().toLowerCase()))
              .toList(),
          agencyId: '',
          bdId: '',
        );
        final after = await findUser(target.uid) ?? refreshed;
        if (after.hierarchyRole.isNotEmpty) {
          await _db.collection('users').doc(target.uid).update({
            'hierarchyRole': '',
            'hierarchyParentUid': '',
            'hierarchyParentRole': '',
            'hostAgencyId': '',
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
        // Role frames go with the role, when the ID owns them.
        await _expireRoleFrames(manager, after, roleFrameIds.values);
        return 'The role/tag has been removed from ${target.nickname}.';
      default:
        throw Exception('Select a valid role.');
    }
  }

  Future<void> unban({
    required AdminUser manager,
    required UserProfile target,
  }) async {
    if (!manager.isGlobalManager && !manager.isPanelManager) {
      throw Exception('Only a Global Manager or Manager can unban an ID.');
    }
    await _requireNotProtectedTarget(manager, target, 'unban');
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
      throw Exception('This transfer could not be completed.');
    // Keep the profile tag in step with the assignment: removing
    // the host/agency/BD also removes its tag, transferring it
    // keeps (or restores) the tag.
    final tag = switch (field) {
      'hostAgencyId' => 'Host',
      'agencyId' => 'Agency',
      _ => 'BD',
    };
    final tags = value.trim().isEmpty
        ? target.tags
              .where((t) => t.trim().toLowerCase() != tag.toLowerCase())
              .toList()
        : cleanTags([...target.tags, tag]);
    await _db.collection('users').doc(target.uid).update({
      field: value.trim(),
      'tags': tags,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (value.trim().isEmpty) {
      // Removing the assignment also removes its role frame.
      final frameId = roleFrameForRemovedTag(tag);
      if (frameId != null) {
        final refreshed = await findUser(target.uid) ?? target;
        await _expireRoleFrames(manager, refreshed, [frameId]);
      }
    }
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

  /// Centers this actor created (adminUsers grantedBy == actor),
  /// limited to the roles this center may create.
  Stream<List<AdminUser>> createdCentersStream(AdminUser manager) async* {
    if (Firebase.apps.isEmpty) {
      yield const [];
      return;
    }
    final allowed = (await _allowedBundleRoles(
      manager,
    )).where((r) => r != 'host').toSet();
    yield* _db
        .collection('adminUsers')
        .where('grantedBy', isEqualTo: manager.uid)
        .limit(100)
        .snapshots()
        .map((snap) {
          final users = snap.docs
              .map((d) => AdminUser.fromMap(d.id, d.data()))
              .where((u) => allowed.contains(u.role))
              .toList();
          users.sort((a, b) => a.nickname.compareTo(b.nickname));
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
    if (!(await _isHierarchyActor(manager))) {
      throw Exception('This account cannot give center access.');
    }
    if (target.uid == manager.uid) {
      throw Exception('You cannot change your own center access.');
    }
    final cleanRole = AdminUser.normalizeRole(role);
    if (!manager.isGlobalManager) {
      // Hierarchy: Super Admin creates Admin/BD/Agency, Admin
      // Center creates BD/Agency, BD Center creates Agency. A
      // center may never change an equal or higher center.
      final allowed = (await _allowedBundleRoles(
        manager,
      )).where((r) => r != 'host').toSet();
      if (!allowed.contains(cleanRole)) {
        throw Exception('This center cannot give that access.');
      }
      final existingRole = await _adminRoleOf(target.uid);
      if (existingRole.isNotEmpty && !allowed.contains(existingRole)) {
        throw Exception('This center cannot change an equal or higher center.');
      }
      final targetTags = target.tags.map((t) => t.trim().toLowerCase()).toSet();
      final protectedTags = <String>{
        'owner',
        'global manager',
        'manager',
        if (!allowed.contains('superadmin')) 'super admin',
        if (!allowed.contains('admin')) 'admin',
        if (!allowed.contains('bd')) 'bd',
      };
      if (targetTags.intersection(protectedTags).isNotEmpty &&
          !targetTags.contains(
            hierarchyBundles[cleanRole]?.$1.toLowerCase() ?? '',
          )) {
        throw Exception('This center cannot change an equal or higher center.');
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
    // Always record the commission parent link with the role:
    // whoever created this center is who commission flows up to.
    // Every role also rewrites tags in the same batch: the new
    // role's tag is added and higher hierarchy tags are removed,
    // so granting Manager to an ID that wrongly carries the
    // Global Manager tag cleans it, and a downgrade to Super
    // Admin/Admin/BD/Agency never leaves a higher tag behind.
    batch.update(_db.collection('users').doc(target.uid), {
      'tags': tagsForRoleGrant(target.tags, cleanRole),
      'hierarchyRole': cleanRole,
      'hierarchyParentUid': manager.uid,
      'hierarchyParentRole': hierarchyActorRole(manager),
      'updatedAt': FieldValue.serverTimestamp(),
    });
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
    // A downgrade must not keep a higher role frame either:
    // expire and unequip every frame above the new role (Owner,
    // Global Manager, Super Admin, Admin, BD, Agency) when this
    // ID owns or wears it.
    await _expireRoleFrames(
      manager,
      target,
      roleFramesToRemoveOnGrant(cleanRole),
    );
    // Panel Access gives role + tag + frame together, the same
    // as the tag bundles: Super Admin, Admin, BD, Agency and
    // Global Manager frames are granted and equipped with the
    // access. Manager has no frame artwork, so nothing is
    // equipped for Manager and the Global Manager frame above
    // has already been taken off a downgraded ID.
    final roleFrameId = roleFrameIds[cleanRole];
    if (roleFrameId != null) {
      final refreshed = await findUser(target.uid) ?? target;
      final frame = EconomyCatalog.storeItems.firstWhere(
        (item) => item.id == roleFrameId,
      );
      await grantItem(
        manager: manager,
        target: refreshed,
        item: frame,
        equip: true,
        syncSuperAdmin: false,
      );
    }
  }

  Future<void> revokeRole({
    required AdminUser manager,
    required String targetUid,
    String targetNickname = '',
  }) async {
    if (!(await _isHierarchyActor(manager))) {
      throw Exception('This account cannot remove center access.');
    }
    if (targetUid == manager.uid) {
      throw Exception('You cannot remove your own center access.');
    }
    final existingRole = await _adminRoleOf(targetUid);
    if (!manager.isGlobalManager &&
        !(await _allowedBundleRoles(manager)).contains(existingRole)) {
      throw Exception(
        'This center can only remove access it is allowed to create.',
      );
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
    // Removing panel/center access also removes its profile tag
    // (and agency/BD code). Before, only Manager and Super Admin
    // tags were cleaned, so a removed Admin/BD/Agency/Global
    // Manager tag kept showing on the profile.
    final roleTag = roleTags[existingRole];
    final target = await findUser(targetUid);
    if (target != null && roleTag != null) {
      await setTags(
        manager: manager,
        target: target,
        // Removing Global Manager access also removes the Owner
        // tag: Owner is Global Manager plus that tag, and a
        // leftover Owner tag kept Owner power with no panel.
        tags: target.tags
            .where(
              (t) =>
                  t.trim().toLowerCase() != roleTag.toLowerCase() &&
                  !(existingRole == 'globalmanager' &&
                      t.trim().toLowerCase() == 'owner'),
            )
            .toList(),
        agencyId: existingRole == 'agency' ? '' : target.agencyId,
        bdId: existingRole == 'bd' ? '' : target.bdId,
        syncSuperAdmin: false,
        syncRoles: false,
      );
    }
    if (target != null && target.hierarchyRole == existingRole) {
      // The commission link for the removed role goes too, even
      // when the tag was already missing from the profile.
      try {
        await _db.collection('users').doc(targetUid).update({
          'hierarchyRole': '',
          'hierarchyParentUid': '',
          'hierarchyParentRole': '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (_) {
        // Access and tag are already removed.
      }
    }
    // Removing the panel also removes its role frame (Admin,
    // BD and Agency frames included, not only Global Manager
    // and Super Admin), so a removed center cannot keep
    // showing its frame on the profile. Removing Global
    // Manager also removes the Owner frame with the Owner tag.
    if (target != null) {
      final refreshed = await findUser(targetUid) ?? target;
      await _expireRoleFrames(manager, refreshed, [
        if (roleFrameIds[existingRole] != null) roleFrameIds[existingRole]!,
        if (existingRole == 'globalmanager') 'owner-frame',
      ]);
    }
  }

  /// Safe repair for old IDs created before parent links were
  /// recorded. Derives the parent from adminUsers.grantedBy,
  /// hostAgencyId, or the agency/BD code owner, and writes only
  /// hierarchy link fields. Tags, roles and access never change,
  /// so nobody is downgraded by a repair.
  Future<String> repairHierarchyLink({
    required AdminUser manager,
    required UserProfile target,
  }) async {
    if (!manager.isGlobalManager) {
      throw Exception('Only the Global Manager can repair hierarchy links.');
    }
    final adminSnap = await _db.collection('adminUsers').doc(target.uid).get();
    final adminData = adminSnap.data() ?? const <String, dynamic>{};
    final role = AdminUser.normalizeRole(
      adminData['role'] is String ? adminData['role'] as String : '',
    );
    final tags = target.tags.map((t) => t.trim().toLowerCase()).toSet();
    final hierarchyRole = role.isNotEmpty
        ? role
        : hierarchyTagRoles.entries
                  .where((e) => tags.contains(e.key))
                  .map((e) => e.value)
                  .firstOrNull ??
              '';
    var parentUid = '';
    final grantedBy = adminData['grantedBy'] is String
        ? adminData['grantedBy'] as String
        : '';
    if (grantedBy.isNotEmpty && grantedBy != target.uid) {
      parentUid = grantedBy;
    } else if (target.hostAgencyId.trim().isNotEmpty &&
        target.hostAgencyId.trim() != target.uid &&
        target.hostAgencyId.trim().length >= 20) {
      parentUid = target.hostAgencyId.trim();
    } else if (target.agencyId.trim().isNotEmpty && hierarchyRole == 'host') {
      final snap = await _db
          .collection('users')
          .where('agencyId', isEqualTo: target.agencyId.trim())
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) parentUid = snap.docs.first.id;
    }
    if (parentUid.isEmpty) {
      throw Exception(
        'No parent link found for ${target.nickname}. Grant the role '
        'again from the parent panel, or the share will stay in the '
        'Owner pool with the reason in history.',
      );
    }
    final parent = await findUser(parentUid);
    final parentAdminSnap = await _db
        .collection('adminUsers')
        .doc(parentUid)
        .get();
    final parentRoleRaw = parentAdminSnap.data()?['role'];
    var parentRole = AdminUser.normalizeRole(
      parentRoleRaw is String ? parentRoleRaw : '',
    );
    if (parentRole.isEmpty && parent != null) {
      final parentTags = parent.tags.map((t) => t.trim().toLowerCase()).toSet();
      parentRole =
          hierarchyTagRoles.entries
              .where((e) => parentTags.contains(e.key))
              .map((e) => e.value)
              .firstOrNull ??
          '';
    }
    await _db.collection('users').doc(target.uid).update({
      'hierarchyRole': hierarchyRole,
      'hierarchyParentUid': parentUid,
      'hierarchyParentRole': parentRole,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return 'Hierarchy link repaired for ${target.nickname}: '
        'parent ${parent?.nickname ?? parentUid}'
        '${parentRole.isEmpty ? '' : ' ($parentRole)'}. '
        'Access was not changed.';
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
        throw Exception('The room name must be between 3 and 60 characters.');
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
