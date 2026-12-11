import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/views/games/bounty_football_engine.dart';
import 'package:zomeo/views/games/bounty_football_screen.dart';

void main() {
  test('multipliers match video board', () {
    expect(BountyFootballEngine.teams.map((t) => t.multiplier).toList(), [
      2,
      5,
      8,
      18,
      66,
      50,
      100,
      88,
      30,
      20,
    ]);
    expect(BountyFootballEngine.chips, [20, 100, 500, 1000, 5000]);
  });

  test('payout is bet times multiplier', () {
    expect(BountyFootballEngine.payout({0: 100, 6: 20}, 6), 2000);
    expect(BountyFootballEngine.payout({0: 100}, 6), 0);
    expect(BountyFootballEngine.totalBet({0: 100, 6: 20}), 120);
  });

  test('low multiplier wins more often than high multiplier', () {
    final random = Random(7);
    var low = 0;
    var high = 0;
    for (var i = 0; i < 20000; i++) {
      final w = BountyFootballEngine.pickWinner(random);
      if (w == 0) low++;
      if (w == 6) high++;
    }
    expect(low, greaterThan(high * 5));
  });

  testWidgets('board renders and chip can be placed', (tester) async {
    for (final size in const [Size(320, 640), Size(360, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: BountyFootballScreen()));
      await tester.pump();
      expect(find.text('BOUNTY FOOTBALL'), findsOneWidget);
      expect(find.text('X100'), findsOneWidget);
      await tester.tap(find.text('X2'));
      await tester.pump();
      expect(find.textContaining('My invest: 20'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });
}
