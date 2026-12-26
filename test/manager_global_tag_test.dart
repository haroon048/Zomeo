import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/services/manager_service.dart';

void main() {
  test('Manager selection maps to Manager role, never Global Manager', () {
    expect(ManagerService.panelRoleForUserRole('manager'), 'manager');
    expect(ManagerService.panelRoleForUserRole('globalmanager'),
        'globalmanager');
    expect(ManagerService.panelRoleForUserRole('owner'), 'globalmanager');
    const manager = AdminUser(uid: 'm', role: 'manager', global: true);
    const global = AdminUser(uid: 'g', role: 'globalmanager', global: true);
    expect(manager.isPanelManager, isTrue);
    expect(manager.isGlobalManager, isFalse);
    expect(global.isGlobalManager, isTrue);
    expect(global.isPanelManager, isFalse);
  });

  test('Manager grant tags contain Manager and no Global Manager', () {
    final tags = ManagerService.tagsForPanelRole(
      ['Host', 'Global Manager'],
      'manager',
    );
    expect(tags, contains('Manager'));
    expect(tags, contains('Host'));
    expect(tags, isNot(contains('Global Manager')));
  });

  test('Global grant tags contain Global Manager and no Manager', () {
    final tags = ManagerService.tagsForPanelRole(
      ['Host', 'Manager'],
      'globalmanager',
    );
    expect(tags, contains('Global Manager'));
    expect(tags, contains('Host'));
    expect(tags, isNot(contains('Manager')));
  });

  test('service, panel, app state and rules keep the roles separate', () {
    final service = File('lib/services/manager_service.dart').readAsStringSync();
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    // The old bug: the Manager case granted the globalmanager role.
    expect(
      service,
      isNot(
        contains(
          "case 'manager':\n        await grantRole(\n"
          '          manager: manager,\n'
          '          target: target,\n'
          "          role: 'globalmanager'",
        ),
      ),
    );
    expect(service, contains("role: 'manager',\n          country: '',"));
    expect(service, contains('tagsForPanelRole(target.tags, cleanRole)'));
    expect(panel, contains("('globalmanager', 'Global Manager')"));
    expect(panel, contains("if (tag == 'Manager') _tags.remove('Global Manager')"));
    expect(state, contains('hasGlobalManagerTag && !hasManagerTag'));
    // Rules: a Manager role write requires Manager tag present and
    // Global Manager tag absent on the profile after the batch,
    // and the reverse for Global Manager. Lower centers still
    // cannot create manager/globalmanager roles at all.
    expect(rules, contains("nd().role != 'manager'"));
    expect(rules, contains("nd().role != 'globalmanager'"));
    expect(
      rules,
      contains(
        "nd().role in ['superadmin', 'admin', 'agency', 'bd']",
      ),
    );
    expect(
      ManagerService.bundleRolesForActorRole('manager'),
      isNot(contains('manager')),
    );
    expect(
      ManagerService.bundleRolesForActorRole('manager'),
      isNot(contains('globalmanager')),
    );
  });
}
