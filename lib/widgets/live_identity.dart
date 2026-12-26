import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/user_profile.dart';
import '../services/relationship_service.dart';
import 'avatar_widget.dart';

/// Avatar that follows the live `users/{uid}` document.
///
/// Several lists (rankings, family, blocked, moments, private
/// chat) only carry a snapshot of a user taken when the row was
/// created, so an equipped/unequipped frame, a panel-granted
/// official frame or a new DP never reached those rows on the
/// other phone. This widget renders the caller's snapshot while
/// the profile loads (or if it cannot load), then the live
/// profile exactly — including an empty equipped frame after an
/// unequip/removal, which must not fall back to the snapshot.
class LiveProfileAvatar extends StatefulWidget {
  final String uid;
  final AppUser fallback;
  final double size;
  final bool ring;
  final bool framed;
  final bool showTierFrame;
  final bool seatMode;
  final bool profileMode;

  /// Frame forced over the equipped one (CP matching frame on an
  /// active CP card / ranking). Null = equipped > SVIP > VIP.
  final String? frameIdOverride;

  /// Tier floors for the signed-in user, whose inventory tier can
  /// be ahead of the profile document for a moment after buying.
  final int vipTierFloor;
  final int svipTierFloor;
  final bool speaking;
  final bool muted;
  final double level;

  const LiveProfileAvatar({
    super.key,
    required this.uid,
    required this.fallback,
    this.size = 48,
    this.ring = false,
    this.framed = false,
    this.showTierFrame = true,
    this.seatMode = false,
    this.profileMode = false,
    this.frameIdOverride,
    this.vipTierFloor = 0,
    this.svipTierFloor = 0,
    this.speaking = false,
    this.muted = false,
    this.level = 0,
  });

  /// The user to draw for a loaded [profile]: live identity
  /// exactly, with only the numeric id / level taken from the
  /// caller's snapshot when the profile has none.
  static AppUser userForProfile(
    UserProfile profile,
    AppUser fallback, {
    int vipTierFloor = 0,
    int svipTierFloor = 0,
  }) {
    final vip = profile.vipTier.clamp(0, 8);
    final svip = profile.svipTier.clamp(0, 5);
    return AppUser(
      id: int.tryParse(profile.zomeoId) ?? fallback.id,
      uid: profile.uid,
      name: profile.nickname.isEmpty ? fallback.name : profile.nickname,
      level: fallback.level,
      country: profile.country,
      bio: profile.bio,
      muted: fallback.muted,
      equippedFrameId: profile.equippedFrameId,
      equippedSeatFrameId: profile.equippedSeatFrameId,
      equippedMicWaveId: profile.equippedMicWaveId,
      equippedVehicleId: profile.equippedVehicleId,
      equippedEntryId: profile.equippedEntryId,
      avatarPreset: profile.avatarPreset,
      avatarUrl: profile.avatarUrl,
      vipTier: vip > vipTierFloor ? vip : vipTierFloor,
      svipTier: svip > svipTierFloor ? svip : svipTierFloor,
      goldenId: profile.goldenId,
      zomeoId: profile.zomeoId,
      tags: profile.tags,
    );
  }

  @override
  State<LiveProfileAvatar> createState() => _LiveProfileAvatarState();
}

class _LiveProfileAvatarState extends State<LiveProfileAvatar> {
  Stream<UserProfile?>? _stream;
  String _streamUid = '';

  Stream<UserProfile?>? _profileStream() {
    if (widget.uid.isEmpty || Firebase.apps.isEmpty) return null;
    if (_stream == null || _streamUid != widget.uid) {
      _streamUid = widget.uid;
      _stream = RelationshipService().profileStream(widget.uid);
    }
    return _stream;
  }

  Widget _avatar(AppUser user) => AvatarWidget(
    user: user,
    size: widget.size,
    ring: widget.ring,
    framed: widget.framed,
    showTierFrame: widget.showTierFrame,
    seatMode: widget.seatMode,
    profileMode: widget.profileMode,
    frameId: widget.frameIdOverride,
    svipTier: user.svipTier,
    speaking: widget.speaking,
    muted: widget.muted,
    level: widget.level,
  );

  @override
  Widget build(BuildContext context) {
    final stream = _profileStream();
    if (stream == null) return _avatar(widget.fallback);
    return StreamBuilder<UserProfile?>(
      stream: stream,
      builder: (context, snapshot) {
        final profile = snapshot.data;
        if (profile == null) return _avatar(widget.fallback);
        return _avatar(
          LiveProfileAvatar.userForProfile(
            profile,
            widget.fallback,
            vipTierFloor: widget.vipTierFloor,
            svipTierFloor: widget.svipTierFloor,
          ),
        );
      },
    );
  }
}
