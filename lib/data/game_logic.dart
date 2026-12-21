enum MoraChoice { rock, paper, scissors }

class GameLogic {
  static const int maxPointsPerGame = 100;

  static int diceWinner(int player, int computer) {
    if (player == computer) return 0;
    return player > computer ? 1 : -1;
  }

  static int matchPoints({
    required int playerRounds,
    required int computerRounds,
  }) {
    final won = playerRounds > computerRounds;
    final points = (won ? 30 : 10) + playerRounds * 5;
    return points.clamp(0, maxPointsPerGame);
  }

  static int slotPoints(List<int> reels) {
    if (reels.length != 3) return 0;
    if (reels.every((value) => value == 7)) return 100;
    if (reels[0] == reels[1] && reels[1] == reels[2]) return 50;
    if (reels[0] == reels[1] || reels[1] == reels[2] || reels[0] == reels[2]) {
      return 10;
    }
    return 2;
  }

  static int moraWinner(MoraChoice player, MoraChoice computer) {
    if (player == computer) return 0;
    final playerWins =
        (player == MoraChoice.rock && computer == MoraChoice.scissors) ||
        (player == MoraChoice.paper && computer == MoraChoice.rock) ||
        (player == MoraChoice.scissors && computer == MoraChoice.paper);
    return playerWins ? 1 : -1;
  }

  static int cappedPoints(int points) =>
      points.clamp(0, maxPointsPerGame).toInt();
}
