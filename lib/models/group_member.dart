class GroupMember {
  final String uid;
  final String nickname;
  final String country;
  final int level;
  final String role;
  final String lastCheckInDate;
  final int checkInCount;
  final String avatarUrl;

  const GroupMember({
    required this.uid,
    required this.nickname,
    required this.country,
    required this.level,
    required this.role,
    this.lastCheckInDate = '',
    this.checkInCount = 0,
    this.avatarUrl = '',
  });

  factory GroupMember.fromMap(String uid, Map<String, dynamic> data) {
    return GroupMember(
      uid: uid,
      nickname: data['nickname'] as String? ?? 'Mini Voice Party user',
      country: data['country'] as String? ?? 'PK',
      level: (data['level'] as num?)?.toInt() ?? 1,
      role: data['role'] as String? ?? 'member',
      lastCheckInDate: data['lastCheckInDate'] as String? ?? '',
      checkInCount: (data['checkInCount'] as num?)?.toInt() ?? 0,
      avatarUrl: data['avatarUrl'] as String? ?? '',
    );
  }
}
