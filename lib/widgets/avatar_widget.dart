import 'package:flutter/material.dart';
import '../data/avatar_presets.dart';
import '../models/app_user.dart';
import '../models/equipped_id.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import 'decoration_frame.dart';
import 'vip_decor.dart';

class AvatarWidget extends StatelessWidget {
  final AppUser user;
  final double size;
  final bool ring;
  final bool framed;
  final bool showTierFrame;
  final bool seatMode;
  final bool profileMode;
  final String? frameId;
  final int svipTier;
  final bool speaking;
  final bool muted;
  final double level;

  /// One frame at a time, in this order everywhere: the frame
  /// equipped on the ID, then an equipped seat frame, then the
  /// CP matching frame (only when both CP partners are seated
  /// together), then SVIP, then VIP (the tier frames are drawn
  /// by [AvatarWidget] itself when this returns ''). An unknown
  /// legacy id never blocks the tier frame below it.
  static String resolveFrameId({
    String equippedFrameId = '',
    String equippedSeatFrameId = '',
    bool cpTogether = false,
  }) {
    final equipped = normalizeEquippedId(equippedFrameId);
    if (equipped.isNotEmpty &&
        AnimatedDecorationFrame.isSuppliedFrame(equipped)) {
      return equipped;
    }
    final seat = normalizeEquippedId(equippedSeatFrameId);
    if (seat.isNotEmpty && AnimatedDecorationFrame.isSuppliedFrame(seat)) {
      return seat;
    }
    if (cpTogether) return 'cp-matching-frame';
    return '';
  }

  /// CP heart badge on a seat: shown when both partners are
  /// seated together but an equipped/seat frame (higher priority
  /// than CP) is the frame actually drawn, so the couple still
  /// reads as CP. When the CP frame itself is drawn its own
  /// heart art shows and no badge is stacked.
  static bool showCpHeart({
    String equippedFrameId = '',
    String equippedSeatFrameId = '',
    bool cpTogether = false,
  }) {
    if (!cpTogether) return false;
    final resolved = resolveFrameId(
      equippedFrameId: equippedFrameId,
      equippedSeatFrameId: equippedSeatFrameId,
      cpTogether: cpTogether,
    );
    return resolved.isNotEmpty && resolved != 'cp-matching-frame';
  }

  const AvatarWidget({
    super.key,
    required this.user,
    this.size = 48,
    this.ring = false,
    this.framed = false,
    this.showTierFrame = true,
    this.seatMode = false,
    this.profileMode = false,
    this.frameId,
    this.svipTier = 0,
    this.speaking = false,
    this.muted = false,
    this.level = 0,
  });

  @override
  Widget build(BuildContext context) {
    final index = AvatarPresets.indexFor(user.avatarPreset, user.id);
    final gradient = AvatarPresets.gradients[index];
    final hasPreset = user.avatarPreset.isNotEmpty;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        shape: BoxShape.circle,
      ),
      child: hasPreset
          ? Icon(
              AvatarPresets.icons[index],
              color: Colors.white,
              size: size * 0.48,
            )
          : Text(
              user.initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.38,
              ),
            ),
    );
    // Decode at the physical pixel size (logical size x device
    // pixel ratio, min 3x) so seat/profile DPs stay sharp instead
    // of being upscaled from a small cached bitmap.
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 3;
    // Request a generously sized, best-quality rendition: seat/chat
    // DPs are small on screen but sit inside detailed frames, and a
    // small cached bitmap looked dhundla/blurry there. Old uploads
    // also benefit because Cloudinary re-renders from the original.
    final decodePx = (size * (dpr < 6 ? 6 : dpr)).round().clamp(384, 720);
    final circle = CloudinaryService.isValidAvatarUrl(user.avatarUrl)
        ? ClipOval(
            // Key by URL so a changed DP swaps the image at once
            // instead of reusing the old element/cache entry.
            // No extra zoom anywhere (Haroon photo 24 Dec, VIP8
            // seat): the Cloudinary rendition is already a
            // face-centred thumbnail, and the old 1.5x zoom cut
            // the head off at the crown leaving chin/hoodie in
            // the hole. Scale 1.0 fits the whole face centred
            // and clear inside the frame hole, seat and profile.
            child: Transform.scale(
              scale: 1.0,
              child: Image.network(
                key: ValueKey(user.avatarUrl),
                CloudinaryService.sharpAvatarUrl(user.avatarUrl),
                width: size,
                height: size,
                cacheWidth: decodePx,
                cacheHeight: decodePx,
                filterQuality: FilterQuality.high,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : fallback,
              ),
            ),
          )
        : fallback;
    // Priority everywhere: an explicit valid frame (CP card /
    // ranking override, Dress preview) first, then the frame
    // equipped on the ID, then an equipped seat frame, then
    // SVIP, then VIP below. Before, only equippedFrameId was
    // read here, so a seat-frame-only ID showed its tier frame
    // (or plain DP) on profile, chat, Home and every list while
    // the mic seat showed the seat frame. An empty or unknown
    // legacy override never blocks the equipped/seat frame.
    final overrideFrameId = normalizeEquippedId(frameId ?? '');
    final effectiveFrameId =
        overrideFrameId.isNotEmpty &&
            AnimatedDecorationFrame.isSuppliedFrame(overrideFrameId)
        ? overrideFrameId
        : resolveFrameId(
            equippedFrameId: user.equippedFrameId,
            equippedSeatFrameId: user.equippedSeatFrameId,
          );
    final effectiveSvip = svipTier > 0 ? svipTier : user.svipTier;
    // One frame at a time, and the frame the user actually
    // equipped wins: SVIP used to override the equipped frame
    // everywhere, so equipping Owner/CS/etc. on an SVIP account
    // still showed the SVIP frame on the seat and the equipped
    // frame never looked set. Room mic seats pass
    // showTierFrame: false (Haroon, 22 Dec): VIP/SVIP frames
    // belong on the ID/profile, never on the seat; the seat
    // shows only the equipped seat frame, otherwise plain DP.
    if ((framed || ring) &&
        effectiveFrameId.isNotEmpty &&
        AnimatedDecorationFrame.isSuppliedFrame(effectiveFrameId)) {
      return AnimatedDecorationFrame(
        frameId: effectiveFrameId,
        size: size,
        seatMode: seatMode,
        profileMode: profileMode,
        child: circle,
      );
    }
    if (showTierFrame && (framed || ring) && SvipDecor.isValid(effectiveSvip)) {
      return SvipFrameOverlay(
        tier: effectiveSvip,
        size: size,
        speaking: speaking,
        muted: muted,
        level: level,
        seatMode: seatMode,
        profileMode: profileMode,
        child: circle,
      );
    }
    if (showTierFrame &&
        (framed || ring) &&
        user.vipTier >= 1 &&
        user.vipTier <= 8) {
      return VipFrameOverlay(
        tier: user.vipTier,
        size: size,
        seatMode: seatMode,
        profileMode: profileMode,
        child: circle,
      );
    }
    if (!ring) return circle;
    return Container(
      width: size + 4,
      height: size + 4,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.gold, width: 2),
      ),
      child: circle,
    );
  }
}
