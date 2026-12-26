import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/services/manager_service.dart';

void main() {
  test('Manager selection maps to Manager role, never Global Manager', () {
    expect(ManagerService.panelRoleForUserRole('manager'), 'manager');
    expect(
      ManagerService.panelRoleForUserRole('globalmanager'),
      'globalmanager',
    );
    expect(ManagerService.panelRoleForUserRole('owner'), 'globalmanager');
    const manager = AdminUser(uid: 'm', role: 'manager', global: true);
    const global = AdminUser(uid: 'g', role: 'globalmanager', global: true);
    expect(manager.isPanelManager, isTrue);
    expect(manager.isGlobalManager, isFalse);
    expect(global.isGlobalManager, isTrue);
    expect(global.isPanelManager, isFalse);
  });

  test('Manager grant tags contain Manager and no Global Manager', () {
    final tags = ManagerService.tagsForPanelRole([
      'Host',
      'Global Manager',
    ], 'manager');
    expect(tags, contains('Manager'));
    expect(tags, contains('Host'));
    expect(tags, isNot(contains('Global Manager')));
  });

  test('Global grant tags contain Global Manager and no Manager', () {
    final tags = ManagerService.tagsForPanelRole([
      'Host',
      'Manager',
    ], 'globalmanager');
    expect(tags, contains('Global Manager'));
    expect(tags, contains('Host'));
    expect(tags, isNot(contains('Manager')));
  });

  test('service, panel, app state and rules keep the roles separate', () {
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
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
    expect(service, contains('tagsForRoleGrant(target.tags, cleanRole)'));
    expect(panel, contains("('globalmanager', 'Global Manager')"));
    expect(
      panel,
      contains("if (tag == 'Manager') _tags.remove('Global Manager')"),
    );
    expect(state, contains('hasGlobalManagerTag && !hasManagerTag'));
    // Rules (minified): a Manager role write requires Manager tag
    // present and Global Manager tag absent on the profile after
    // the batch, and the reverse for Global Manager. Lower
    // centers still cannot create manager/globalmanager roles.
    expect(rules, contains("nd().role!='manager'"));
    expect(rules, contains("nd().role!='globalmanager'"));
    expect(rules, contains("nd().role in['superadmin','admin','agency','bd']"));
    // Global is role doc OR Global Manager tag without Manager;
    // Manager/Super Admin rules power is role doc only.
    expect(rules, contains("z19('Global Manager')&&!z19('Manager')"));
    expect(
      rules,
      contains(
        "function z28(){return z25()&&z24().get('role','')=='manager';}",
      ),
    );
    expect(
      rules,
      contains(
        "function z27(){return z25()&&z24().get('role','')=='superadmin';}",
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
  test('role grant adds its tag and strips every higher tag', () {
    // Downgrades can never leave the old higher tag behind.
    expect(
      ManagerService.tagsForRoleGrant([
        'Owner',
        'Global Manager',
        'Super Admin',
        'Host',
      ], 'superadmin'),
      ['Super Admin', 'Host'],
    );
    expect(
      ManagerService.tagsForRoleGrant([
        'Manager',
        'Super Admin',
        'Admin',
        'BD',
      ], 'admin'),
      ['Admin', 'BD'],
    );
    expect(
      ManagerService.tagsForRoleGrant(['Admin', 'BD', 'Agency'], 'agency'),
      ['Agency'],
    );
    expect(ManagerService.tagsForRoleGrant(['BD', 'Agency'], 'bd'), [
      'BD',
      'Agency',
    ]);
    // Upgrades keep lower tags; Owner only survives Global Manager.
    expect(
      ManagerService.tagsForRoleGrant([
        'Owner',
        'Manager',
        'Super Admin',
      ], 'globalmanager'),
      ['Owner', 'Super Admin', 'Global Manager'],
    );
    expect(ManagerService.tagsForRoleGrant(['Owner', 'Host'], 'manager'), [
      'Host',
      'Manager',
    ]);
    // Panel Access direct grant now carries the role tag too.
    expect(ManagerService.tagsForRoleGrant(['Host'], 'admin'), [
      'Host',
      'Admin',
    ]);
    expect(ManagerService.tagsForRoleGrant(['Host'], 'csleader'), [
      'Host',
      'CS Leader',
    ]);
  });

  test('desired panel role is the highest tag, one role only', () {
    expect(
      ManagerService.desiredPanelRoleForTags(['Global Manager', 'Super Admin']),
      'globalmanager',
    );
    expect(
      ManagerService.desiredPanelRoleForTags(['Manager', 'Super Admin']),
      'manager',
    );
    expect(
      ManagerService.desiredPanelRoleForTags(['Super Admin', 'Admin']),
      'superadmin',
    );
    expect(ManagerService.desiredPanelRoleForTags(['Admin', 'BD']), isNull);
    // Wrong both-tags ID re-granted Manager cleans to Manager.
    expect(
      ManagerService.desiredPanelRoleForTags(
        ManagerService.tagsForRoleGrant([
          'Global Manager',
          'Manager',
        ], 'manager'),
      ),
      'manager',
    );
  });

  test('lower panels cannot touch Owner/Global/Manager IDs', () {
    expect(
      ManagerService.isProtectedPanelTarget(['Global Manager'], ''),
      isTrue,
    );
    expect(ManagerService.isProtectedPanelTarget([], 'manager'), isTrue);
    expect(ManagerService.isProtectedPanelTarget(['Owner'], ''), isTrue);
    expect(
      ManagerService.isProtectedPanelTarget(['Super Admin'], 'superadmin'),
      isFalse,
    );
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    // Ban, mute, unban and item grant/revoke all guard the target;
    // mute also checks the actor role.
    expect(
      service,
      contains("_requireNotProtectedTarget(manager, target, 'ban')"),
    );
    expect(
      service,
      contains("_requireNotProtectedTarget(manager, target, 'mute')"),
    );
    expect(
      service,
      contains("_requireNotProtectedTarget(manager, target, 'unban')"),
    );
    expect(
      service,
      contains(
        "_requireNotProtectedTarget(manager, target, 'change items on')",
      ),
    );
    expect(
      service,
      contains('Only a Global Manager or Manager can mute an ID.'),
    );
    // Self-downgrade is blocked before any tag write, and role
    // sync runs before the tag write in setTags.
    expect(service, contains('Your own panel access cannot be changed'));
    final setTags = service.substring(
      service.indexOf('Future<void> setTags'),
      service.indexOf('Future<String> setRoleBundle'),
    );
    expect(
      setTags.indexOf('await grantRole('),
      lessThan(setTags.indexOf("collection('users').doc(target.uid).update")),
    );
    expect(setTags, contains('desiredPanelRoleForTags(effectiveTags)'));
    // Remove Role is Global only and clears role doc, tags,
    // hierarchy and role frames; Owner chip adds the Owner tag.
    expect(
      service,
      contains('Only the Global Manager can remove a role completely.'),
    );
    expect(service, contains("cleanTags([...refreshed.tags, 'Owner'])"));
    // Lower centers cannot grant over an Owner-tagged ID either.
    expect(
      service,
      contains("final protectedTags = <String>{\n        'owner',"),
    );
  });

  test('Me rows follow the role, Manager ID has no dead SA row', () {
    final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(me, contains("'Manager Panel'"));
    expect(me, contains("'Global Manager Panel'"));
    expect(me, contains('isPanelManager ?? false'));
    expect(state, contains('bool get canSeeManagerPanel => isGlobalManager;'));
    expect(state, contains('hasRoleTag(\'manager\')'));
  });
}
