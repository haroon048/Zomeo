class UserProfile {
  final String uid;
  final String email;
  final String nickname;
  final String gender;
  final String country;
  final int level;
  final String bio;
  final bool isAnonymous;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.nickname,
    required this.gender,
    required this.country,
    required this.level,
    required this.bio,
    required this.isAnonymous,
  });

  bool get needsSetup => nickname.trim().length < 2 || gender.trim().isEmpty;

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      email: data['email'] as String? ?? '',
      nickname: data['nickname'] as String? ?? '',
      gender: data['gender'] as String? ?? '',
      country: data['country'] as String? ?? 'PK',
      level: data['level'] as int? ?? 1,
      bio: data['bio'] as String? ?? 'New to Zomeo.',
      isAnonymous: data['isAnonymous'] as bool? ?? false,
    );
  }
}
