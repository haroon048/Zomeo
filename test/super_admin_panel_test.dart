import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/models/store_item.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/manager_service.dart';
import 'package:zomeo/views/admin/super_admin_panel_screen.dart';

void main() {
  test('super admin tag alone shows panel row and grant repairs role', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(state, contains('hasSuperAdminTag'));
    expect(state, contains('hasSuperAdminPanelAccess || hasSuperAdminTag'));
    expect(manager, contains('Repair older grants too'));
  });

  test('super admin is a limited role, not the global manager', () {
    const sa = AdminUser(uid: 'sa', role: 'superadmin', global: true);
    const gm = AdminUser(uid: 'gm', role: 'globalmanager', global: true);
    expect(sa.isSuperAdmin, isTrue);
    expect(sa.isGlobalManager, isFalse);
    expect(sa.canManageCountry('AE'), isTrue);
    expect(gm.isGlobalManager, isTrue);
    expect(gm.isSuperAdmin, isFalse);
  });

  test(
    'super admin may only send bundles, regular frames, VIP 1-5 no VIP 6-8/SVIP',
    () {
      StoreItem item(String id) =>
          EconomyCatalog.storeItems.firstWhere((i) => i.id == id);
      for (final id in [
        'admin-frame',
        'agency-frame',
        'bd-frame',
        'joker-frame',
        'black-gold-royal-frame',
      ]) {
        expect(
          ManagerService.superAdminCanGrantItem(item(id)),
          isTrue,
          reason: id,
        );
      }
      for (var tier = 1; tier <= 5; tier++) {
        expect(
          ManagerService.superAdminCanGrantItem(EconomyCatalog.vipItem(tier)),
          isTrue,
          reason: 'VIP $tier',
        );
      }
      for (var tier = 6; tier <= 8; tier++) {
        expect(
          ManagerService.superAdminCanGrantItem(EconomyCatalog.vipItem(tier)),
          isFalse,
          reason: 'VIP $tier',
        );
      }
      for (var tier = 1; tier <= 5; tier++) {
        expect(
          ManagerService.superAdminCanGrantItem(EconomyCatalog.svipItem(tier)),
          isFalse,
        );
      }
      for (final id in [
        'host-frame',
        'super-admin-frame',
        'global-manager-frame',
        'owner-frame',
        'official-frame',
        'cs-frame',
      ]) {
        expect(
          ManagerService.superAdminCanGrantItem(item(id)),
          isFalse,
          reason: id,
        );
      }
      expect(ManagerService.superAdminBundles.keys, [
        'admin',
        'agency',
        'bd',
      ]);
      expect(ManagerService.hierarchyBundles.keys, [
        'superadmin',
        'admin',
        'bd',
        'agency',
        'host',
      ]);
    },
  );

  test('rules limit the super admin panel powers', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('function z27()'));
    expect(
      rules,
      contains(
        "function z26(){return(z25()&&z24().get('role','')is string&&"
        "z24().get('role','').lower().matches('^global[ _]?manager\$'))||"
        "(z19('Global Manager')&&!z19('Manager'));}",
      ),
    );
    expect(
      rules,
      contains(
        "(!z27()||y in z34()||"
        "y in['vip-1','vip-2','vip-3','vip-4','vip-5'])",
      ),
    );
    expect(rules, isNot(contains("'vip-5',\n              'vip-6'")));
    expect(
      rules,
      contains("nd().role in['superadmin','admin','agency','bd']"),
    );
    expect(rules, contains("function z34(){return['admin-frame','agency-frame','bd-frame',"));
    expect(rules, isNot(contains(".hasOnly(['Admin','Agency','BD','Host'])")));
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains("'super-admin-frame'"));
    expect(service, contains('setRoleBundle'));
  });

  testWidgets(
    'super admin panel shows Admin Agency BD, no Host, VIP 1-5 only',
    (tester) async {
      final state = AppState();
      addTearDown(state.dispose);
      state.adminUser = const AdminUser(
        uid: 'sa',
        role: 'superadmin',
        global: true,
      );
      tester.view.physicalSize = const Size(450, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: state,
          child: const MaterialApp(home: SuperAdminPanelScreen()),
        ),
      );
      await tester.pump();
      expect(find.text('Super Admin Panel'), findsOneWidget);
      expect(
        find.text('Admin / Agency / BD — Tag + Frame'),
        findsOneWidget,
      );
      expect(find.text('Admin tag + Admin frame'), findsOneWidget);
      expect(find.text('Agency tag + Agency frame'), findsOneWidget);
      expect(find.text('BD tag + BD frame'), findsOneWidget);
      expect(find.text('Host tag + Host frame'), findsNothing);
      expect(find.text('Frames'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('VIP 1 to VIP 5'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      for (var tier = 1; tier <= 5; tier++) {
        expect(find.text('VIP $tier'), findsWidgets);
      }
      for (var tier = 6; tier <= 8; tier++) {
        expect(find.text('VIP $tier'), findsNothing);
      }
      expect(find.textContaining('SVIP is not available'), findsOneWidget);
    },
  );

  test('global manager keeps manager and admin panels with SA tag', () {
    AppState stateFor(String role, {List<String> tags = const []}) {
      final state = AppState();
      addTearDown(state.dispose);
      state.adminUser = AdminUser(uid: 'u', role: role, global: true);
      state.myProfile = UserProfile(
        uid: 'u',
        email: '',
        nickname: 'U',
        gender: '',
        country: '',
        level: 1,
        bio: '',
        isAnonymous: false,
        tags: tags,
      );
      return state;
    }

    // Haroon's case: Global Manager role + Super Admin tag on the
    // profile. All three panels must show.
    final gm = stateFor('globalmanager', tags: ['Super Admin']);
    expect(gm.isSuperAdmin, isTrue);
    expect(gm.isPureSuperAdmin, isFalse);
    expect(gm.canSeeManagerPanel, isTrue);
    expect(gm.canSeeAdminPanel, isTrue);

    // Pure Super Admin: only the Super Admin panel.
    final sa = stateFor('superadmin', tags: ['Super Admin']);
    expect(sa.isPureSuperAdmin, isTrue);
    expect(sa.canSeeManagerPanel, isFalse);
    expect(sa.canSeeAdminPanel, isFalse);

    // Plain Admin gets the Admin Center, not the Manager panel.
    final admin = stateFor('admin');
    expect(admin.canSeeManagerPanel, isFalse);
    expect(admin.canSeeAdminPanel, isTrue);
    expect(admin.canSeeAdminCenter, isTrue);

    // Haroon's case: Global Manager tag on the profile but the
    // adminUsers role doc missing/overwritten. The Global Manager
    // Panel must still show and open as Global Manager.
    final tagOnly = stateFor('', tags: ['Global Manager']);
    tagOnly.adminUser = null;
    expect(tagOnly.hasGlobalManagerTag, isTrue);
    expect(tagOnly.isGlobalManager, isTrue);
    expect(tagOnly.canSeeManagerPanel, isTrue);
    expect(tagOnly.effectiveAdminUser?.isGlobalManager, isTrue);

    final overwritten = stateFor('superadmin', tags: ['Global Manager']);
    expect(overwritten.canSeeManagerPanel, isTrue);
    expect(overwritten.effectiveAdminUser?.role, 'globalmanager');

    // Only the exact canonical tag is proof; a loose variant a
    // lower panel could add must not open the Global Manager Panel.
    final variant = stateFor('', tags: ['globalmanager']);
    variant.adminUser = null;
    expect(variant.hasGlobalManagerTag, isFalse);
    expect(variant.canSeeManagerPanel, isFalse);

    // Rules allow the self role-repair only with the exact tag,
    // and the exact tag alone counts as Global Manager in rules
    // too: with the role doc overwritten by a lower center role,
    // Apply Tags (e.g. Coin Seller) was permission-denied even
    // though the app opened the Global Manager Panel from the tag.
    final rules = File('firestore.rules').readAsStringSync();
    // Minified: exact Global Manager tag (without Manager)
    // counts as Global Manager in rules, same as the app.
    expect(rules, contains("(z19('Global Manager')&&!z19('Manager'))"));
    expect(
      rules,
      contains(
        "allow create,update:if z1(u)&&'Global Manager' in "
        'gd(/databases/\$(v)/documents/users/\$(u))'
        ".get('tags',[])&&!('Manager' in "
        'gd(/databases/\$(v)/documents/users/\$(u))'
        ".get('tags',[]))",
      ),
    );

    // Normal user: no panels.
    final normal = AppState();
    addTearDown(normal.dispose);
    expect(normal.canSeeManagerPanel, isFalse);
    expect(normal.canSeeAdminPanel, isFalse);
    expect(normal.isSuperAdmin, isFalse);
  });

  testWidgets('global manager can also open the super admin panel', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    state.adminUser = const AdminUser(
      uid: 'gm',
      role: 'globalmanager',
      global: true,
    );
    tester.view.physicalSize = const Size(450, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: SuperAdminPanelScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Super Admin Panel'), findsOneWidget);
    expect(find.textContaining('panel access is not synced yet'), findsNothing);
  });

  test('tag and frame images fit whole inside panel tiles', () {
    final panel = File(
      'lib/views/admin/super_admin_panel_screen.dart',
    ).readAsStringSync();
    // Profile-fit mode keeps the whole supplied frame (crown to
    // banner) inside its reserved box instead of spilling/clipping.
    expect(
      'profileMode: true'.allMatches(panel).length,
      greaterThanOrEqualTo(3),
    );
    expect(panel, contains('VipFrameOverlay('));
    expect(panel, contains('fit: BoxFit.contain'));
    expect(panel, contains('width: 92'));
    expect(panel, contains('width: 84'));
  });

  test('more rooms drawer is red gold with fitted cover image', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    final drawer = room.substring(
      room.indexOf('void _leaveOrMinimiseSheet'),
      room.indexOf('Widget _drawerCircle'),
    );
    expect(drawer, contains("'More Rooms'"));
    expect(drawer, contains('AppTheme.gold2'));
    expect(drawer, contains('aspectRatio: 1.55'));
    expect(drawer, contains('fit: BoxFit.cover'));
    expect(drawer, isNot(contains('0xFF17171C')));
    expect(drawer, isNot(contains('0xFF23232B')));
    expect(room, isNot(contains('0xFF14B8A6')));
  });

  testWidgets('panel is hidden from non super admin accounts', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    state.adminUser = const AdminUser(uid: 'a', role: 'admin');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: SuperAdminPanelScreen()),
      ),
    );
    await tester.pump();
    expect(
      find.textContaining('panel access is not synced yet'),
      findsOneWidget,
    );
  });
}
