class AppUser {
  final int id;
  final String uid;
  final String name;
  final int level;
  final String country;
  final String bio;
  bool muted;
  final String equippedFrameId;
  final String equippedSeatFrameId;
  final String equippedMicWaveId;
  final String equippedVehicleId;
  final String equippedEntryId;
  final String avatarPreset;
  final String avatarUrl;
  final int vipTier;
  final int svipTier;
  final bool goldenId;
  final String zomeoId;
  final String reactionEmoji;
  final DateTime? reactionAt;
  final List<String> tags;

  AppUser({
    required this.id,
    this.uid = '',
    required this.name,
    required this.level,
    required this.country,
    required this.bio,
    this.muted = false,
    this.equippedFrameId = '',
    this.equippedSeatFrameId = '',
    this.equippedMicWaveId = '',
    this.equippedVehicleId = '',
    this.equippedEntryId = '',
    this.avatarPreset = '',
    this.avatarUrl = '',
    this.vipTier = 0,
    this.svipTier = 0,
    this.goldenId = false,
    this.zomeoId = '',
    this.reactionEmoji = '',
    this.reactionAt,
    this.tags = const [],
  });

  AppUser copy() => AppUser(
    id: id,
    uid: uid,
    name: name,
    level: level,
    country: country,
    bio: bio,
    muted: muted,
    equippedFrameId: equippedFrameId,
    equippedSeatFrameId: equippedSeatFrameId,
    equippedMicWaveId: equippedMicWaveId,
    equippedVehicleId: equippedVehicleId,
    equippedEntryId: equippedEntryId,
    avatarPreset: avatarPreset,
    avatarUrl: avatarUrl,
    vipTier: vipTier,
    svipTier: svipTier,
    goldenId: goldenId,
    zomeoId: zomeoId,
    reactionEmoji: reactionEmoji,
    reactionAt: reactionAt,
    tags: tags,
  );

  AppUser copyWith({
    String? name,
    String? bio,
    bool? muted,
    String? equippedFrameId,
    String? equippedSeatFrameId,
    String? equippedMicWaveId,
    String? equippedVehicleId,
    String? equippedEntryId,
    String? avatarPreset,
    String? avatarUrl,
    String? reactionEmoji,
    DateTime? reactionAt,
  }) => AppUser(
    id: id,
    uid: uid,
    name: name ?? this.name,
    level: level,
    country: country,
    bio: bio ?? this.bio,
    muted: muted ?? this.muted,
    equippedFrameId: equippedFrameId ?? this.equippedFrameId,
    equippedSeatFrameId: equippedSeatFrameId ?? this.equippedSeatFrameId,
    equippedMicWaveId: equippedMicWaveId ?? this.equippedMicWaveId,
    equippedVehicleId: equippedVehicleId ?? this.equippedVehicleId,
    equippedEntryId: equippedEntryId ?? this.equippedEntryId,
    vipTier: vipTier,
    svipTier: svipTier,
    goldenId: goldenId,
    zomeoId: zomeoId,
    avatarPreset: avatarPreset ?? this.avatarPreset,
    avatarUrl: avatarUrl ?? this.avatarUrl,
    reactionEmoji: reactionEmoji ?? this.reactionEmoji,
    reactionAt: reactionAt ?? this.reactionAt,
    tags: tags,
  );

  String get initials => name.length >= 2
      ? name.substring(0, 2).toUpperCase()
      : name.toUpperCase();
}
