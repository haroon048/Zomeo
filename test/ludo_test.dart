import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/views/games/ludo_engine.dart';
import 'package:zomeo/views/games/ludo_screen.dart';

class _FixedRandom implements Random {
  _FixedRandom(this.values);
  final List<int> values;
  int _index = 0;

  @override
  int nextInt(int max) => values[_index++ % values.length] % max;

  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0.5;
}

void main() {
  group('LudoEngine', () {
    test('token leaves base only on a six', () {
      final engine = LudoEngine(activeColors: const [0, 1]);
      expect(engine.legalMovesFor(0, 5), isEmpty);
      expect(engine.legalMovesFor(0, 6), [0, 1, 2, 3]);

      engine.dice = 6;
      final result = engine.move(2);
      expect(engine.tokens[0][2], 0);
      expect(result.extraTurn, isTrue);
      expect(engine.current, 0);
    });

    test('landing on opponent captures it back to base', () {
      final engine = LudoEngine(activeColors: const [0, 1]);
      // Red token at progress 10 (global 10), green token ahead at global 13
      // is green start (safe), so use global 12: green progress 51 is home,
      // instead place green at progress 50 -> global (13+50)%52 = 11.
      engine.tokens[0][0] = 8;
      engine.tokens[1][0] = 50; // global 11, not safe
      engine.dice = 3; // red 8 -> 11 captures
      final result = engine.move(0);
      expect(result.captured, 1);
      expect(engine.tokens[1][0], -1);
      expect(result.extraTurn, isTrue);
    });

    test('safe star cell prevents capture', () {
      final engine = LudoEngine(activeColors: const [0, 1]);
      engine.tokens[0][0] = 5;
      engine.tokens[1][0] = 47; // global (13+47)%52 = 8, a safe star
      engine.dice = 3; // red 5 -> 8
      final result = engine.move(0);
      expect(result.captured, 0);
      expect(engine.tokens[1][0], 47);
    });

    test('exact roll required to finish', () {
      final engine = LudoEngine(activeColors: const [0, 1]);
      engine.tokens[0] = [54, 56, 56, 56];
      expect(engine.legalMovesFor(0, 3), isEmpty);
      expect(engine.legalMovesFor(0, 2), [0]);
      engine.dice = 2;
      final result = engine.move(0);
      expect(result.finishedToken, isTrue);
      expect(result.playerFinished, isTrue);
      expect(engine.rankings, [0, 1]);
      expect(engine.gameOver, isTrue);
    });

    test('three consecutive sixes forfeit the move', () {
      final engine = LudoEngine(
        activeColors: const [0, 1],
        random: _FixedRandom([5, 5, 5]),
      );
      engine.tokens[0][0] = 0;
      expect(engine.roll(), 6);
      engine.move(0);
      expect(engine.roll(), 6);
      engine.move(0);
      expect(engine.roll(), 6);
      expect(engine.forfeited, isTrue);
      expect(engine.legalMoves, isEmpty);
      engine.endTurn();
      expect(engine.current, 1);
    });

    test('AI chooses capturing move', () {
      final engine = LudoEngine(activeColors: const [0, 1]);
      engine.current = 1;
      engine.tokens[1][0] = 10; // global 23
      engine.tokens[1][1] = 20;
      engine.tokens[0][0] = 26; // global 26, green lands there with 3
      final choice = engine.chooseAiMove(1, 3);
      expect(choice, 0);
    });

    test('AI leaves base on six when nothing better', () {
      final engine = LudoEngine(activeColors: const [0, 1]);
      engine.current = 1;
      final choice = engine.chooseAiMove(1, 6);
      expect(choice, isNotNull);
      expect(engine.tokens[1][choice!], -1);
    });
  });

  testWidgets('ludo setup and board render without overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LudoScreen()));
    await tester.pump();
    expect(find.text('Vs AI'), findsOneWidget);
    expect(find.text('Pass & Play'), findsOneWidget);
    await tester.tap(find.text('Game Shuru Karo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ROLL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ludo board fits small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LudoScreen()));
    await tester.tap(find.text('Game Shuru Karo'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('ROLL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
