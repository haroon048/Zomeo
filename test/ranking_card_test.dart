import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/ranking_card.dart';

void main() {
  testWidgets('exact ranking card shows top 1 2 3 names', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            child: RankingCard(
              title: 'CP ranking',
              asset: RankingCard.cpAsset,
              emptyText: 'No CP yet',
              entries: const [
                RankingEntry(name: 'Ali & Zara', detail: '30 days'),
                RankingEntry(name: 'Usman & Hira', detail: '20 days'),
                RankingEntry(name: 'Bilal & Noor', detail: '10 days'),
              ],
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp('CP ranking')), findsOneWidget);
    expect(find.text('Ali & Zara'), findsOneWidget);
    expect(find.text('Usman & Hira'), findsOneWidget);
    expect(find.text('Bilal & Noor'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image).first);
    expect((image.image as AssetImage).assetName, RankingCard.cpAsset);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty ranking card shows empty text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 120,
            child: RankingCard(
              title: 'Room ranking',
              asset: RankingCard.roomAsset,
              emptyText: 'No rooms yet',
              entries: const [],
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('No rooms yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
