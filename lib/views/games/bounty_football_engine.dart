import 'dart:math';

import 'package:flutter/material.dart';

class BountyTeam {
  const BountyTeam(this.name, this.short, this.multiplier, this.color);
  final String name;
  final String short;
  final int multiplier;
  final Color color;
}

class BountyFootballEngine {
  static const teams = <BountyTeam>[
    BountyTeam('Paris Stars', 'PS', 2, Color(0xFF1565C0)),
    BountyTeam('Munich Reds', 'MR', 5, Color(0xFFC62828)),
    BountyTeam('Manchester Gold', 'MG', 8, Color(0xFFAD1457)),
    BountyTeam('Eagle United', 'EU', 18, Color(0xFF2E7D32)),
    BountyTeam('Falcon City', 'FC', 66, Color(0xFF00838F)),
    BountyTeam('Royal Shield', 'RS', 50, Color(0xFF4527A0)),
    BountyTeam('Cairo Kings', 'CK', 100, Color(0xFFD84315)),
    BountyTeam('Green Lions', 'GL', 88, Color(0xFF1B5E20)),
    BountyTeam('Victory FC', 'VF', 30, Color(0xFFF9A825)),
    BountyTeam('Harbor Blue', 'HB', 20, Color(0xFF283593)),
  ];
  static const chips = [20, 100, 500, 1000, 5000];

  static double weightFor(int multiplier) => 1 / multiplier;

  static int pickWinner(Random random) {
    final total = teams.fold<double>(0, (s, t) => s + weightFor(t.multiplier));
    var roll = random.nextDouble() * total;
    for (var i = 0; i < teams.length; i++) {
      roll -= weightFor(teams[i].multiplier);
      if (roll <= 0) return i;
    }
    return teams.length - 1;
  }

  static int payout(Map<int, int> bets, int winner) =>
      (bets[winner] ?? 0) * teams[winner].multiplier;

  static int totalBet(Map<int, int> bets) =>
      bets.values.fold(0, (s, v) => s + v);
}
