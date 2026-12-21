import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/profile_badges.dart';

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
      'SVIP 5',
      'Sweet Family',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });
}
