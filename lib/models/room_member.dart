import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/emoji_reactions.dart';

class RoomMember {
  final String uid;
  final String zomeoId;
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
  final String equippedEntryId;
  final String avatarUrl;
  final String avatarPreset;
  final DateTime? lastSeenAt;
  final DateTime? seatSinceAt;
  final int vipTier;
  final String reactionEmoji;
  final DateTime? reactionAt;

  /// A member whose heartbeat is older than this is treated as gone
  /// (app killed / crashed) even if their doc still says online.
  static const Duration staleAfter = Duration(seconds: 75);

  const RoomMember({
    required this.uid,
    this.zomeoId = '',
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
    this.equippedEntryId = '',
    this.avatarUrl = '',
    this.avatarPreset = '',
    this.lastSeenAt,
    this.seatSinceAt,
    this.vipTier = 0,
    this.reactionEmoji = '',
    this.reactionAt,
  });

  String activeReaction([DateTime? now]) => EmojiReactions.activeEmoji(
    emoji: reactionEmoji,
    at: reactionAt,
    now: now,
  );

  bool isStaleAt(DateTime now) {
    if (!online) return true;
    final seen = lastSeenAt;
    if (seen == null) return true;
    return now.difference(seen) > staleAfter;
  }

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  factory RoomMember.fromMap(String uid, Map<String, dynamic> data) {
    return RoomMember(
      uid: uid,
      zomeoId: data['zomeoId']?.toString() ?? '',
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
      equippedEntryId: data['equippedEntryId'] as String? ?? '',
      avatarUrl: data['avatarUrl'] as String? ?? '',
      avatarPreset: data['avatarPreset'] as String? ?? '',
      lastSeenAt: _date(data['lastSeenAt']) ?? _date(data['updatedAt']),
      seatSinceAt: _date(data['seatSinceAt']),
      vipTier: ((data['vipTier'] as num?)?.toInt() ?? 0).clamp(0, 8),
      reactionEmoji: data['reactionEmoji'] as String? ?? '',
      reactionAt: _date(data['reactionAt']),
    );
  }
}
