class BlockedUser {
  final String uid;
  final String nickname;
  final String country;
  final int level;

  const BlockedUser({
    required this.uid,
    required this.nickname,
    required this.country,
    required this.level,
  });

  factory BlockedUser.fromMap(String uid, Map<String, dynamic> data) {
    return BlockedUser(
      uid: uid,
      nickname: data['nickname'] as String? ?? 'Mini Voice Party user',
      country: data['country'] as String? ?? 'PK',
      level: (data['level'] as num?)?.toInt() ?? 1,
    );
  }
}
