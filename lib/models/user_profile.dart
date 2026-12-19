class UserProfile {
  final String uid;
  final String email;
  final String nickname;
  final String gender;
  final String country;
  final int level;
  final String bio;
  final bool isAnonymous;
  final String avatarUrl;
  final String familyId;
  final String equippedFrameId;
  final String equippedSeatFrameId;
  final String equippedMicWaveId;
  final String equippedVehicleId;
  final String equippedEntryId;
  final String avatarPreset;
  final Map<String, dynamic> settings;
  final int age;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.nickname,
    required this.gender,
    required this.country,
    required this.level,
    required this.bio,
    required this.isAnonymous,
    this.avatarUrl = '',
    this.familyId = '',
    this.equippedFrameId = '',
    this.equippedSeatFrameId = '',
    this.equippedMicWaveId = '',
    this.equippedVehicleId = '',
    this.equippedEntryId = '',
    this.avatarPreset = '',
    this.age = 0,
    this.settings = const {},
  });

  UserProfile copyWith({
    String? nickname,
    String? bio,
    String? avatarUrl,
    String? avatarPreset,
    String? familyId,
    String? equippedFrameId,
    String? equippedSeatFrameId,
    String? equippedMicWaveId,
    String? equippedVehicleId,
    String? equippedEntryId,
  }) => UserProfile(
    uid: uid,
    email: email,
    nickname: nickname ?? this.nickname,
    gender: gender,
    country: country,
    level: level,
    bio: bio ?? this.bio,
    isAnonymous: isAnonymous,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    familyId: familyId ?? this.familyId,
    equippedFrameId: equippedFrameId ?? this.equippedFrameId,
    equippedSeatFrameId: equippedSeatFrameId ?? this.equippedSeatFrameId,
    equippedMicWaveId: equippedMicWaveId ?? this.equippedMicWaveId,
    equippedVehicleId: equippedVehicleId ?? this.equippedVehicleId,
    equippedEntryId: equippedEntryId ?? this.equippedEntryId,
    avatarPreset: avatarPreset ?? this.avatarPreset,
    settings: settings,
    age: age,
  );

  /// The single equipped item id for an equip field ('' = none).
  /// Each category holds exactly one id, so equipping a new item
  /// replaces the previous one — decorations never stack.
  String equippedIdFor(String field) => switch (field) {
    'equippedFrameId' => equippedFrameId,
    'equippedSeatFrameId' => equippedSeatFrameId,
    'equippedMicWaveId' => equippedMicWaveId,
    'equippedVehicleId' => equippedVehicleId,
    'equippedEntryId' => equippedEntryId,
    _ => '',
  };

  bool get needsSetup => nickname.trim().length < 2 || gender.trim().isEmpty;

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      email: data['email'] as String? ?? '',
      nickname: data['nickname'] as String? ?? '',
      gender: data['gender'] as String? ?? '',
      country: data['country'] as String? ?? 'PK',
      level: (data['level'] as num?)?.toInt() ?? 1,
      bio: data['bio'] as String? ?? 'New to Zomeo.',
      isAnonymous: data['isAnonymous'] as bool? ?? false,
      avatarUrl: data['avatarUrl'] as String? ?? '',
      familyId: data['familyId'] as String? ?? '',
      equippedFrameId: data['equippedFrameId'] as String? ?? '',
      equippedSeatFrameId: data['equippedSeatFrameId'] as String? ?? '',
      equippedMicWaveId: data['equippedMicWaveId'] as String? ?? '',
      equippedVehicleId: data['equippedVehicleId'] as String? ?? '',
      equippedEntryId: data['equippedEntryId'] as String? ?? '',
      avatarPreset: data['avatarPreset'] as String? ?? '',
      settings: data['settings'] is Map
          ? Map<String, dynamic>.from(data['settings'] as Map)
          : const {},
      age: (data['age'] as num?)?.toInt() ?? 0,
    );
  }
}
