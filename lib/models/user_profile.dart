import 'equipped_id.dart';

class UserProfile {
  final String uid;
  final String email;
  final String nickname;
  final String gender;
  final String country;
  final String dateOfBirth;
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
  final String hierarchyRole;
  final String hierarchyParentUid;
  final String hierarchyParentRole;
  final String currentRoomId;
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
    this.dateOfBirth = '',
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
    this.hierarchyRole = '',
    this.hierarchyParentUid = '',
    this.hierarchyParentRole = '',
    this.currentRoomId = '',
    this.vipTier = 0,
    this.svipTier = 0,
    this.goldenId = false,
    this.profileComplete = false,
    this.settings = const {},
  });

  UserProfile copyWith({
    String? nickname,
    String? gender,
    String? country,
    String? dateOfBirth,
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
    gender: gender ?? this.gender,
    country: country ?? this.country,
    dateOfBirth: dateOfBirth ?? this.dateOfBirth,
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
    hierarchyRole: hierarchyRole,
    hierarchyParentUid: hierarchyParentUid,
    hierarchyParentRole: hierarchyParentRole,
    vipTier: vipTier,
    svipTier: svipTier,
    goldenId: goldenId,
    profileComplete: profileComplete ?? this.profileComplete,
  );

  static const Map<String, String> countryOptions = {
    'PK': 'Pakistan',
    'IN': 'India',
    'BD': 'Bangladesh',
    'AF': 'Afghanistan',
    'AE': 'UAE',
    'SA': 'Saudi Arabia',
    'QA': 'Qatar',
    'KW': 'Kuwait',
    'OM': 'Oman',
    'TR': 'Turkey',
    'GB': 'United Kingdom',
    'US': 'United States',
    'CA': 'Canada',
    'MY': 'Malaysia',
    'ID': 'Indonesia',
    'NP': 'Nepal',
    'LK': 'Sri Lanka',
  };

  String get countryLabel =>
      countryOptions[country.trim().toUpperCase()] ??
      (country.trim().isEmpty ? 'Country not set' : country.trim());

  DateTime? get birthDate => DateTime.tryParse(dateOfBirth.trim());

  int get ageYears {
    final dob = birthDate;
    if (dob == null) return age;
    final now = DateTime.now();
    var years = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      years--;
    }
    return years < 0 ? 0 : years;
  }

  String get birthdayLabel {
    final dob = birthDate;
    if (dob == null) return 'Birthday not set';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${dob.day} ${months[dob.month - 1]} ${dob.year}';
  }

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
      (nickname.trim().length < 2 ||
          gender.trim().isEmpty ||
          country.trim().isEmpty ||
          birthDate == null);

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
      country: str('country', 'PK').toUpperCase(),
      dateOfBirth: str('dateOfBirth'),
      level: num_('level', 1),
      bio: str('bio', 'New to Mini Voice Party.'),
      isAnonymous: data['isAnonymous'] == true,
      avatarUrl: str('avatarUrl'),
      familyId: str('familyId'),
      // Legacy equipped values (map/list/asset path/name) and
      // legacy field names resolve to the same catalog id, so
      // the frame the owner sees is the frame everyone sees.
      equippedFrameId: equippedIdFromMap(data, const [
        'equippedFrameId',
        'equippedFrame',
        'frameId',
      ]),
      equippedSeatFrameId: equippedIdFromMap(data, const [
        'equippedSeatFrameId',
        'equippedSeatFrame',
        'seatFrameId',
      ]),
      equippedMicWaveId: equippedIdFromMap(data, const [
        'equippedMicWaveId',
        'equippedMicWave',
        'micWaveId',
      ]),
      equippedVehicleId: equippedIdFromMap(data, const [
        'equippedVehicleId',
        'equippedVehicle',
        'vehicleId',
      ]),
      equippedEntryId: equippedIdFromMap(data, const [
        'equippedEntryId',
        'equippedEntry',
        'entryId',
      ]),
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
      hierarchyRole: str('hierarchyRole'),
      hierarchyParentUid: str('hierarchyParentUid'),
      hierarchyParentRole: str('hierarchyParentRole'),
      currentRoomId: str('currentRoomId'),
      vipTier: num_('vipTier').clamp(0, 8),
      svipTier: num_('svipTier').clamp(0, 5),
      goldenId: data['goldenId'] == true,
      // Legacy accounts completed setup before this flag existed:
      // a real nickname + gender already means setup is done.
      // An explicit false means the one-time setup is still
      // pending, even if nickname/gender were saved earlier.
      // Legacy documents without the flag and with nickname +
      // gender are already complete and must not be asked again.
      profileComplete:
          data['profileComplete'] == true ||
          (!data.containsKey('profileComplete') &&
              nickname.trim().length >= 2 &&
              gender.trim().isNotEmpty),
    );
  }
}
