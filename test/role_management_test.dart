import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/services/email_index.dart';

void main() {
  test('role catalog covers panel roles with global flags', () {
    expect(AdminUser.roleLabels.keys, containsAll(AdminUser.managerRoles));
    expect(AdminUser.isGlobalRole('superadmin'), isTrue);
    expect(AdminUser.isGlobalRole('globalmanager'), isTrue);
    expect(AdminUser.isGlobalRole('agency'), isFalse);
    expect(AdminUser.labelForRole('csleader'), contains('CS Leader'));
    const manager = AdminUser(uid: 'm', role: 'agency', country: 'PK');
    expect(manager.isManager, isTrue);
    expect(manager.isGlobalManager, isFalse);
    expect(manager.canManageCountry('PK'), isTrue);
    expect(manager.canManageCountry('AE'), isFalse);
  });

  test('email index id is stable and case-insensitive', () {
    expect(
      emailIndexId(' Haroon@Gmail.com '),
      emailIndexId('haroon@gmail.com'),
    );
    expect(emailIndexId('haroon@gmail.com'), isNot(contains('=')));
  });

  test('rules only let global managers grant roles, never to self', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /adminUsers/{uid}'));
    expect(rules, contains('allow create, update: if isGlobalManager()'));
    expect(rules, contains('uid != request.auth.uid'));
    expect(rules, contains('allow delete: if isGlobalManager()'));
    expect(
      rules,
      isNot(
        contains(
          'allow create, update, delete: if false;\n    }\n\n    match /moderation',
        ),
      ),
    );
    expect(rules, contains('match /adminAuditLog/{logId}'));
    expect(rules, contains('allow update, delete: if false;'));
    expect(rules, contains('match /emailIndex/{indexId}'));
    expect(rules, contains('request.auth.token.email.lower()'));
  });

  test('manager service blocks self grant and revoke', () {
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains('target.uid == manager.uid'));
    expect(service, contains('targetUid == manager.uid'));
    expect(service, contains("'adminAuditLog'"));
    expect(service, contains('emailIndexId(q)'));
  });
}
