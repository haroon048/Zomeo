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
  final bool mutedByHost;
  final bool chatMuted;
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
  final bool goldenId;
  final int svipTier;
  final String reactionEmoji;
  final DateTime? reactionAt;
  final double speakingLevel;
  final DateTime? speakingAt;
  final List<String> tags;
  final String familyId;

  /// A member whose heartbeat is older than this is treated as gone
  /// (app killed / crashed) even if their doc still says online.
  // 240s with the 90s heartbeat: two missed beats still alive,
  // and half the heartbeat writes/reads of the old 45s/120s pair
  // (Spark quota). Token server + rules thresholds match this.
  static const Duration staleAfter = Duration(seconds: 240);

  const RoomMember({
    required this.uid,
    this.zomeoId = '',
    required this.nickname,
    required this.country,
    required this.level,
    required this.role,
    required this.seatIndex,
    required this.muted,
    this.mutedByHost = false,
    this.chatMuted = false,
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
    this.goldenId = false,
    this.svipTier = 0,
    this.reactionEmoji = '',
    this.reactionAt,
    this.speakingLevel = 0,
    this.speakingAt,
    this.tags = const [],
    this.familyId = '',
  });

  String activeReaction([DateTime? now]) => EmojiReactions.activeEmoji(
    emoji: reactionEmoji,
    at: reactionAt,
    now: now,
  );

  /// Speaking glow broadcast by the speaker's own phone on their
  /// member doc, so every seated/listening user sees the glow even
  /// before their WebRTC peer stats report the remote level.
  bool isSpeakingBroadcastAt(DateTime now) =>
      online &&
      seatIndex >= 0 &&
      !muted &&
      speakingLevel >= 0.01 &&
      speakingAt != null &&
      now.difference(speakingAt!) <= const Duration(milliseconds: 2000);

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
      nickname: data['nickname'] as String? ?? 'Mini Voice Party user',
      country: data['country'] as String? ?? 'PK',
      level: (data['level'] as num?)?.toInt() ?? 1,
      role: data['role'] as String? ?? 'member',
      seatIndex: (data['seatIndex'] as num?)?.toInt() ?? -1,
      muted: (data['muted'] as bool? ?? true) || data['mutedByHost'] == true,
      mutedByHost: data['mutedByHost'] == true,
      chatMuted: data['chatMuted'] as bool? ?? false,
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
      goldenId: data['goldenId'] == true,
      svipTier: ((data['svipTier'] as num?)?.toInt() ?? 0).clamp(0, 5),
      reactionEmoji: data['reactionEmoji'] as String? ?? '',
      reactionAt: _date(data['reactionAt']),
      speakingLevel: ((data['speakingLevel'] as num?)?.toDouble() ?? 0).clamp(
        0.0,
        1.0,
      ),
      speakingAt: _date(data['speakingAt']),
      tags: data['tags'] is List
          ? (data['tags'] as List).map((e) => '$e').toList()
          : const [],
      familyId: data['familyId'] as String? ?? '',
    );
  }
}

/// Shared room-moderation hierarchy used by the profile card and
/// AppState. Firestore rules mirror these ranks, so a lower or equal
/// post can never kick/mute a higher post even if the UI is bypassed.
class RoomModeration {
  static const Duration kickRejoinBlock = Duration(minutes: 10);

  static int rankForRole(String role) {
    final r = role.toLowerCase().replaceAll(' ', '').replaceAll('_', '');
    return switch (r) {
      'superadmin' || 'globalmanager' || 'supervisor' || 'owner' => 100,
      'admin' || 'roomadmin' => 80,
      'moderator' || 'csleader' => 60,
      'host' => 50,
      'cohost' => 45,
      'agency' || 'bd' || 'cs' => 40,
      _ => 0,
    };
  }

  static int rankForTags(Iterable<String> tags) {
    var rank = 0;
    for (final tag in tags) {
      final r = rankForRole(tag);
      if (r > rank) rank = r;
    }
    return rank;
  }

  static bool canModerate({
    required int actorRank,
    required int targetRank,
    required bool isSelf,
  }) => !isSelf && actorRank >= 50 && actorRank > targetRank;

  static String kickBlockMessage(DateTime kickedUntil, {DateTime? now}) {
    final remaining = kickedUntil.difference(now ?? DateTime.now());
    final minutes = remaining.inSeconds <= 0
        ? 0
        : (remaining.inSeconds + 59) ~/ 60;
    if (minutes <= 0) {
      return 'You were removed from this room. Please try joining again.';
    }
    return 'You were removed from this room. '
        'You can join again in $minutes '
        '${minutes == 1 ? 'minute' : 'minutes'}.';
  }
}
