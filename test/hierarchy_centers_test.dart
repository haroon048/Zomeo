import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/manager_service.dart';
import 'package:zomeo/views/admin/bd_center_screen.dart';

void main() {
  AppState stateFor(String role, {List<String> tags = const []}) {
    final state = AppState();
    addTearDown(state.dispose);
    if (role.isNotEmpty) {
      state.adminUser = AdminUser(uid: 'u', role: role, country: 'PK');
    }
    state.myProfile = UserProfile(
      uid: 'u',
      email: '',
      nickname: 'U',
      gender: '',
      country: 'PK',
      level: 1,
      bio: '',
      isAnonymous: false,
      tags: tags,
    );
    return state;
  }

  test('hierarchy create permissions by role', () {
    expect(ManagerService.bundleRolesForActorRole('superadmin'), {
      'admin',
      'agency',
      'bd',
    });
    expect(ManagerService.bundleRolesForActorRole('globalmanager'), {
      'manager',
      'superadmin',
      'admin',
      'agency',
      'bd',
      'host',
    });
    expect(ManagerService.bundleRolesForActorRole('manager'), {
      'superadmin',
      'admin',
      'bd',
      'agency',
    });
    expect(ManagerService.bundleRolesForActorRole('admin'), {'bd', 'agency'});
    expect(ManagerService.bundleRolesForActorRole('bd'), {'agency'});
    expect(ManagerService.bundleRolesForActorRole('agency'), isEmpty);
    expect(ManagerService.bundleRolesForActorRole('moderator'), isEmpty);
  });

  test('centers show by role and by tag', () {
    final admin = stateFor('admin');
    expect(admin.canSeeAdminCenter, isTrue);
    expect(admin.canSeeBdCenter, isFalse);
    expect(admin.canSeeManagerPanel, isFalse);

    final bdByTag = stateFor('agency', tags: ['BD']);
    expect(bdByTag.canSeeBdCenter, isTrue);
    expect(bdByTag.canSeeAdminCenter, isFalse);

    final agency = stateFor('agency', tags: ['Agency']);
    expect(agency.canSeeAgencyCenter, isTrue);
    expect(agency.canSeeBdCenter, isFalse);
    expect(agency.canSeeAdminCenter, isFalse);

    final gm = stateFor('globalmanager');
    expect(gm.canSeeManagerPanel, isTrue);
    expect(gm.canSeeAdminCenter, isTrue);
    expect(gm.canSeeBdCenter, isTrue);
    expect(gm.canSeeAgencyCenter, isTrue);
  });

  test('admin center creates bd agency, bd center creates agency', () {
    final admin = File(
      'lib/views/admin/admin_panel_screen.dart',
    ).readAsStringSync();
    expect(admin, contains("'Admin Center"));
    expect(admin, contains("roles: const ['bd', 'agency']"));
    expect(admin, contains('Create BD Center / Agency Center'));
    expect(admin, isNot(contains("'Admin panel")));

    final bd = File('lib/views/admin/bd_center_screen.dart').readAsStringSync();
    expect(bd, contains("'BD Center'"));
    expect(bd, contains("roles: const ['agency']"));
    expect(bd, contains('Create Agency Center'));

    final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
    expect(me, contains("'Admin Center'"));
    expect(me, contains("'BD Center'"));
    expect(me, contains("'Agency center'"));
  });

  test('rules enforce hierarchy and VIP 1-5 no VIP 6-8/SVIP for super admin', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('function actorCanCreateRole(role)'));
    expect(rules, contains("isHierarchyAdmin() && role in ['bd', 'agency']"));
    expect(rules, contains("isHierarchyBd() && role == 'agency'"));
    expect(rules, contains("itemId in ['vip-1','vip-2','vip-3','vip-4','vip-5'])"));
    expect(rules, isNot(contains("'vip-5',\n              'vip-6'")));
    expect(rules, contains('VIP 1-5 (no VIP 6-8 or SVIP)'));
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains('Admin Center is open for this ID'));
    expect(service, contains('BD Center is open for this ID'));
    expect(service, contains('Agency Center is open for this ID'));
  });

  testWidgets('bd center shows create agency for bd tag', (tester) async {
    final state = stateFor('agency', tags: ['BD']);
    tester.view.physicalSize = const Size(450, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const MaterialApp(home: BdCenterScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('BD Center'), findsOneWidget);
    expect(find.text('Create Agency Center'), findsWidgets);
    expect(find.text('Create BD Center'), findsNothing);
  });
}
