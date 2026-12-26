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
  test('Manager reward packages coins VIP duration within limits', () {
    final packages = ManagerService.rewardPackages;
    expect(packages.length, 6);
    for (final package in packages) {
      expect(package.coins, inInclusiveRange(1, 10000000));
      expect(package.vipTier, inInclusiveRange(1, 6));
      expect(package.days, greaterThan(0));
      expect(package.durationLabel, '${package.days} days');
    }
    expect(packages.first.coins, 100000);
    expect(packages.last.vipTier, 6);
    final screen = File(
      'lib/views/admin/manager_role_panel_screen.dart',
    ).readAsStringSync();
    expect(screen, contains('Reward Packages — Coins + VIP'));
    expect(screen, contains('sendRewardPackage'));
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains('Future<String> sendRewardPackage'));
    expect(service, contains('runTransaction'));
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains(
        "nd().type == 'manager_grant'\n&& (isGlobalManager() || isPanelManager())",
      ),
    );
  });
}
