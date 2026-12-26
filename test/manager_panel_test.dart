import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/models/store_item.dart';
import 'package:zomeo/services/manager_service.dart';

StoreItem item(String id, String category) => StoreItem(
  id: id,
  name: id,
  price: 0,
  category: category,
  icon: EconomyCatalog.vipItem(1).icon,
  colors: EconomyCatalog.vipItem(1).colors,
  perDay: false,
);

void main() {
  test('Manager creates Super Admin Admin BD Agency only', () {
    expect(ManagerService.bundleRolesForActorRole('manager'), {
      'superadmin',
      'admin',
      'bd',
      'agency',
    });
    expect(ManagerService.managerBundles.keys, [
      'superadmin',
      'admin',
      'bd',
      'agency',
    ]);
    expect(AdminUser.managerRoles, contains('manager'));
    expect(AdminUser.isGlobalRole('manager'), isTrue);
  });

  test('Manager grants VIP 1-6 and frames, no VIP 7-8 or SVIP', () {
    for (var tier = 1; tier <= 6; tier++) {
      expect(
        ManagerService.managerCanGrantItem(EconomyCatalog.vipItem(tier)),
        isTrue,
      );
    }
    for (final tier in [7, 8]) {
      expect(
        ManagerService.managerCanGrantItem(EconomyCatalog.vipItem(tier)),
        isFalse,
      );
    }
    expect(
      ManagerService.managerCanGrantItem(EconomyCatalog.svipItem(1)),
      isFalse,
    );
    expect(
      ManagerService.managerCanGrantItem(item('super-admin-frame', 'Frame')),
      isTrue,
    );
    for (final frame in EconomyCatalog.storeItemsFor('Frame')) {
      expect(ManagerService.managerCanGrantItem(frame), isTrue);
    }
  });

  test('Manager and Global panels show ID ban unban', () {
    final manager = File(
      'lib/views/admin/manager_role_panel_screen.dart',
    ).readAsStringSync();
    final global = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(manager, contains('Manager Panel'));
    expect(manager, contains('VIP 1 to VIP 6'));
    expect(manager, contains('ID Ban / Unban'));
    expect(manager, contains('Ban Permanent'));
    expect(manager, contains('Unban ID'));
    expect(global, contains('ID Ban / Unban'));
    expect(me, contains("'Manager Panel'"));
    expect(rules, contains('function isPanelManager()'));
    expect(rules, contains("'vip-6'"));
  });
  test('Reward packages are Global Manager only, exact packages', () {
    final packages = ManagerService.rewardPackages;
    expect(packages.map((p) => (p.name, p.coins, p.vipTier, p.days)).toList(), [
      ('Starter Reward', 100000, 1, 7),
      ('Silver Reward', 250000, 2, 30),
      ('Gold Reward', 500000, 3, 30),
      ('Royal Reward', 1000000, 4, 30),
      ('Crown Reward', 2500000, 5, 90),
      ('Legend Reward', 5000000, 6, 90),
    ]);
    const global = AdminUser(uid: 'g', role: 'globalmanager');
    const manager = AdminUser(uid: 'm', role: 'manager');
    const superAdmin = AdminUser(uid: 's', role: 'superadmin');
    expect(ManagerService.canSendRewardPackage(global), isTrue);
    expect(ManagerService.canSendRewardPackage(manager), isFalse);
    expect(ManagerService.canSendRewardPackage(superAdmin), isFalse);
    expect(ManagerService.isRewardPackage(packages.first), isTrue);
    expect(
      ManagerService.isRewardPackage(
        const RewardPackage(
          name: 'Starter Reward',
          coins: 100001,
          vipTier: 1,
          days: 7,
        ),
      ),
      isFalse,
    );
    // Manager Panel: no reward card or send flow at all, but the
    // normal hierarchy powers and VIP 1 to VIP 6 grant remain.
    final managerScreen = File(
      'lib/views/admin/manager_role_panel_screen.dart',
    ).readAsStringSync();
    expect(managerScreen, isNot(contains('Reward Packages')));
    expect(managerScreen, isNot(contains('sendRewardPackage')));
    expect(managerScreen, isNot(contains('rewardPackages')));
    expect(managerScreen, contains('VIP 1 to VIP 6'));
    expect(managerScreen, contains('grantTier'));
    expect(managerScreen, contains('managerBundles'));
    expect(managerScreen, contains('ID Ban / Unban'));
    // Global Manager Panel: reward card is separate from the
    // Coin Seller recharge card and only shown to Global.
    final globalScreen = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(globalScreen, contains('Reward Packages — Coins + VIP'));
    expect(
      globalScreen,
      contains('if (manager.isGlobalManager) _rewardPackagesCard(manager)'),
    );
    expect(globalScreen, contains('Recharge / Send — Coin Seller Portal'));
    expect(globalScreen, contains('sendRewardPackage'));
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    final sendStart = service.indexOf('Future<String> sendRewardPackage');
    final sendEnd = service.indexOf('Future<void> grantFreeCoins', sendStart);
    final send = service.substring(sendStart, sendEnd);
    expect(send, contains("_requireGlobal(manager, 'send reward packages')"));
    expect(send, isNot(contains('isPanelManager')));
    expect(send, contains('runTransaction'));
    expect(send, contains("'type': 'manager_grant'"));
    expect(send, contains("'type': 'reward_package'"));
    expect(send, contains("'grantSource': 'global_reward_package'"));
    // Rules: package coins/ledger/notification are Global only,
    // while Manager normal VIP 1-6 inventory/profile stays.
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains("nd().type == 'manager_grant'\n&& isGlobalManager()"),
    );
    expect(
      rules,
      isNot(
        contains(
          "nd().type == 'manager_grant'\n&& (isGlobalManager() || isPanelManager())",
        ),
      ),
    );
    expect(
      rules,
      contains(
        "allow update: if isGlobalManager()\n&& ak().hasOnly(['coins','lastTransactionId','updatedAt'])",
      ),
    );
    expect(rules, contains("'reward_package'"));
    expect(
      rules,
      contains("itemId in ['vip-1','vip-2','vip-3','vip-4','vip-5','vip-6']"),
    );
  });
}
