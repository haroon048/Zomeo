import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/emoji_reactions.dart';
import 'equipped_id.dart';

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
    // Tolerant parsing: one legacy field with a wrong type (an
    // equipped frame stored as a map, a level stored as a string)
    // must not throw and kill the whole members stream — that
    // left seats/frames frozen on every other phone.
    String str(String key, [String fallback = '']) {
      final v = data[key];
      return v == null ? fallback : '$v';
    }

    int num_(String key, [int fallback = 0]) {
      final v = data[key];
      if (v is num) return v.toInt();
      return int.tryParse('$v') ?? fallback;
    }

    return RoomMember(
      uid: uid,
      zomeoId: str('zomeoId'),
      nickname: str('nickname', 'Mini Voice Party user'),
      country: str('country', 'PK'),
      level: num_('level', 1),
      role: str('role', 'member'),
      seatIndex: num_('seatIndex', -1),
      muted: data['muted'] != false || data['mutedByHost'] == true,
      mutedByHost: data['mutedByHost'] == true,
      chatMuted: data['chatMuted'] == true,
      online: data['online'] == true,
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
      avatarUrl: str('avatarUrl'),
      avatarPreset: str('avatarPreset'),
      lastSeenAt: _date(data['lastSeenAt']) ?? _date(data['updatedAt']),
      seatSinceAt: _date(data['seatSinceAt']),
      vipTier: num_('vipTier').clamp(0, 8),
      goldenId: data['goldenId'] == true,
      svipTier: num_('svipTier').clamp(0, 5),
      reactionEmoji: str('reactionEmoji'),
      reactionAt: _date(data['reactionAt']),
      speakingLevel: ((data['speakingLevel'] as num?)?.toDouble() ?? 0).clamp(
        0.0,
        1.0,
      ),
      speakingAt: _date(data['speakingAt']),
      tags: data['tags'] is List
          ? (data['tags'] as List).map((e) => '$e').toList()
          : const [],
      familyId: str('familyId'),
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
