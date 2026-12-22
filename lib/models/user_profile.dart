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
  final String zomeoId;
  final List<String> tags;
  final String agencyId;
  final String bdId;
  final String hostAgencyId;
  final int vipTier;
  final int svipTier;
  final bool goldenId;
  final bool profileComplete;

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
    this.zomeoId = '',
    this.tags = const [],
    this.agencyId = '',
    this.bdId = '',
    this.hostAgencyId = '',
    this.vipTier = 0,
    this.svipTier = 0,
    this.goldenId = false,
    this.profileComplete = false,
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
    bool? profileComplete,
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
    zomeoId: zomeoId,
    tags: tags,
    agencyId: agencyId,
    bdId: bdId,
    hostAgencyId: hostAgencyId,
    vipTier: vipTier,
    svipTier: svipTier,
    goldenId: goldenId,
    profileComplete: profileComplete ?? this.profileComplete,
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

  // Once setup is completed it must never show again, even if a
  // later partial profile load is missing gender/nickname.
  bool get needsSetup =>
      !profileComplete &&
      (nickname.trim().length < 2 || gender.trim().isEmpty);

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    // Tolerant parsing: one legacy field with a wrong type must
    // not kill the whole profile stream (that left ID 0 and no
    // VIP/SVIP/role tags on the profile screen).
    String str(String key, [String fallback = '']) {
      final v = data[key];
      return v == null ? fallback : '$v';
    }

    int num_(String key, [int fallback = 0]) {
      final v = data[key];
      if (v is num) return v.toInt();
      return int.tryParse('$v') ?? fallback;
    }

    final nickname = str('nickname');
    final gender = str('gender');
    return UserProfile(
      uid: uid,
      email: str('email'),
      nickname: nickname,
      gender: gender,
      country: str('country', 'PK'),
      level: num_('level', 1),
      bio: str('bio', 'New to Mini Voice Party.'),
      isAnonymous: data['isAnonymous'] == true,
      avatarUrl: str('avatarUrl'),
      familyId: str('familyId'),
      equippedFrameId: str('equippedFrameId'),
      equippedSeatFrameId: str('equippedSeatFrameId'),
      equippedMicWaveId: str('equippedMicWaveId'),
      equippedVehicleId: str('equippedVehicleId'),
      equippedEntryId: str('equippedEntryId'),
      avatarPreset: str('avatarPreset'),
      settings: data['settings'] is Map
          ? Map<String, dynamic>.from(data['settings'] as Map)
          : const {},
      age: num_('age'),
      zomeoId: str('zomeoId'),
      tags: data['tags'] is List
          ? (data['tags'] as List).map((e) => '$e').toList()
          : const [],
      agencyId: str('agencyId'),
      bdId: str('bdId'),
      hostAgencyId: str('hostAgencyId'),
      vipTier: num_('vipTier').clamp(0, 8),
      svipTier: num_('svipTier').clamp(0, 5),
      goldenId: data['goldenId'] == true,
      // Legacy accounts completed setup before this flag existed:
      // a real nickname + gender already means setup is done.
      profileComplete:
          data['profileComplete'] == true ||
          (nickname.trim().length >= 2 && gender.trim().isNotEmpty),
    );
  }
}
