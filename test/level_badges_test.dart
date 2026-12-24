import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/level/level_screen.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  test('exact supplied level badge artwork is installed', () {
    for (final name in [
      'top-gifter',
      'voice-star',
      'fan-favorite',
      'room-legend',
    ]) {
      final file = File('assets/cards/level-badge-$name.jpg');
      expect(file.existsSync(), isTrue, reason: name);
      expect(file.lengthSync(), greaterThan(30000), reason: name);
    }
  });

  testWidgets('level screen shows exact badges and perks', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: MaterialApp(theme: AppTheme.theme, home: const LevelScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Level and badges'), findsOneWidget);
    expect(find.text('Sending level  Lv 0'), findsOneWidget);
    expect(find.text('Receiving level  Lv 0'), findsOneWidget);
    expect(find.text('Badges'), findsOneWidget);
    expect(find.text('Perks'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNWidgets(4));
    expect(find.text('Sending Lv 10'), findsOneWidget);
    expect(find.text('Receiving Lv 25'), findsOneWidget);
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .whereType<AssetImage>()
        .map((image) => image.assetName)
        .where((name) => name.contains('level-badge-'))
        .toList();
    expect(assets, [
      'assets/cards/level-badge-top-gifter.jpg',
      'assets/cards/level-badge-voice-star.jpg',
      'assets/cards/level-badge-fan-favorite.jpg',
      'assets/cards/level-badge-room-legend.jpg',
    ]);
    // Dragon wings on every milestone badge; locked ones stay
    // still (no fire motion) until earned.
    final motions = tester
        .widgetList<MilestoneBadgeMotion>(find.byType(MilestoneBadgeMotion))
        .toList();
    expect(motions, hasLength(4));
    expect(motions.every((m) => !m.enabled), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('earned milestone badge wings fire motion moves', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: MilestoneBadgeMotion(
              enabled: true,
              seed: 1,
              child: SizedBox(width: 80, height: 110),
            ),
          ),
        ),
      ),
    );
    final before = tester.getTopLeft(find.byType(SizedBox).last);
    await tester.pump(const Duration(milliseconds: 750));
    final after = tester.getTopLeft(find.byType(SizedBox).last);
    expect(after.dy, lessThan(before.dy));
    expect(find.byType(CustomPaint), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
