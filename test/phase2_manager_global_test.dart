import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/manager_service.dart';

void main() {
  test('downgrade removes every higher role frame, Manager has none', () {
    expect(ManagerService.roleFrameIds.containsKey('manager'), isFalse);
    expect(
      ManagerService.roleFramesToRemoveOnGrant('manager'),
      containsAll(['owner-frame', 'global-manager-frame']),
    );
    expect(
      ManagerService.roleFramesToRemoveOnGrant('manager'),
      isNot(contains('super-admin-frame')),
    );
    expect(
      ManagerService.roleFramesToRemoveOnGrant('superadmin'),
      containsAll(['owner-frame', 'global-manager-frame']),
    );
    expect(
      ManagerService.roleFramesToRemoveOnGrant('bd'),
      containsAll([
        'owner-frame',
        'global-manager-frame',
        'super-admin-frame',
        'admin-frame',
      ]),
    );
    expect(
      ManagerService.roleFramesToRemoveOnGrant('bd'),
      isNot(contains('agency-frame')),
    );
    expect(
      ManagerService.roleFramesToRemoveOnGrant('globalmanager'),
      ['owner-frame'],
    );
    expect(ManagerService.roleFramesToRemoveOnGrant('host'), isNotEmpty);
    expect(ManagerService.roleFramesToRemoveOnGrant('cs'), isEmpty);
  });

  test('removed role tag maps to its role frame', () {
    expect(
      ManagerService.roleFrameForRemovedTag('Global Manager'),
      'global-manager-frame',
    );
    expect(ManagerService.roleFrameForRemovedTag('Owner'), 'owner-frame');
    expect(ManagerService.roleFrameForRemovedTag('Admin'), 'admin-frame');
    expect(ManagerService.roleFrameForRemovedTag('BD'), 'bd-frame');
    expect(ManagerService.roleFrameForRemovedTag('Agency'), 'agency-frame');
    expect(ManagerService.roleFrameForRemovedTag('Host'), 'host-frame');
    expect(ManagerService.roleFrameForRemovedTag('Manager'), isNull);
    expect(ManagerService.roleFrameForRemovedTag('VIP'), isNull);
  });

  test('grant, revoke, tag removal and rules keep frame with role', () {
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    // Panel Access: role + tag + frame together, cleanup first.
    expect(service, contains('roleFramesToRemoveOnGrant(cleanRole)'));
    expect(service, contains('final roleFrameId = roleFrameIds[cleanRole];'));
    // Revoke removes Admin/BD/Agency frames too, Owner with Global.
    expect(service, contains("if (existingRole == 'globalmanager')"));
    expect(service, contains("'owner-frame'"));
    // Untick a role tag: its frame comes off in the same flow.
    expect(service, contains('.map(roleFrameForRemovedTag)'));
    // Owner chip equips the Owner frame with the Owner tag.
    expect(service, contains("item.id == 'owner-frame'"));
    // Remove Role clears every role frame through the helper.
    expect(
      service,
      contains('_expireRoleFrames(manager, after, roleFrameIds.values)'),
    );

    final rules = File('firestore.rules').readAsStringSync();
    // Protected Owner/Global Manager/Manager IDs: a lower panel
    // cannot ban/mute, change items/equipped frame, edit tags or
    // create a lower role over them; only Global Manager can.
    expect(rules, contains('function z136(a)'));
    expect(rules, contains("'Manager' in z113(a).get('tags',[])"));
    expect(
      rules,
      contains(
        "allow create,update:if z32(u)&&u!=au()&&(z26()||!z136(u))&&kh(['uid','status'",
      ),
    );
    expect(
      rules,
      contains('allow create,update:if z32(u)&&(z26()||!z136(u))&&y in z94()'),
    );
    expect(rules, contains('allow update:if z28()&&!z136(u)'));
    expect(
      rules,
      contains("allow create:if!z26()&&z31(ng('role',''))&&u!=au()&&!z136(u)"),
    );
    // Lower centers still cannot create Manager/Global roles.
    expect(
      rules,
      contains("nd().role in['superadmin','admin','agency','bd']"),
    );
  });
}
