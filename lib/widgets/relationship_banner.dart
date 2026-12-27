import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/relationship_model.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import 'avatar_widget.dart';

AppUser relationshipAppUser(UserProfile profile) => AppUser(
  id: int.tryParse(profile.zomeoId) ?? profile.uid.hashCode.abs() % 100000000,
  uid: profile.uid,
  name: profile.nickname.isEmpty ? 'Mini Voice Party user' : profile.nickname,
  level: profile.level,
  country: profile.country,
  bio: profile.bio,
  avatarUrl: profile.avatarUrl,
  avatarPreset: profile.avatarPreset,
  equippedFrameId: profile.equippedFrameId,
  equippedSeatFrameId: profile.equippedSeatFrameId,
  vipTier: profile.vipTier,
  svipTier: profile.svipTier,
);

/// Exact supplied relationship card artwork (CP / Brother / Sister).
/// The artwork is shown whole, never cropped into a strip: both DPs sit
/// inside the artwork's own transparent circles, names under the DPs and
/// the days counter on the centre ribbon / plaque of the design.
class RelationshipBanner extends StatelessWidget {
  final RelationshipType type;
  final UserProfile owner;
  final UserProfile? partner;
  final int days;
  final bool pending;

  /// True only for an accepted/active relationship. An active
  /// CP whose partner profile is still loading already shows
  /// the CP frame on both DPs; pending/empty never does.
  final bool active;
  final bool profileBanner;
  final VoidCallback? onPartnerTap;

  const RelationshipBanner({
    super.key,
    required this.type,
    required this.owner,
    required this.partner,
    this.days = 0,
    this.pending = false,
    this.active = false,
    this.profileBanner = false,
    this.onPartnerTap,
  });

  ({
    String asset,
    double aspect,
    double artAspect,
    double leftCx,
    double rightCx,
    double cy,
    double hole,
    String moving,
    double movingWidth,
    double movingAspect,
  })
  get _design {
    return switch (type) {
      RelationshipType.cp =>
        profileBanner
            ? (
                asset: 'assets/relationship/cp_profile.webp',
                aspect: 720 / 208,
                artAspect: 720 / 208,
                leftCx: 0.225,
                rightCx: 0.775,
                cy: 0.500,
                hole: 0.1819,
                moving: 'assets/relationship/cp_moving.webp',
                movingWidth: 0.34,
                movingAspect: 308 / 230,
              )
            : (
                // Relationship tab: use the complete CP artwork
                // (the old cp_panel strip cropped the golden
                // circles) inside the same card height/aspect as
                // Brother/Sister. The artwork itself is shown
                // whole and centred, never stretched or cropped;
                // the card background fills the extra height so
                // the DP frames, emblem, Days and the caption
                // below all stay inside their own space.
                asset: 'assets/relationship/cp_profile.webp',
                aspect: 560 / 264,
                artAspect: 720 / 208,
                leftCx: 0.225,
                rightCx: 0.775,
                cy: 0.500,
                hole: 0.1819,
                moving: 'assets/relationship/cp_moving.webp',
                movingWidth: 0.30,
                movingAspect: 308 / 230,
              ),
      RelationshipType.brother => (
        asset: 'assets/relationship/brother_panel.webp',
        aspect: 560 / 264,
        artAspect: 560 / 264,
        leftCx: 0.2446,
        rightCx: 0.7554,
        cy: 0.4697,
        hole: 0.1946,
        moving: 'assets/relationship/brother_moving.webp',
        movingWidth: 0.38,
        movingAspect: 338 / 205,
      ),
      RelationshipType.sister => (
        asset: 'assets/relationship/sister_panel.webp',
        aspect: 560 / 264,
        artAspect: 560 / 264,
        leftCx: 0.2446,
        rightCx: 0.7554,
        cy: 0.5152,
        hole: 0.1946,
        moving: 'assets/relationship/sister_moving.webp',
        movingWidth: 0.36,
        movingAspect: 348 / 270,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final d = _design;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 360.0;
        final height = width / d.aspect;
        final artHeight = width / d.artAspect;
        final hole = width * d.hole;
        return SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (artHeight < height)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: const Color(0xFF8A6414),
                          width: 1.2,
                        ),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF3A1408), Color(0xFF1D0D03)],
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: (height - artHeight) / 2,
                height: artHeight,
                child: IgnorePointer(
                  child: Image.asset(d.asset, fit: BoxFit.fill),
                ),
              ),
              // Supplied moving emblem (CP heart / Brother fist /
              // Sister girls, exact video art, black keyed out,
              // watermark cropped) glowing/moving in the centre
              // between the two DPs, over the card's static centre.
              if (!(MediaQuery.maybeOf(context)?.disableAnimations ?? false))
                Positioned(
                  left: width / 2 - width * d.movingWidth / 2,
                  top:
                      d.cy * height -
                      (width * d.movingWidth / d.movingAspect) / 2,
                  width: width * d.movingWidth,
                  height: width * d.movingWidth / d.movingAspect,
                  child: IgnorePointer(
                    child: Image.asset(
                      d.moving,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              // DPs above the card artwork so the frame (CP
              // matching frame on an active CP card, otherwise
              // each ID's equipped frame) shows whole around the
              // DP, not hidden under the card art.
              _dp(owner, null, d.leftCx * width, d.cy * height, hole),
              _dp(
                partner,
                onPartnerTap,
                d.rightCx * width,
                d.cy * height,
                hole,
              ),
              _name(owner, d.leftCx * width, d.cy * height + hole / 2, width),
              _name(
                partner,
                d.rightCx * width,
                d.cy * height + hole / 2,
                width,
              ),
              _days(width, height),
            ],
          ),
        );
      },
    );
  }

  Widget _dp(
    UserProfile? profile,
    VoidCallback? onTap,
    double cx,
    double cy,
    double hole,
  ) {
    final size = hole;
    return Positioned(
      left: cx - size / 2,
      top: cy - size / 2,
      width: size,
      height: size,
      child: InkWell(
        onTap: profile == null ? null : onTap,
        customBorder: const CircleBorder(),
        child: profile == null && _cpFrame
            ? OverflowBox(
                maxWidth: size * 1.62,
                maxHeight: size * 1.62,
                child: AvatarWidget(
                  user: AppUser(
                    id: 0,
                    uid: '',
                    name: 'CP',
                    level: 1,
                    country: 'PK',
                    bio: '',
                  ),
                  size: size,
                  framed: true,
                  frameId: 'cp-matching-frame',
                ),
              )
            : profile == null
            ? Container(
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF2A1A05),
                ),
                child: Icon(
                  Icons.person_add_alt_1_outlined,
                  color: const Color(0xFFFFD66B),
                  size: size * 0.42,
                ),
              )
            // The frame on each ID shows here too, around the DP
            // inside the card's own circle. AvatarWidget
            // size is the DP diameter; the OverflowBox gives the
            // frame art its full 1.62x box so it is not shrunk
            // into the hole. No frame equipped: plain DP / tier
            // frame exactly as on the profile.
            : OverflowBox(
                maxWidth: size * 1.62,
                maxHeight: size * 1.62,
                child: AvatarWidget(
                  user: relationshipAppUser(profile),
                  size: size,
                  framed: true,
                  // CP card/profile banner: the supplied CP
                  // matching frame is set on BOTH DPs, above any
                  // equipped frame (Haroon, 26 Dec: relationship
                  // mein CP walay frame set nahi kiya). Only for
                  // an accepted CP with a real partner; pending
                  // or empty slot keeps the equipped frame, and
                  // Brother/Sister keep their own equipped frame
                  // plus their exact centre emblem.
                  frameId: _cpFrame ? 'cp-matching-frame' : null,
                ),
              ),
      ),
    );
  }

  bool get _cpFrame => type == RelationshipType.cp && active && !pending;

  Widget _name(
    UserProfile? profile,
    double cx,
    double holeBottom,
    double width,
  ) {
    final name = profile == null || profile.nickname.trim().isEmpty
        ? 'Waiting'
        : profile.nickname.trim();
    final pillWidth = width * 0.30;
    return Positioned(
      left: cx - pillWidth / 2,
      top: holeBottom - 16,
      width: pillWidth,
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFC99A2E), width: 0.8),
            ),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                11.5,
                weight: FontWeight.w900,
                color: profile == null
                    ? const Color(0xFFB8A77A)
                    : const Color(0xFFFFE6A3),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _days(double width, double height) {
    final top = switch (type) {
      RelationshipType.cp => height * (profileBanner ? 0.68 : 0.635),
      RelationshipType.brother => height * 0.74,
      RelationshipType.sister => height * 0.80,
    };
    return Positioned(
      left: width * 0.36,
      width: width * 0.28,
      top: top,
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              pending ? 'Pending' : '$days',
              maxLines: 1,
              style:
                  AppTheme.display(
                    pending ? 12 : (height * 0.15).clamp(11.0, 15.0),
                    color: const Color(0xFFFFE6A3),
                  ).copyWith(
                    shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
                  ),
            ),
            if (!pending)
              Text(
                'Days',
                maxLines: 1,
                style:
                    AppTheme.body(
                      9.5,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFE6A3),
                    ).copyWith(
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 4),
                      ],
                    ),
              ),
          ],
        ),
      ),
    );
  }
}
