import 'package:flutter/material.dart';
import '../data/avatar_presets.dart';
import '../models/app_user.dart';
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
            // Framed seat/chat DPs zoom in so the face fills the
            // frame hole big and clear instead of sitting small in
            // the middle of the photo background (seat No.15
            // photo). Profile/Me must NOT zoom again: the
            // Cloudinary rendition is already a face-centred
            // thumbnail, and the extra 1.5x cropped the head out
            // of the VIP8 hole leaving only chin/chest (Haroon
            // profile + Me photos 22 Dec). No zoom there keeps
            // the whole face centred and clear inside the hole.
            child: Transform.scale(
              scale: profileMode
                  ? 1.0
                  : (framed || ring)
                  ? 1.5
                  : 1.0,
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
    final effectiveFrameId = frameId ?? user.equippedFrameId;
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
