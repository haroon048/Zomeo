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
    expect(rules, contains('match /adminUsers/{u}{'));
    expect(rules, contains('allow create,update:if z26()&&u!=au()'));
    expect(rules, contains('allow delete:if z26()&&u!=au();'));
    // Audit create: actor check parenthesized so the field /
    // actorUid checks apply to every panel role, not only BD.
    expect(
      rules,
      contains(
        "allow create:if(z31(ng('role',''))||z28()||z27()||"
        "z29()||z30())&&kh(['action','actorUid','targetUid',"
        "'targetNickname','role','country','createdAt'])&&"
        "nd().action in['grant_role','revoke_role']&&"
        'nd().actorUid==au()&&nd().targetUid!=au();',
      ),
    );
    expect(
      rules,
      isNot(
        contains(
          'match /adminUsers/{u}{\nallow create,update,delete:if false;',
        ),
      ),
    );
    expect(rules, contains('match /adminAuditLog/{u5}{'));
    expect(rules, contains('allow update,delete:if false;'));
    expect(rules, contains('match /emailIndex/{u6}{'));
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
