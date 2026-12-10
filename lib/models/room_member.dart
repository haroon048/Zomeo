class RoomMember {
  final String uid;
  final String nickname;
  final String country;
  final int level;
  final String role;
  final int seatIndex;
  final bool muted;
  final bool online;
  final String equippedFrameId;
  final String equippedSeatFrameId;
  final String equippedMicWaveId;
  final String equippedVehicleId;
  final String avatarUrl;
  final String avatarPreset;

  const RoomMember({
    required this.uid,
    required this.nickname,
    required this.country,
    required this.level,
    required this.role,
    required this.seatIndex,
    required this.muted,
    required this.online,
    this.equippedFrameId = '',
    this.equippedSeatFrameId = '',
    this.equippedMicWaveId = '',
    this.equippedVehicleId = '',
    this.avatarUrl = '',
    this.avatarPreset = '',
  });

  factory RoomMember.fromMap(String uid, Map<String, dynamic> data) {
    return RoomMember(
      uid: uid,
      nickname: data['nickname'] as String? ?? 'Zomeo user',
      country: data['country'] as String? ?? 'PK',
      level: (data['level'] as num?)?.toInt() ?? 1,
      role: data['role'] as String? ?? 'member',
      seatIndex: (data['seatIndex'] as num?)?.toInt() ?? -1,
      muted: data['muted'] as bool? ?? true,
      online: data['online'] as bool? ?? false,
      equippedFrameId: data['equippedFrameId'] as String? ?? '',
      equippedSeatFrameId: data['equippedSeatFrameId'] as String? ?? '',
      equippedMicWaveId: data['equippedMicWaveId'] as String? ?? '',
      equippedVehicleId: data['equippedVehicleId'] as String? ?? '',
      avatarUrl: data['avatarUrl'] as String? ?? '',
      avatarPreset: data['avatarPreset'] as String? ?? '',
    );
  }
}
