import 'dart:io';

import 'package:flutter/material.dart';
import 'package:zomeo/services/manager_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/profile_badges.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  testWidgets('profile shows all tags', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileTags(
            level: 18,
            charm: 29,
            svipTier: 5,
            familyName: 'Sweet Family',
            tags: ['Owner', 'BD', 'Agent', 'Admin', 'CS'],
            agencyId: 'A1',
            bdId: 'B1',
            hostAgencyId: 'H1',
          ),
        ),
      ),
    );
    for (final t in [
      '18',
      '29',
      'Owner',
      'BD',
      'Agent',
      'Admin',
      'CS',
      'Host',
      'Agency',
      'Sweet Family',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.byType(SvipBadge), findsOneWidget);
  });

  testWidgets('global manager tag shows exact artwork', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileTags(level: 1, tags: ['Global Manager', 'Host']),
        ),
      ),
    );
    expect(find.byType(GlobalManagerTag), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
  });

  testWidgets('all panel tags show together and wrap', (tester) async {
    const tags = [
      'Global Manager',
      'Admin',
      'Super Admin',
      'Host',
      'Co-Host',
      'Agency',
      'BD',
      'CS',
      'CS Leader',
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 320, child: ProfileTags(level: 10, tags: tags)),
        ),
      ),
    );
    expect(find.byType(GlobalManagerTag), findsOneWidget);
    for (final tag in tags.skip(1)) {
      expect(find.text(tag), findsOneWidget, reason: tag);
    }
    expect(tester.takeException(), isNull);
  });

  test('no tag limit in panel, services or rules', () {
    expect(
      ManagerService.cleanTags([
        'Global Manager',
        'Admin',
        'Super Admin',
        'Host',
        'Agency',
        'BD',
        'CS',
        'admin',
        ' ',
      ]),
      ['Global Manager', 'Admin', 'Super Admin', 'Host', 'Agency', 'BD', 'CS'],
    );
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, isNot(contains('Up to 3')));
    expect(panel, isNot(contains('_tags.length < 3')));
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, isNot(contains('take(3)')));
    expect(manager, isNot(contains('at most 3 tags')));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, isNot(contains("get('tags',[]).size() <= 3")));
  });
}
