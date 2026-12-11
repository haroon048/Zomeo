import 'dart:math';

/// Pure Ludo rules engine. No Flutter imports so it is unit-testable.
///
/// Token progress values:
///  -1      in base
///  0..50   on the shared 52-cell track (relative to the player's start)
///  51..55  in the player's home column
///  56      finished (exact roll required)
class LudoEngine {
  LudoEngine({required this.activeColors, Random? random})
    : _random = random ?? Random() {
    tokens = List.generate(4, (_) => List.filled(4, -1));
    current = activeColors.first;
  }

  /// Color indexes in play: 0 red, 1 green, 2 yellow, 3 blue.
  final List<int> activeColors;
  final Random _random;

  /// tokens[color][tokenIndex] = progress.
  late List<List<int>> tokens;

  /// Color whose turn it is.
  late int current;

  int? dice;
  int consecutiveSixes = 0;

  /// Colors in finishing order (1st, 2nd, ...). Last remaining is appended
  /// when the game ends.
  final List<int> rankings = [];

  bool get gameOver => rankings.length >= activeColors.length;

  /// Start cell (global track index) per color.
  static const List<int> startCell = [0, 13, 26, 39];

  /// Global track cells where capture cannot happen (starts + stars).
  static const Set<int> safeCells = {0, 8, 13, 21, 26, 34, 39, 47};

  static int globalCell(int color, int progress) =>
      (startCell[color] + progress) % 52;

  bool isFinishedColor(int color) => tokens[color].every((p) => p == 56);

  int finishedCount(int color) => tokens[color].where((p) => p == 56).length;

  /// Rolls the dice for [current]. Returns the value.
  /// Three consecutive sixes forfeit the move: [legalMoves] is empty and
  /// [forfeited] is true; call [endTurn] to pass play.
  bool forfeited = false;

  int roll() {
    dice = _random.nextInt(6) + 1;
    if (dice == 6) {
      consecutiveSixes++;
    } else {
      consecutiveSixes = 0;
    }
    forfeited = consecutiveSixes >= 3;
    return dice!;
  }

  /// Token indexes of [color] that can legally move with [value].
  List<int> legalMovesFor(int color, int value) {
    if (forfeited && color == current) return const [];
    final moves = <int>[];
    for (var i = 0; i < 4; i++) {
      final p = tokens[color][i];
      if (p == 56) continue;
      if (p == -1) {
        if (value == 6) moves.add(i);
      } else if (p + value <= 56) {
        moves.add(i);
      }
    }
    return moves;
  }

  List<int> get legalMoves =>
      dice == null ? const [] : legalMovesFor(current, dice!);

  /// Applies a move. Returns a result describing capture/finish/extra turn.
  LudoMoveResult move(int tokenIndex) {
    final value = dice!;
    final color = current;
    final from = tokens[color][tokenIndex];
    final to = from == -1 ? 0 : from + value;
    tokens[color][tokenIndex] = to;

    var captured = 0;
    if (to >= 0 && to <= 50) {
      final cell = globalCell(color, to);
      if (!safeCells.contains(cell)) {
        for (final other in activeColors) {
          if (other == color) continue;
          for (var i = 0; i < 4; i++) {
            final p = tokens[other][i];
            if (p >= 0 && p <= 50 && globalCell(other, p) == cell) {
              tokens[other][i] = -1;
              captured++;
            }
          }
        }
      }
    }

    final finishedToken = to == 56;
    var playerFinished = false;
    if (isFinishedColor(color) && !rankings.contains(color)) {
      rankings.add(color);
      playerFinished = true;
      final remaining = activeColors
          .where((c) => !rankings.contains(c))
          .toList();
      if (remaining.length == 1) rankings.add(remaining.first);
    }

    final extraTurn =
        !gameOver &&
        !playerFinished &&
        (value == 6 || captured > 0 || finishedToken);
    dice = null;
    if (!extraTurn) {
      consecutiveSixes = 0;
      _advance();
    }
    return LudoMoveResult(
      color: color,
      tokenIndex: tokenIndex,
      from: from,
      to: to,
      captured: captured,
      finishedToken: finishedToken,
      playerFinished: playerFinished,
      extraTurn: extraTurn,
    );
  }

  /// Passes the turn when there is no legal move (or after a forfeit).
  void endTurn() {
    dice = null;
    forfeited = false;
    consecutiveSixes = 0;
    _advance();
  }

  void _advance() {
    if (gameOver) return;
    var next = current;
    do {
      final idx = activeColors.indexOf(next);
      next = activeColors[(idx + 1) % activeColors.length];
    } while (rankings.contains(next) && !gameOver);
    current = next;
  }

  /// Sensible AI: prefer capture, finish, leave base, reach safety,
  /// escape danger, then advance the furthest token.
  int? chooseAiMove(int color, int value) {
    final moves = legalMovesFor(color, value);
    if (moves.isEmpty) return null;
    var best = moves.first;
    var bestScore = -1 << 30;
    for (final i in moves) {
      final score = _scoreMove(color, i, value);
      if (score > bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return best;
  }

  int _scoreMove(int color, int tokenIndex, int value) {
    final from = tokens[color][tokenIndex];
    final to = from == -1 ? 0 : from + value;
    var score = to; // general progress
    if (from == -1) score += 60; // leave base
    if (to == 56) score += 120; // finish a token
    if (to > 50 && to < 56) score += 45; // home column safety
    if (to >= 0 && to <= 50) {
      final cell = globalCell(color, to);
      if (safeCells.contains(cell)) {
        score += 55; // land on safety
      } else {
        // Capture value.
        for (final other in activeColors) {
          if (other == color) continue;
          for (var i = 0; i < 4; i++) {
            final p = tokens[other][i];
            if (p >= 0 && p <= 50 && globalCell(other, p) == cell) {
              score += 100 + p; // capturing advanced tokens is better
            }
          }
        }
        // Danger: opponent within 1..6 behind the landing cell.
        if (_isThreatened(color, cell)) score -= 35;
      }
    }
    // Escaping danger from the current cell.
    if (from >= 0 && from <= 50) {
      final cell = globalCell(color, from);
      if (!safeCells.contains(cell) && _isThreatened(color, cell)) {
        score += 40;
      }
    }
    // Small deterministic tie-break so equal moves vary by token.
    score += tokenIndex;
    return score;
  }

  bool _isThreatened(int color, int cell) {
    for (final other in activeColors) {
      if (other == color) continue;
      for (var i = 0; i < 4; i++) {
        final p = tokens[other][i];
        if (p < 0 || p > 50) continue;
        final otherCell = globalCell(other, p);
        final distance = (cell - otherCell) % 52;
        if (distance >= 1 && distance <= 6) return true;
      }
    }
    return false;
  }
}

class LudoMoveResult {
  const LudoMoveResult({
    required this.color,
    required this.tokenIndex,
    required this.from,
    required this.to,
    required this.captured,
    required this.finishedToken,
    required this.playerFinished,
    required this.extraTurn,
  });

  final int color;
  final int tokenIndex;
  final int from;
  final int to;
  final int captured;
  final bool finishedToken;
  final bool playerFinished;
  final bool extraTurn;
}
