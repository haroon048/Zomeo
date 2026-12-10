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
  final String avatarPreset;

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
    this.avatarPreset = '',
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
    avatarPreset: avatarPreset,
  );

  String get initials => name.length >= 2
      ? name.substring(0, 2).toUpperCase()
      : name.toUpperCase();
}
