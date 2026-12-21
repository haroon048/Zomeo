import 'package:flutter/material.dart';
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
}
