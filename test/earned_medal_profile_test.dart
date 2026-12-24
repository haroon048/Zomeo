import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/medal_catalog.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  test('earned medals unlock automatically from real activity', () {
    expect(MedalCatalog.earned(const MedalStats()), isEmpty);

    final earned = MedalCatalog.earned(
      const MedalStats(
        totalGiftSent: 1000,
        totalGiftReceived: 1,
        hostGiftCount: 1,
        liveSeconds: 10 * 3600,
        familyJoined: true,
        followCount: 1,
        ownedItemCount: 1,
        dailyCheckInClaimed: true,
        level: 5,
        beans: 1,
      ),
    );

    expect(earned.length, 12);
    expect(
      earned.map((medal) => medal.id),
      MedalCatalog.definitions.map((medal) => medal.id),
    );
  });

  testWidgets('earned medals show as exact profile badges', (tester) async {
    final earned = MedalCatalog.earned(
      const MedalStats(totalGiftSent: 1000, totalGiftReceived: 1, beans: 1),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProfileTags(level: 0, earnedMedals: earned)),
      ),
    );

    expect(find.byType(EarnedMedalBadge), findsNWidgets(4));
    expect(find.bySemanticsLabel('First Gift medal earned'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Generous Gifter medal earned'),
      findsOneWidget,
    );
    expect(find.byType(Chip), findsNothing);
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('compact room chat limits earned medal badges', (tester) async {
    final earned = MedalCatalog.earned(
      const MedalStats(
        totalGiftSent: 1000,
        totalGiftReceived: 1,
        familyJoined: true,
        level: 5,
        beans: 1,
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileTags(level: 0, compact: true, earnedMedals: earned),
        ),
      ),
    );

    expect(earned.length, greaterThan(3));
    expect(find.byType(EarnedMedalBadge), findsNWidgets(3));
  });
}
