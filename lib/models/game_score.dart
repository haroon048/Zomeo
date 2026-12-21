class GameScore {
  final String uid;
  final String nickname;
  final String country;
  final int level;
  final int totalPoints;
  final int gamesPlayed;
  final int wins;
  final DateTime? updatedAt;

  const GameScore({
    required this.uid,
    required this.nickname,
    this.country = 'PK',
    this.level = 1,
    this.totalPoints = 0,
    this.gamesPlayed = 0,
    this.wins = 0,
    this.updatedAt,
  });

  factory GameScore.fromMap(String uid, Map<String, dynamic> data) {
    final updated = data['updatedAt'];
    return GameScore(
      uid: uid,
      nickname: data['nickname'] as String? ?? 'Zomeo user',
      country: data['country'] as String? ?? 'PK',
      level: (data['level'] as num?)?.toInt() ?? 1,
      totalPoints: (data['totalPoints'] as num?)?.toInt() ?? 0,
      gamesPlayed: (data['gamesPlayed'] as num?)?.toInt() ?? 0,
      wins: (data['wins'] as num?)?.toInt() ?? 0,
      updatedAt: updated is DateTime ? updated : null,
    );
  }
}
