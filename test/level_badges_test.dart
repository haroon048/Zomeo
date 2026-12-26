import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/wallet_model.dart';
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

  test('exact sending receiving milestone artwork is installed', () {
    for (final side in ['sending', 'receiving']) {
      for (final lv in MilestoneLevelBadge.milestones) {
        final file = File('assets/cards/$side-milestone-lv$lv.webp');
        expect(file.existsSync(), isTrue, reason: file.path);
        expect(file.lengthSync(), greaterThan(30000), reason: file.path);
      }
    }
    expect(MilestoneLevelBadge.milestoneForLevel(9), 0);
    expect(MilestoneLevelBadge.milestoneForLevel(10), 10);
    expect(MilestoneLevelBadge.milestoneForLevel(29), 20);
    expect(MilestoneLevelBadge.milestoneForLevel(70), 70);
    // Cumulative: earlier badges stay when the next one unlocks.
    expect(MilestoneLevelBadge.earnedMilestones(9), isEmpty);
    expect(MilestoneLevelBadge.earnedMilestones(10), [10]);
    expect(MilestoneLevelBadge.earnedMilestones(29), [10, 20]);
    expect(MilestoneLevelBadge.earnedMilestones(30), [10, 20, 30]);
    expect(MilestoneLevelBadge.earnedMilestones(70), [
      10,
      20,
      30,
      40,
      50,
      60,
      70,
    ]);
    // Supplied moving badge videos, verified level by level:
    // Sending LV70 and Receiving LV10/20/30/40/70 only.
    for (final lv in [10, 20, 30, 40, 70]) {
      expect(
        MilestoneLevelBadge.movingAssetFor(receiving: true, milestone: lv),
        'assets/cards/receiving-milestone-lv$lv-moving.webp',
      );
      expect(
        File('assets/cards/receiving-milestone-lv$lv-moving.webp').lengthSync(),
        greaterThan(1000000),
      );
    }
    for (final lv in [50, 60]) {
      expect(
        MilestoneLevelBadge.movingAssetFor(receiving: true, milestone: lv),
        isNull,
        reason: 'receiving LV$lv video not supplied',
      );
    }
    expect(
      MilestoneLevelBadge.movingAssetFor(receiving: false, milestone: 70),
      'assets/cards/sending-milestone-lv70-moving.webp',
    );
    expect(
      File('assets/cards/sending-milestone-lv70-moving.webp').lengthSync(),
      greaterThan(1000000),
    );
    for (final lv in [10, 20, 30, 40, 50, 60]) {
      expect(
        MilestoneLevelBadge.movingAssetFor(receiving: false, milestone: lv),
        isNull,
        reason: 'sending LV$lv video not supplied',
      );
    }
  });

  testWidgets('level screen shows exact badges and perks', (tester) async {
    final state = AppState()
      ..wallet = const WalletModel(
        uid: 'u1',
        nickname: 'Haroon',
        country: 'PK',
        level: 1,
        coins: 0,
        beans: 0,
        totalGiftSent: 0,
        totalGiftReceived: 0,
        lastDailyCheckInDate: '',
      );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const LevelScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Level and badges'), findsOneWidget);
    expect(find.text('Sending level  Lv 0'), findsOneWidget);
    expect(find.text('Receiving level  Lv 0'), findsOneWidget);
    expect(find.text('Badges'), findsOneWidget);
    expect(find.text('Perks'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsNWidgets(18));
    expect(find.text('Sending milestone badges'), findsOneWidget);
    expect(find.text('Receiving milestone badges'), findsOneWidget);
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
    // Fire motion wrapper on every milestone badge; locked ones
    // stay still (no fire motion) until earned. No drawn wings.
    final motions = tester
        .widgetList<MilestoneBadgeMotion>(find.byType(MilestoneBadgeMotion))
        .toList();
    expect(motions, hasLength(18));
    expect(motions.every((m) => !m.enabled), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('earned milestone badge fire motion moves', (tester) async {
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
