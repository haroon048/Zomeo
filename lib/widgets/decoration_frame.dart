import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/economy_catalog.dart';
import '../models/store_item.dart';
import 'entry_effect.dart';
import 'tag_glow.dart';

/// Premium decoration system for the Mini Voice Party earning platform.
///
/// Avatar frames are ONLY the supplied real artworks in
/// assets/frames (12 client frames in the store; ADMIN + official
/// frames are grant-only and never sold). Seat frames, mic waves
/// and car previews have no supplied artwork, so they are drawn as
/// premium metallic/glass cosmetics — beveled metal rings, glass
/// capsules and distinct vehicle silhouettes, no cartoon motifs.
class DecorationAnimations {
  static bool enabled = true;
}

enum DecorationMotif {
  goldSeat, // Imperial Gold Seat
  throne, // Ruby Throne
  ocean, // Emerald Crystal Seat
  flower, // Diamond Platinum Seat
  fire, // Phoenix Wave
  rainbow, // Neon Elite Wave
  goldWave, // Imperial Gold Wave
  ice, // Crystal Wave
  iceDragon, // Ice Dragon — blue ice dragon
  royalCrown, // Royal Crown — black-gold crown, scepters, wings
  pagodaDragon, // Pagoda Dragon — silver-blue dragon + pagoda
  whiteFireDragon, // White Fire Dragon
  adminDragon, // ADMIN Dragon — admin only
  dragonSnake, // Dragon Snake
  pagodaGirl, // Pagoda Girl
  twinDragon, // Twin Dragon — black & white
  warriorQueen, // Warrior Queen — queen + horse
  mrsJoker, // MRS JOKER — purple diamond crown, wings, roses
  joker, // JOKER — purple diamond crown, wings, roses
  malikSab, // Malik Sab — golden lions, crown, red gems
  mrsMalik, // Mrs Malik — golden lions, crown, pink gems
  generic,
}

class DecorationStyle {
  final List<Color> colors;
  final DecorationMotif motif;
  const DecorationStyle(this.colors, this.motif);

  static DecorationStyle forItem(StoreItem? item) {
    if (item == null) {
      return const DecorationStyle([
        Color(0xFFD4AF37),
        Color(0xFF7A4D00),
      ], DecorationMotif.generic);
    }
    final motif = switch (item.id) {
      'gold-seat' => DecorationMotif.goldSeat,
      'throne-seat' => DecorationMotif.throne,
      'ocean-seat' => DecorationMotif.ocean,
      'flower-seat' => DecorationMotif.flower,
      'fire-wave' => DecorationMotif.fire,
      'rainbow-wave' => DecorationMotif.rainbow,
      'gold-wave' => DecorationMotif.goldWave,
      'ice-wave' => DecorationMotif.ice,
      'ice-dragon-frame' => DecorationMotif.iceDragon,
      'royal-crown-frame' => DecorationMotif.royalCrown,
      'pagoda-dragon-frame' => DecorationMotif.pagodaDragon,
      'white-fire-dragon-frame' => DecorationMotif.whiteFireDragon,
      'admin-dragon-frame' => DecorationMotif.adminDragon,
      'dragon-snake-frame' => DecorationMotif.dragonSnake,
      'pagoda-girl-frame' => DecorationMotif.pagodaGirl,
      'twin-dragon-frame' => DecorationMotif.twinDragon,
      'warrior-queen-frame' => DecorationMotif.warriorQueen,
      'mrs-joker-frame' => DecorationMotif.mrsJoker,
      'joker-frame' => DecorationMotif.joker,
      'malik-sab-frame' => DecorationMotif.malikSab,
      'mrs-malik-frame' => DecorationMotif.mrsMalik,
      _ => DecorationMotif.generic,
    };
    return DecorationStyle(item.colors, motif);
  }

  static DecorationStyle forId(String id) =>
      forItem(EconomyCatalog.storeItemById(id));
}

// ---------------------------------------------------------------------------
// Palettes — deep jewel + metal, one identity per motif
// ---------------------------------------------------------------------------

class _Pal {
  final Color deep;
  final Color dark;
  final Color primary;
  final Color secondary;
  final Color light;
  final Color accent;
  const _Pal(
    this.deep,
    this.dark,
    this.primary,
    this.secondary,
    this.light,
    this.accent,
  );
}

const _gold = _Pal(
  Color(0xFF2A1A05),
  Color(0xFF7A4D00),
  Color(0xFFD4AF37),
  Color(0xFFF5D76E),
  Color(0xFFFFF3C4),
  Color(0xFFB91C1C),
);
const _ruby = _Pal(
  Color(0xFF2B0714),
  Color(0xFF6D0F2B),
  Color(0xFFC21847),
  Color(0xFFFF5C7A),
  Color(0xFFFFD6DE),
  Color(0xFFF5D76E),
);
const _neon = _Pal(
  Color(0xFF02141F),
  Color(0xFF064E63),
  Color(0xFF00D4FF),
  Color(0xFF7C4DFF),
  Color(0xFFD6F7FF),
  Color(0xFFFFFFFF),
);
const _platinum = _Pal(
  Color(0xFF10131F),
  Color(0xFF3A4356),
  Color(0xFFC0C8D8),
  Color(0xFFEEF2F8),
  Color(0xFFFFFFFF),
  Color(0xFF7DD3FC),
);
const _phoenix = _Pal(
  Color(0xFF260803),
  Color(0xFF7A2403),
  Color(0xFFFF7A18),
  Color(0xFFFFC107),
  Color(0xFFFFE8C2),
  Color(0xFFDC2626),
);
const _emerald = _Pal(
  Color(0xFF04241A),
  Color(0xFF065F46),
  Color(0xFF10B981),
  Color(0xFF6EE7B7),
  Color(0xFFD1FAE5),
  Color(0xFFF5D76E),
);
const _crystal = _Pal(
  Color(0xFF0A1E33),
  Color(0xFF155E8A),
  Color(0xFF38BDF8),
  Color(0xFFBAE6FD),
  Color(0xFFFFFFFF),
  Color(0xFFD4AF37),
);

const _iceDragon = _Pal(
  Color(0xFF04182E),
  Color(0xFF0B4F7A),
  Color(0xFF29B6F6),
  Color(0xFF9BE7FF),
  Color(0xFFFFFFFF),
  Color(0xFF7C4DFF),
);
const _blackGold = _Pal(
  Color(0xFF0A0906),
  Color(0xFF2B2110),
  Color(0xFFD4AF37),
  Color(0xFFF5D76E),
  Color(0xFFFFF3C4),
  Color(0xFFB91C1C),
);
const _silverBlue = _Pal(
  Color(0xFF0A1626),
  Color(0xFF274B73),
  Color(0xFF8FB8DD),
  Color(0xFFDCEEFF),
  Color(0xFFFFFFFF),
  Color(0xFF38BDF8),
);
const _whiteFire = _Pal(
  Color(0xFF1C1410),
  Color(0xFF5C4633),
  Color(0xFFF3E9D7),
  Color(0xFFFFB25E),
  Color(0xFFFFFFFF),
  Color(0xFFFF6D00),
);
const _serpent = _Pal(
  Color(0xFF041F16),
  Color(0xFF0B5C3F),
  Color(0xFF12B981),
  Color(0xFFF5D76E),
  Color(0xFFD1FAE5),
  Color(0xFFDC2626),
);
const _pagodaRose = _Pal(
  Color(0xFF22101E),
  Color(0xFF5C2A4A),
  Color(0xFFE8A0BF),
  Color(0xFF2DD4BF),
  Color(0xFFFFF0F6),
  Color(0xFFF5D76E),
);
const _twin = _Pal(
  Color(0xFF0B0B10),
  Color(0xFF2A2A35),
  Color(0xFF9AA3B2),
  Color(0xFFF5F7FA),
  Color(0xFFFFFFFF),
  Color(0xFFD4AF37),
);
const _mrsJoker = _Pal(
  Color(0xFF1E0533),
  Color(0xFF3B0764),
  Color(0xFFB026FF),
  Color(0xFFF0ABFC),
  Color(0xFFFAE8FF),
  Color(0xFFD4AF37),
);
const _malik = _Pal(
  Color(0xFF2A0505),
  Color(0xFF7A0C1E),
  Color(0xFFD4AF37),
  Color(0xFFF5D76E),
  Color(0xFFFFF3C4),
  Color(0xFFE11D48),
);
const _warrior = _Pal(
  Color(0xFF200A08),
  Color(0xFF6D1F16),
  Color(0xFFC98A3D),
  Color(0xFFF0C987),
  Color(0xFFFFF3E0),
  Color(0xFFDC2626),
);

_Pal _palFor(DecorationMotif motif) => switch (motif) {
  DecorationMotif.goldSeat || DecorationMotif.goldWave => _gold,
  DecorationMotif.throne => _ruby,
  DecorationMotif.rainbow => _neon,
  DecorationMotif.flower => _platinum,
  DecorationMotif.fire => _phoenix,
  DecorationMotif.ocean => _emerald,
  DecorationMotif.ice => _crystal,
  DecorationMotif.iceDragon => _iceDragon,
  DecorationMotif.royalCrown || DecorationMotif.adminDragon => _blackGold,
  DecorationMotif.pagodaDragon => _silverBlue,
  DecorationMotif.whiteFireDragon => _whiteFire,
  DecorationMotif.dragonSnake => _serpent,
  DecorationMotif.pagodaGirl => _pagodaRose,
  DecorationMotif.twinDragon => _twin,
  DecorationMotif.warriorQueen => _warrior,
  DecorationMotif.mrsJoker || DecorationMotif.joker => _mrsJoker,
  DecorationMotif.malikSab || DecorationMotif.mrsMalik => _malik,
  DecorationMotif.generic => _gold,
};

// ---------------------------------------------------------------------------
// Animation driver
// ---------------------------------------------------------------------------

class _AnimatedDecoration extends StatefulWidget {
  final Duration duration;
  final bool animate;
  final Widget Function(BuildContext context, double t) builder;
  const _AnimatedDecoration({
    required this.duration,
    required this.animate,
    required this.builder,
  });

  @override
  State<_AnimatedDecoration> createState() => _AnimatedDecorationState();
}

class _AnimatedDecorationState extends State<_AnimatedDecoration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_AnimatedDecoration oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate ||
        oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
      _sync();
    }
  }

  void _sync() {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (widget.animate && DecorationAnimations.enabled && !reduced) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0.22;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => widget.builder(context, _controller.value),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Public widgets
// ---------------------------------------------------------------------------

/// Avatar frame using ONLY the thirteen supplied frame artworks
/// (12 client frames + ADMIN + 4 official grant-only frames).
/// Each asset keeps its full original art; the per-frame geometry
/// below is the measured hole centre/radius inside that asset, so
/// the avatar sits exactly in the hole (also for asymmetric frames
/// whose hole is right of centre) instead of a generic centred ring.
/// Unknown/old frame ids render the plain avatar: old frames were
/// deleted from the catalog and must not reappear as drawn copies.
class AnimatedDecorationFrame extends StatelessWidget {
  final String frameId;
  final double size;
  final Widget child;
  final bool animate;
  // Mic-seat mode: DP full mic circle, ring on border, art
  // cropped to the seat window (vip_decor _seatClip note).
  final bool seatMode;
  // Profile/Me mode: whole frame inside the reserved box, DP
  // exactly in the hole. Mic seat untouched.
  final bool profileMode;

  const AnimatedDecorationFrame({
    super.key,
    required this.frameId,
    required this.size,
    required this.child,
    this.animate = true,
    this.seatMode = false,
    this.profileMode = false,
  });

  // frameId: (holeCx, holeCy, holeRadius, aspect) as fractions of
  // the asset width/height, measured from the supplied artwork.
  static const _geometry = <String, (double, double, double, double)>{
    'ice-dragon-frame': (0.469, 0.484, 0.297, 1.0435),
    'royal-crown-frame': (0.502, 0.532, 0.263, 1.0752),
    'pagoda-dragon-frame': (0.524, 0.51, 0.354, 1.0),
    'white-fire-dragon-frame': (0.493, 0.516, 0.294, 0.9758),
    'admin-dragon-frame': (0.494, 0.429, 0.279, 1.0084),
    'dragon-snake-frame': (0.537, 0.496, 0.329, 1.0),
    'pagoda-girl-frame': (0.613, 0.499, 0.268, 1.4035),
    'twin-dragon-frame': (0.553, 0.496, 0.366, 1.0375),
    'warrior-queen-frame': (0.719, 0.547, 0.242, 1.0),
    'mrs-joker-frame': (0.499, 0.422, 0.265, 1.0),
    'joker-frame': (0.498, 0.422, 0.268, 1.0),
    'malik-sab-frame': (0.499, 0.451, 0.256, 1.25),
    'mrs-malik-frame': (0.499, 0.476, 0.257, 1.25),
    'crimson-royal-frame': (0.502, 0.532, 0.263, 1.0752),
    'violet-royal-frame': (0.502, 0.532, 0.263, 1.0752),
    'emerald-dragon-frame': (0.469, 0.484, 0.297, 1.0435),
    // Exact supplied 24 Dec frames, hole measured from artwork.
    'black-gold-royal-frame': (0.493, 0.442, 0.312, 0.8335),
    'pink-pearl-royal-frame': (0.511, 0.504, 0.345, 1.0171),
    'cp-matching-frame': (0.5, 0.523, 0.388, 0.9302),
    'official-cs-team-frame': (0.5, 0.492, 0.283, 0.9781),
    'official-assistant-frame': (0.502, 0.48, 0.251, 0.9953),
    'official-cs-frame': (0.503, 0.459, 0.273, 1.0155),
    'official-helpline-frame': (0.5, 0.374, 0.164, 1.0191),
    'global-manager-frame': (0.5000, 0.5000, 0.1700, 2.2177),
    'cs-frame': (0.499, 0.518, 0.345, 0.9154),
    'cs-leader-frame': (0.500, 0.518, 0.314, 0.9490),
    'cs-host-frame': (0.501, 0.513, 0.322, 0.9621),
    'owner-frame': (0.499, 0.487, 0.326, 0.9330),
    'official-frame': (0.500, 0.507, 0.329, 0.8603),
    'assistant-frame': (0.498, 0.476, 0.325, 0.9153),
    'coin-seller-frame': (0.499, 0.502, 0.346, 0.8825),
    // Exact supplied red/gold role frames (Official panel grant).
    'super-admin-frame': (0.500, 0.425, 0.277, 0.896),
    'host-frame': (0.500, 0.425, 0.277, 0.896),
    'admin-frame': (0.500, 0.425, 0.277, 0.896),
    'agency-frame': (0.500, 0.425, 0.277, 0.896),
    'bd-frame': (0.500, 0.425, 0.277, 0.896),
  };

  static bool isSuppliedFrame(String id) => _geometry.containsKey(id);

  /// Exact supplied OFFICIAL frame (panel-grant only, never Store).
  static bool isOfficialFrame(String id) => id == 'official-frame';
  static String assetFor(String id) => 'assets/frames/$id.png';

  @override
  Widget build(BuildContext context) {
    // Constraint-safe centre: the reserved box is size*1.62, but
    // parents (seat cell, list tile, chat card) often give less.
    // The old code still positioned the DP/frame from the full
    // 1.62x box inside the shrunken layout box, shifting the DP
    // down/right out of the frame hole (seat No.6 photo). Shrink
    // the whole frame to the space actually given instead.
    return LayoutBuilder(
      builder: (context, constraints) {
        var eff = size;
        final divW = seatMode ? 1.46 : 1.62;
        final divH = seatMode ? 1.34 : 1.62;
        if (constraints.maxWidth.isFinite) {
          eff = math.min(eff, constraints.maxWidth / divW);
        }
        if (constraints.maxHeight.isFinite) {
          eff = math.min(eff, constraints.maxHeight / divH);
        }
        final framed = _buildFrame(context, eff);
        return profileMode && animate
            ? ProfileFrameMotion(child: framed)
            : framed;
      },
    );
  }

  Widget _buildFrame(BuildContext context, double size) {
    if (frameId == 'global-manager-frame') {
      // The supplied Global Manager art is a wide wings/crown
      // banner with NO transparent hole: layering it over the DP
      // hid the face completely (only the bottom of the DP
      // peeked out). Show the DP large in a gold ring with the
      // exact banner art across the bottom of the ring instead.
      final outer = size * (seatMode ? 1.46 : 1.62);
      final dpD = seatMode ? size : size * 1.08;
      return SizedBox(
        width: outer,
        height: seatMode ? size * 1.34 : outer,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned(
              top: outer * 0.04,
              child: Container(
                width: dpD + 6,
                height: dpD + 6,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFFC107),
                    width: 2.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFC107).withValues(alpha: 0.5),
                      blurRadius: 14,
                    ),
                  ],
                ),
                child: FittedBox(fit: BoxFit.contain, child: child),
              ),
            ),
            Positioned(
              bottom: 0,
              width: outer * 0.98,
              child: IgnorePointer(
                child: Image.asset(
                  'assets/frames/global-manager-frame.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
        ),
      );
    }
    final geo = _geometry[frameId];
    if (geo == null) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: child),
      );
    }
    final (cx, cy, radius, aspect) = geo;
    final style = DecorationStyle.forId(frameId);
    // Reserve real layout space for the art so store cards, seats
    // and profile headers do not clip it or overlap neighbours.
    final outerW = size * (seatMode ? 1.46 : 1.62);
    final outerH = size * (seatMode ? 1.34 : 1.62);
    final outer = outerW;
    // Scale the art so its hole matches the avatar, but keep the
    // WHOLE artwork inside the reserved box: the old 1.12x spill
    // cut the wings/banner off on profile/seat/chat and stuck the
    // DP to the top. Hole centre sits a little below box centre,
    // clamped so the full frame always shows uncut; wide
    // asymmetric art (Warrior Queen / Pagoda Girl / Malik Sab)
    // shifts sideways instead of cropping.
    // Ayome seat look: DP hole is the full mic circle, frame
    // ring on its border, crown/wings/banner spill outside the
    // reserved box. Capping the art inside the box shrank the
    // hole and the face below the empty-seat circle.
    // Same seat balance as vip_decor: 1.46x window inside the
    // 1.59x cell pitch (gap, no overlap), biggest art scaled
    // down so >=82% of its width shows whole-looking instead
    // of the sides being cut flat; DP = frame hole.
    // Profile (Haroon photo 22 Dec): frame up to 1.45x the box
    // and DP 1.22x the hole covered the ring, crown only over
    // the head. Profile fits the WHOLE art in the box
    // (aspect kept) and centres the DP (hole x1.02) on the
    // measured hole centre. Seat untouched.
    final frameW = seatMode
        ? math.min(size / (2 * radius), size * 1.46 / 0.82)
        : profileMode
        ? math.min(outerW, outerH * aspect)
        : math.min(size * 1.02 / (2 * radius), outer * 1.45);
    final frameH = frameW / aspect;
    final holeD = frameW * 2 * radius;
    final avatarD = seatMode
        ? holeD
        : profileMode
        ? holeD * 1.02
        : holeD * 1.22;
    final centerX = seatMode
        ? outerW / 2
        : profileMode
        ? (outerW - frameW) / 2 + cx * frameW
        : (outer / 2).clamp(
            math.min<double>(cx * frameW, outer - (1 - cx) * frameW),
            math.max<double>(cx * frameW, outer - (1 - cx) * frameW),
          );
    final centerY = seatMode
        ? outerH / 2
        : profileMode
        ? (outerH - frameH) / 2 + cy * frameH
        : (outer / 2 + size * 0.05).clamp(
            math.min<double>(cy * frameH, outer - (1 - cy) * frameH),
            math.max<double>(cy * frameH, outer - (1 - cy) * frameH),
          );
    return SizedBox(
      width: outerW,
      height: outerH,
      child: _AnimatedDecoration(
        duration: const Duration(milliseconds: 3200),
        animate: animate,
        builder: (_, t) => Stack(
          clipBehavior: Clip.none,
          children: [
            if (animate)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: PremiumWingGlowPainter(
                      center: Offset(centerX, centerY),
                      radius: avatarD / 2,
                      color: style.colors.isEmpty
                          ? const Color(0xFFFFC107)
                          : style.colors.first,
                      t: t,
                    ),
                  ),
                ),
              ),
            Positioned(
              left: centerX - avatarD / 2,
              top: centerY - avatarD / 2,
              width: avatarD,
              height: avatarD,
              child: FittedBox(fit: BoxFit.contain, child: child),
            ),
            Positioned(
              left: centerX - cx * frameW,
              top: centerY - cy * frameH,
              width: frameW,
              height: frameH,
              child: IgnorePointer(
                // Static art: the old breathing Transform.scale
                // resampled the bitmap every frame (blur) and
                // moved the hole off the DP. Glow/sparkles move.
                // Seat mode crops to the rounded ring window.
                child: _seatWindow(
                  seatMode: seatMode,
                  size: size,
                  holeX: cx * frameW,
                  holeY: cy * frameH,
                  artW: frameW,
                  artH: frameH,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      RepaintBoundary(
                        child: Image.asset(
                          'assets/frames/$frameId.png',
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                      CustomPaint(
                        painter: _AssetSparklePainter(
                          t: t,
                          colors: style.colors,
                          holeCenter: Offset(cx, cy),
                          holeRadius: radius,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _seatWindow({
  required bool seatMode,
  required double size,
  required double holeX,
  required double holeY,
  required double artW,
  required double artH,
  required Widget child,
}) {
  if (!seatMode) return child;
  // Asymmetric window (see vip_decor _seatClip): 1.00x the mic
  // circle above the hole so the crown/top of the frame shows
  // whole, 0.67x below so the banner never covers the name.
  // Width, layout box and DP size unchanged.
  final clipW = size * 1.46;
  final clipTop = size * 1.00;
  final clipH = clipTop + size * 0.67;
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: holeX - clipW / 2,
        top: holeY - clipTop,
        width: clipW,
        height: clipH,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: clipW / 2 - holeX,
                top: clipTop - holeY,
                width: artW,
                height: artH,
                child: child,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Animated shine + sparkles over an asset frame, so the supplied
/// artwork still glows/moves like the animated previews.
class _AssetSparklePainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  final Offset holeCenter;
  final double holeRadius;
  const _AssetSparklePainter({
    required this.t,
    required this.colors,
    required this.holeCenter,
    required this.holeRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      size.width * holeCenter.dx,
      size.height * holeCenter.dy,
    );
    final ringR = size.width * holeRadius * 1.04;
    final pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2);
    // Golden premium halo behind/around the frame art, pulsing so
    // it is clearly visible the moment the frame appears.
    final haloR = ringR * (1.55 + 0.18 * pulse);
    canvas.drawCircle(
      center,
      haloR,
      Paint()
        ..shader = RadialGradient(
          // Transparent centre: the old filled halo sat over the
          // DP and washed the face pale inside the frame.
          colors: [
            Colors.transparent,
            Colors.transparent,
            colors.first.withValues(alpha: 0.18 + 0.14 * pulse),
            const Color(0xFFFFC107).withValues(alpha: 0.12 + 0.10 * pulse),
            Colors.transparent,
          ],
          stops: const [0, 0.52, 0.72, 0.88, 1],
        ).createShader(Rect.fromCircle(center: center, radius: haloR)),
    );
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * (0.016 + 0.008 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.020)
        ..color = const Color(
          0xFFFFC107,
        ).withValues(alpha: 0.55 + 0.35 * pulse),
    );
    final shine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.022
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.95);
    final start = t * math.pi * 2;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringR),
      start,
      0.7,
      false,
      shine,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: ringR),
      start + math.pi,
      0.45,
      false,
      shine..color = colors.first.withValues(alpha: 0.95),
    );
    for (var i = 0; i < 12; i++) {
      final phase = (t + i / 12) % 1;
      final twinkle = math.sin(phase * math.pi);
      if (twinkle <= 0.15) continue;
      final angle = i * math.pi / 6 + 0.4 + t * 0.6;
      final r = ringR * (1.12 + (i % 3) * 0.16);
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      final s = size.width * 0.038 * twinkle;
      final paint = Paint()
        ..color = (i.isEven ? Colors.white : colors.first).withValues(
          alpha: twinkle,
        );
      final path = Path()
        ..moveTo(p.dx, p.dy - s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_AssetSparklePainter old) =>
      old.t != t ||
      old.colors != colors ||
      old.holeCenter != holeCenter ||
      old.holeRadius != holeRadius;
}

/// Seat decoration: dark jewel disc + metal ring + pedestal.
/// On a room seat this is the ONE frame shown; the avatar frame is
/// not layered inside it (see room seat composition).
class SeatDecoration extends StatelessWidget {
  final String seatFrameId;
  final bool speaking;
  final bool animate;
  final double width;
  final double height;
  final Widget child;
  const SeatDecoration({
    super.key,
    required this.seatFrameId,
    required this.child,
    this.speaking = false,
    this.animate = true,
    this.width = 66,
    this.height = 62,
  });

  @override
  Widget build(BuildContext context) => child;
}

/// Equalizer bars under the avatar, themed per mic-wave id.
class MicWaveDecoration extends StatelessWidget {
  final String micWaveId;
  final bool speaking;
  final bool animate;
  final double width;
  final double height;
  const MicWaveDecoration({
    super.key,
    required this.micWaveId,
    required this.speaking,
    this.animate = true,
    this.width = 52,
    this.height = 18,
  });

  @override
  Widget build(BuildContext context) {
    final style = DecorationStyle.forId(micWaveId);
    return SizedBox(
      width: width,
      height: height,
      child: _AnimatedDecoration(
        duration: const Duration(milliseconds: 1100),
        animate: animate,
        builder: (_, t) => CustomPaint(
          painter: _MicWavePainter(style: style, t: t, speaking: speaking),
        ),
      ),
    );
  }
}

/// Expanding glow rings around the seat while speaking.
class MicWaveRings extends StatelessWidget {
  final String micWaveId;
  final bool speaking;
  final bool animate;
  const MicWaveRings({
    super.key,
    required this.micWaveId,
    required this.speaking,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    final style = DecorationStyle.forId(micWaveId);
    return _AnimatedDecoration(
      duration: const Duration(milliseconds: 1700),
      animate: animate,
      builder: (_, t) => CustomPaint(
        painter: _RingPainter(style: style, t: t, speaking: speaking),
      ),
    );
  }
}

/// Store / dress preview for every category, large and fully drawn.
class DecorationPreview extends StatelessWidget {
  final StoreItem item;
  final Widget sampleAvatar;
  final bool animate;

  const DecorationPreview({
    super.key,
    required this.item,
    required this.sampleAvatar,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    switch (item.category) {
      case 'Frame':
        // Store / dress cards show ONLY the frame artwork, fitted
        // whole and centred — no DP inside, nothing cropped. The
        // DP overlay is for room seats and profiles.
        // Contained art rect inside the 116x104 box (2px padding),
        final aspect = AnimatedDecorationFrame._geometry[item.id]?.$4 ?? 1.0;
        var artW = 112.0;
        var artH = artW / aspect;
        if (artH > 100) {
          artH = 100;
          artW = artH * aspect;
        }
        return SizedBox(
          width: 116,
          height: 104,
          child: Stack(
            children: [
              Positioned(
                left: (116 - artW) / 2,
                top: (104 - artH) / 2,
                width: artW,
                height: artH,
                child: _AnimatedDecoration(
                  duration: const Duration(milliseconds: 3200),
                  animate: animate,
                  builder: (_, t) => Transform.scale(
                    scale: 1 + 0.025 * math.sin(t * math.pi * 2),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (animate)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: PremiumWingGlowPainter(
                                  center: Offset(artW / 2, artH / 2),
                                  radius: artW * 0.30,
                                  color: item.colors.isEmpty
                                      ? const Color(0xFFFFC107)
                                      : item.colors.first,
                                  t: t,
                                ),
                              ),
                            ),
                          ),
                        Image.asset(
                          'assets/frames/${item.id}.png',
                          // Full-res HD art: cacheWidth downscale softened it.
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.high,
                          errorBuilder: (_, _, _) => AnimatedDecorationFrame(
                            frameId: item.id,
                            size: 58,
                            animate: animate,
                            child: sampleAvatar,
                          ),
                        ),
                        CustomPaint(
                          painter: _AssetSparklePainter(
                            t: t,
                            colors: item.colors,
                            holeCenter: Offset(
                              AnimatedDecorationFrame._geometry[item.id]?.$1 ??
                                  0.5,
                              AnimatedDecorationFrame._geometry[item.id]?.$2 ??
                                  0.5,
                            ),
                            holeRadius:
                                AnimatedDecorationFrame
                                    ._geometry[item.id]
                                    ?.$3 ??
                                0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case 'Car':
        return _AnimatedCarPreview(item: item, animate: animate);
      case 'Entry':
        return SizedBox(
          width: 120,
          height: 92,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: EntryEffectPreview(effectId: item.id),
          ),
        );
      case 'Mic Wave':
        return SizedBox(
          width: 96,
          height: 88,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: MicWaveRings(
                  micWaveId: item.id,
                  speaking: true,
                  animate: animate,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  sampleAvatar,
                  MicWaveDecoration(
                    micWaveId: item.id,
                    speaking: true,
                    animate: animate,
                    width: 72,
                    height: 20,
                  ),
                ],
              ),
            ],
          ),
        );
      default:
        return SizedBox(
          width: 108,
          height: 88,
          child: _AnimatedDecoration(
            duration: const Duration(seconds: 6),
            animate: animate,
            builder: (_, t) => CustomPaint(
              painter: _PreviewPainter(item: item, t: t),
            ),
          ),
        );
    }
  }
}

/// Store / My Dress car preview: the car actually drives in place —
/// slides side to side, bounces on its suspension, headlight glow
/// pulses and a light trail sweeps under it, the same motion the
/// room entry uses, so the preview shows how it will really look.
class _AnimatedCarPreview extends StatelessWidget {
  final StoreItem item;
  final bool animate;
  const _AnimatedCarPreview({required this.item, required this.animate});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 104,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: _AnimatedDecoration(
          duration: const Duration(milliseconds: 2800),
          animate: animate,
          builder: (_, t) {
            final drive = math.sin(t * math.pi * 2);
            final bounce = math.sin(t * math.pi * 10).abs() * -2.4;
            final glow = 0.55 + 0.45 * math.sin(t * math.pi * 6);
            return Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  bottom: 10,
                  left: 26 + drive * 10,
                  right: 26 - drive * 10,
                  child: Container(
                    height: 5,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.transparent,
                          item.colors.first.withValues(alpha: 0.75 * glow),
                          Colors.transparent,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                // Drive motion only, no zoom/shake: cutout car
                // (no studio background) rolling side to side.
                Transform.translate(
                  offset: Offset(drive * 16, bounce),
                  child: Image.asset(
                    'assets/cars/${item.id}-cut.png',
                    width: 252,
                    height: 100,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => Icon(
                      Icons.directions_car,
                      size: 72,
                      color: item.colors.first,
                    ),
                  ),
                ),
                Positioned(
                  right: 14 + drive * 16,
                  bottom: 30 + bounce,
                  child: IgnorePointer(
                    child: Container(
                      width: 58,
                      height: 17,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.white.withValues(alpha: 0.80 * glow),
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared painting helpers
// ---------------------------------------------------------------------------

/// Rotating metallic sweep used for every premium ring.
Shader _metalSweep(Rect rect, _Pal pal, double t) {
  return SweepGradient(
    transform: GradientRotation(t * math.pi * 2),
    colors: [
      pal.dark,
      pal.primary,
      pal.light,
      pal.secondary,
      pal.dark,
      pal.primary,
      pal.light,
      pal.dark,
    ],
    stops: const [0, 0.18, 0.30, 0.45, 0.58, 0.76, 0.88, 1],
  ).createShader(rect);
}

void _ring(
  Canvas canvas,
  Offset c,
  double r,
  double width,
  _Pal pal,
  double t, {
  double alpha = 1,
}) {
  final rect = Rect.fromCircle(center: c, radius: r);
  // Dark enamel seat under the metal so the ring has depth.
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 1.55
      ..color = pal.deep.withValues(alpha: 0.92 * alpha),
  );
  canvas.drawCircle(
    c,
    r,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = _metalSweep(rect, pal, t),
  );
  // Hairline highlight just inside the metal.
  canvas.drawCircle(
    c,
    r - width * 0.72,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.7, width * 0.16)
      ..color = pal.light.withValues(alpha: 0.75 * alpha),
  );
}

/// Faceted diamond/gem: table, crown facets and a bright core.
void _gem(Canvas canvas, Offset c, double s, Color color, Color light) {
  final top = Offset(c.dx, c.dy - s);
  final right = Offset(c.dx + s * 0.78, c.dy - s * 0.18);
  final bottom = Offset(c.dx, c.dy + s);
  final left = Offset(c.dx - s * 0.78, c.dy - s * 0.18);
  final tableL = Offset(c.dx - s * 0.42, c.dy - s * 0.52);
  final tableR = Offset(c.dx + s * 0.42, c.dy - s * 0.52);
  Path poly(List<Offset> pts) => Path()..addPolygon(pts, true);
  canvas.drawPath(poly([top, right, bottom, left]), Paint()..color = color);
  canvas.drawPath(
    poly([top, tableR, c, tableL]),
    Paint()..color = light.withValues(alpha: 0.9),
  );
  canvas.drawPath(
    poly([left, tableL, c, bottom]),
    Paint()..color = Colors.black.withValues(alpha: 0.22),
  );
  canvas.drawPath(
    poly([right, bottom, c, tableR]),
    Paint()..color = Colors.white.withValues(alpha: 0.28),
  );
  canvas.drawCircle(
    Offset(c.dx - s * 0.2, c.dy - s * 0.34),
    s * 0.13,
    Paint()..color = Colors.white.withValues(alpha: 0.95),
  );
}

// ---------------------------------------------------------------------------
// Seat frame painter — beveled metal ring, no cartoon crest/pedestal.
// The avatar sits inside a polished ring: dark enamel seat, rotating
// metallic sweep, inner bevel light/shadow, knurled outer ticks and a
// small polished nameplate at the bottom. Variants differ by metal
// and ring construction (double ring / gem studs / hairlines), the
// way real platform seat frames differ.
// ---------------------------------------------------------------------------
// Mic wave painters — dark glass capsule, glowing gradient bars with a
// mirrored reflection; speaking rings are thin metallic sweeps.
// ---------------------------------------------------------------------------

class _MicWavePainter extends CustomPainter {
  final DecorationStyle style;
  final double t;
  final bool speaking;
  const _MicWavePainter({
    required this.style,
    required this.t,
    required this.speaking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pal = _palFor(style.motif);
    // Glass capsule behind the bars.
    final capsule = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      Radius.circular(size.height / 2),
    );
    canvas.drawRRect(
      capsule,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(
              pal.primary.withValues(alpha: 0.28),
              const Color(0xFF14101F),
            ),
            const Color(0xFF0B0914),
          ],
        ).createShader(capsule.outerRect),
    );
    canvas.drawRRect(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = _metalSweep(capsule.outerRect, pal, t),
    );
    // Specular streak along the top of the glass.
    canvas.drawLine(
      Offset(size.width * 0.16, size.height * 0.20),
      Offset(size.width * 0.62, size.height * 0.20),
      Paint()
        ..strokeWidth = math.max(0.8, size.height * 0.05)
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.28),
    );

    if (speaking) {
      for (var i = 0; i < 14; i++) {
        final f = i / 13;
        final x = size.width * (0.06 + 0.88 * f);
        final y =
            size.height *
            (0.18 +
                0.58 * ((i * 37 % 10) / 10) +
                0.08 * math.sin((t * 2 + f) * math.pi * 2));
        canvas.drawCircle(
          Offset(x, y),
          0.8 + (i % 3) * 0.45,
          Paint()
            ..color = pal.light.withValues(alpha: 0.75)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
        );
      }
    }
    const bars = 17;
    final barW = size.width / (bars * 2.1);
    final midY = size.height * 0.52;
    for (var i = 0; i < bars; i++) {
      final f = i / (bars - 1);
      final envelope = math.sin(f * math.pi);
      final wave = speaking
          ? 0.30 +
                0.70 * (0.5 + 0.5 * math.sin((t * 2.4 + f * 1.7) * math.pi * 2))
          : 0.26;
      final h = size.height * (0.14 + 0.68 * envelope * wave);
      final x = size.width * (0.10 + 0.80 * f);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, midY), width: barW, height: h),
        Radius.circular(barW / 2),
      );
      // Glow under the bar, then the bar, then its reflection.
      canvas.drawRRect(
        rect,
        Paint()
          ..color = pal.primary.withValues(alpha: speaking ? 0.55 : 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white,
              pal.light,
              pal.primary,
              pal.accent,
              pal.dark,
            ],
            stops: const [0, 0.18, 0.52, 0.82, 1],
          ).createShader(rect.outerRect),
      );
      final refl = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, midY + h / 2 + size.height * 0.10),
          width: barW,
          height: h * 0.28,
        ),
        Radius.circular(barW / 2),
      );
      canvas.drawRRect(
        refl,
        Paint()..color = pal.primary.withValues(alpha: 0.16),
      );
    }
  }

  @override
  bool shouldRepaint(_MicWavePainter old) =>
      old.t != t || old.style != style || old.speaking != speaking;
}

class _RingPainter extends CustomPainter {
  final DecorationStyle style;
  final double t;
  final bool speaking;
  const _RingPainter({
    required this.style,
    required this.t,
    required this.speaking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pal = _palFor(style.motif);
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = math.min(size.width, size.height) / 2;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final r = maxR * (0.58 + 0.42 * phase);
      final alpha = (speaking ? 1.0 : 0.32) * (1 - phase * 0.85);
      final rect = Rect.fromCircle(center: c, radius: r);
      // Metallic sweep stroke, fading as the ring expands.
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7 - phase * 3.5
          ..color = pal.primary.withValues(alpha: alpha * 0.65)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.saveLayer(
        rect.inflate(4),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 - phase * 1.5
          ..shader = _metalSweep(rect, pal, t + i * 0.2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.t != t || old.style != style || old.speaking != speaking;
}

// ---------------------------------------------------------------------------
// Preview painter — showroom plaque for Car / Special / Unique ID.
// Every car id gets its own silhouette (SUV, fastback, sedan, coupe,
// wedge supercar, lamp, swan, starship) in metallic paint with glass,
// chrome trim, detailed wheels, headlight glow and a floor reflection,
// instead of one cartoon sedan recoloured nine times.
// ---------------------------------------------------------------------------

class _PreviewPainter extends CustomPainter {
  final StoreItem item;
  final double t;
  const _PreviewPainter({required this.item, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final motif = DecorationStyle.forItem(item).motif;
    final pal = motif == DecorationMotif.generic
        ? _Pal(
            Color.alphaBlend(
              item.colors.last.withValues(alpha: 0.35),
              const Color(0xFF0D0B1E),
            ),
            item.colors.last,
            item.colors.first,
            Color.lerp(item.colors.first, Colors.white, 0.45)!,
            Colors.white,
            const Color(0xFFD4AF37),
          )
        : _palFor(motif);
    final plaque = RRect.fromRectAndRadius(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      const Radius.circular(14),
    );
    _plaque(canvas, plaque, pal);
    canvas.save();
    canvas.clipRRect(plaque);
    switch (item.category) {
      case 'Car':
        _vehicle(canvas, size, pal);
      case 'Unique ID':
        _idPlate(canvas, size, pal);
      default:
        _relationCard(canvas, size, pal);
    }
    canvas.restore();
    canvas.drawRRect(
      plaque,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..shader = _metalSweep(plaque.outerRect, pal, t),
    );
  }

  /// Dark showroom glass with a spotlight and top specular streak.
  void _plaque(Canvas canvas, RRect plaque, _Pal pal) {
    canvas.drawRRect(
      plaque.shift(const Offset(0, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawRRect(
      plaque,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.55),
          radius: 1.15,
          colors: [
            Color.alphaBlend(
              pal.primary.withValues(alpha: 0.34),
              const Color(0xFF1B1630),
            ),
            const Color(0xFF0C0A18),
          ],
        ).createShader(plaque.outerRect),
    );
    final streak = Path()
      ..moveTo(plaque.left + plaque.width * 0.08, plaque.top)
      ..lineTo(plaque.left + plaque.width * 0.42, plaque.top)
      ..lineTo(plaque.left + plaque.width * 0.20, plaque.bottom)
      ..lineTo(plaque.left + plaque.width * 0.02, plaque.bottom)
      ..close();
    canvas.save();
    canvas.clipRRect(plaque);
    canvas.drawPath(
      streak,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(plaque.outerRect),
    );
    canvas.restore();
  }

  void _floor(Canvas canvas, Size size, _Pal pal, double groundY) {
    // Contact shadow + polished floor line.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, groundY + size.height * 0.035),
        width: size.width * 0.82,
        height: size.height * 0.07,
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawLine(
      Offset(size.width * 0.07, groundY + size.height * 0.055),
      Offset(size.width * 0.93, groundY + size.height * 0.055),
      Paint()
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            pal.primary.withValues(alpha: 0),
            pal.secondary.withValues(alpha: 0.8),
            pal.primary.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, groundY, size.width, 3)),
    );
  }

  Paint _paintMetal(Rect bounds, _Pal pal) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [pal.light, pal.secondary, pal.primary, pal.dark, pal.primary],
      stops: const [0, 0.22, 0.48, 0.82, 1],
    ).createShader(bounds);

  void _glass(Canvas canvas, Path glass, _Pal pal) {
    canvas.drawPath(
      glass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3D5A78), Color(0xFF0A1420), Color(0xFF1C2E44)],
          stops: [0, 0.55, 1],
        ).createShader(glass.getBounds()),
    );
    canvas.save();
    canvas.clipPath(glass);
    final b = glass.getBounds();
    final streak = Path()
      ..moveTo(b.left + b.width * 0.18, b.bottom)
      ..lineTo(b.left + b.width * 0.45, b.top)
      ..lineTo(b.left + b.width * 0.62, b.top)
      ..lineTo(b.left + b.width * 0.38, b.bottom)
      ..close();
    canvas.drawPath(
      streak,
      Paint()..color = Colors.white.withValues(alpha: 0.30),
    );
    canvas.restore();
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.light.withValues(alpha: 0.55),
    );
  }

  void _wheel(Canvas canvas, Offset c, double r, _Pal pal) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF0A0A0E));
    canvas.drawCircle(
      c,
      r * 0.97,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.10
        ..color = const Color(0xFF26262E),
    );
    canvas.drawCircle(
      c,
      r * 0.62,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          colors: [pal.light, pal.primary, pal.dark],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.62)),
    );
    for (var i = 0; i < 5; i++) {
      final a = i * math.pi * 2 / 5 + t * math.pi * 2;
      canvas.drawLine(
        c,
        c + Offset(math.cos(a), math.sin(a)) * r * 0.56,
        Paint()
          ..strokeWidth = r * 0.16
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF14141A),
      );
    }
    canvas.drawCircle(c, r * 0.20, Paint()..color = pal.dark);
    canvas.drawCircle(
      c - Offset(r * 0.06, r * 0.06),
      r * 0.07,
      Paint()..color = pal.light,
    );
  }

  void _vehicle(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.76;
    _floor(canvas, size, pal, groundY);
    switch (item.id) {
      case 'magic-lamp':
        _lamp(canvas, size, pal, groundY);
        return;
      case 'cp-swan':
        _swan(canvas, size, pal, groundY);
        return;
      case 'spaceship':
        _starship(canvas, size, pal, groundY);
        return;
      default:
        break;
    }
    // Body profiles: (roofY, hoodY, noseY, cabinFrontX, cabinRearX,
    // wheelR, spoiler) as fractions — each id reads differently.
    final p = switch (item.id) {
      'golden-suv' => (0.30, 0.44, 0.52, 0.72, 0.20, 0.125, false),
      'bomber' => (0.40, 0.50, 0.58, 0.66, 0.30, 0.105, true),
      'golden-lambor' => (0.42, 0.54, 0.62, 0.62, 0.34, 0.115, true),
      'queen-descends' => (0.36, 0.48, 0.56, 0.68, 0.26, 0.105, false),
      'hero-descends' => (0.38, 0.50, 0.57, 0.64, 0.30, 0.11, false),
      _ => (0.35, 0.47, 0.55, 0.70, 0.24, 0.11, false), // knight sedan
    };
    final (roofY, hoodY, noseY, cabF, cabR, wheelRf, spoiler) = p;
    final wheelR = h * wheelRf;
    final rearWheel = Offset(w * 0.27, groundY - wheelR * 0.92);
    final frontWheel = Offset(w * 0.75, groundY - wheelR * 0.92);

    final body = Path()
      ..moveTo(w * 0.07, groundY - h * 0.06)
      ..quadraticBezierTo(w * 0.06, h * (noseY + 0.10), w * 0.10, h * noseY)
      ..quadraticBezierTo(w * 0.16, h * (hoodY + 0.03), w * 0.30, h * hoodY)
      ..quadraticBezierTo(
        w * (cabR + 0.04),
        h * roofY,
        w * ((cabR + cabF) / 2),
        h * (roofY - 0.015),
      )
      ..quadraticBezierTo(
        w * (cabF - 0.02),
        h * roofY,
        w * (cabF + 0.10),
        h * hoodY,
      )
      ..quadraticBezierTo(w * 0.90, h * (hoodY + 0.02), w * 0.94, h * noseY)
      ..quadraticBezierTo(
        w * 0.96,
        groundY - h * 0.10,
        w * 0.94,
        groundY - h * 0.05,
      )
      ..lineTo(w * 0.07, groundY - h * 0.05)
      ..close();
    canvas.drawPath(body, _paintMetal(body.getBounds(), pal));
    // Lower-body shading + top highlight band, clipped to the body.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(0, groundY - h * 0.20, w, h * 0.20),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0),
            Colors.black.withValues(alpha: 0.38),
          ],
        ).createShader(Rect.fromLTWH(0, groundY - h * 0.20, w, h * 0.20)),
    );
    canvas.drawLine(
      Offset(w * 0.10, h * (hoodY + 0.055)),
      Offset(w * 0.92, h * (hoodY + 0.055)),
      Paint()
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();

    // Glass cabin with B-pillar.
    final glass = Path()
      ..moveTo(w * (cabR + 0.05), h * (hoodY - 0.01))
      ..quadraticBezierTo(
        w * (cabR + 0.09),
        h * (roofY + 0.025),
        w * ((cabR + cabF) / 2),
        h * (roofY + 0.018),
      )
      ..quadraticBezierTo(
        w * (cabF - 0.05),
        h * (roofY + 0.025),
        w * (cabF + 0.04),
        h * (hoodY - 0.01),
      )
      ..close();
    _glass(canvas, glass, pal);
    canvas.drawLine(
      Offset(w * ((cabR + cabF) / 2 + 0.03), h * (roofY + 0.02)),
      Offset(w * ((cabR + cabF) / 2 + 0.03), h * (hoodY - 0.01)),
      Paint()
        ..strokeWidth = 2.2
        ..color = pal.dark,
    );
    if (item.id == 'golden-suv') {
      // Roof rails.
      canvas.drawLine(
        Offset(w * (cabR + 0.09), h * (roofY - 0.018)),
        Offset(w * (cabF - 0.07), h * (roofY - 0.018)),
        Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = pal.light,
      );
    }
    if (spoiler) {
      final wing = Path()
        ..moveTo(w * 0.05, h * (hoodY - 0.045))
        ..lineTo(w * 0.20, h * (hoodY - 0.075))
        ..lineTo(w * 0.21, h * (hoodY - 0.045))
        ..lineTo(w * 0.10, h * (hoodY - 0.01))
        ..close();
      canvas.drawPath(wing, _paintMetal(wing.getBounds(), pal));
    }

    // Door shut-line + handle, chrome side trim.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * (hoodY + 0.10)),
        width: w * 0.30,
        height: h * 0.30,
      ),
      -0.4,
      1.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.black.withValues(alpha: 0.28),
    );
    canvas.drawLine(
      Offset(w * 0.55, h * (hoodY + 0.045)),
      Offset(w * 0.61, h * (hoodY + 0.045)),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = pal.light.withValues(alpha: 0.9),
    );
    canvas.drawLine(
      Offset(w * 0.12, groundY - h * 0.115),
      Offset(w * 0.90, groundY - h * 0.115),
      Paint()
        ..strokeWidth = 1.4
        ..color = pal.light.withValues(alpha: 0.65),
    );

    // Headlight with glow + taillight.
    final head = Offset(w * 0.915, h * (noseY + 0.035));
    canvas.drawCircle(
      head,
      h * 0.055,
      Paint()
        ..color = const Color(0xFFFFF2B0).withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawOval(
      Rect.fromCenter(center: head, width: w * 0.055, height: h * 0.045),
      Paint()..color = const Color(0xFFFFF7CC),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.085, h * (noseY + 0.04)),
        width: w * 0.04,
        height: h * 0.04,
      ),
      Paint()..color = const Color(0xFFE53935),
    );

    // Wheel arches, then detailed wheels.
    for (final wc in [rearWheel, frontWheel]) {
      canvas.drawCircle(
        wc,
        wheelR * 1.18,
        Paint()..color = const Color(0xFF0B0B10),
      );
      _wheel(canvas, wc, wheelR, pal);
    }
  }

  void _lamp(Canvas canvas, Size size, _Pal pal, double groundY) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w * 0.50, groundY - h * 0.16);
    // Smoke swirl rising from the spout.
    for (var i = 0; i < 3; i++) {
      final f = i / 2;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(w * (0.20 + f * 0.05), h * (0.42 - f * 0.13)),
          width: w * (0.16 + f * 0.10),
          height: h * (0.14 + f * 0.08),
        ),
        math.pi * (0.9 + f * 0.4),
        math.pi * 1.15,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2 - f * 1.4
          ..strokeCap = StrokeCap.round
          ..color = pal.secondary.withValues(alpha: 0.55 - f * 0.16),
      );
    }
    // Handle.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.74, c.dy - h * 0.02),
        width: w * 0.22,
        height: h * 0.30,
      ),
      -math.pi * 0.55,
      math.pi * 1.1,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.045
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(colors: [pal.light, pal.primary, pal.dark])
            .createShader(
              Rect.fromLTWH(w * 0.6, c.dy - h * 0.2, w * 0.3, h * 0.4),
            ),
    );
    // Body with long spout.
    final body = Path()
      ..moveTo(w * 0.13, c.dy - h * 0.10)
      ..quadraticBezierTo(w * 0.30, c.dy - h * 0.05, w * 0.38, c.dy - h * 0.10)
      ..quadraticBezierTo(w * 0.50, c.dy - h * 0.17, w * 0.64, c.dy - h * 0.10)
      ..quadraticBezierTo(w * 0.78, c.dy - h * 0.02, w * 0.74, c.dy + h * 0.07)
      ..quadraticBezierTo(w * 0.62, c.dy + h * 0.15, w * 0.48, c.dy + h * 0.14)
      ..quadraticBezierTo(w * 0.30, c.dy + h * 0.12, w * 0.24, c.dy + h * 0.02)
      ..quadraticBezierTo(w * 0.17, c.dy - h * 0.03, w * 0.13, c.dy - h * 0.10)
      ..close();
    canvas.drawPath(body, _paintMetal(body.getBounds(), pal));
    canvas.save();
    canvas.clipPath(body);
    canvas.drawLine(
      Offset(w * 0.26, c.dy - h * 0.055),
      Offset(w * 0.70, c.dy - h * 0.055),
      Paint()
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();
    // Lid dome + knob gem, foot.
    final lid = Path()
      ..moveTo(w * 0.40, c.dy - h * 0.115)
      ..quadraticBezierTo(w * 0.50, c.dy - h * 0.24, w * 0.60, c.dy - h * 0.115)
      ..close();
    canvas.drawPath(lid, _paintMetal(lid.getBounds(), pal));
    _gem(
      canvas,
      Offset(w * 0.50, c.dy - h * 0.245),
      h * 0.045,
      pal.accent,
      pal.light,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(w * 0.50, groundY - h * 0.015),
          width: w * 0.30,
          height: h * 0.045,
        ),
        Radius.circular(h * 0.02),
      ),
      _paintMetal(
        Rect.fromLTWH(w * 0.35, groundY - h * 0.04, w * 0.3, h * 0.05),
        pal,
      ),
    );
  }

  void _swan(Canvas canvas, Size size, _Pal pal, double groundY) {
    final w = size.width;
    final h = size.height;
    // Water ripples.
    for (var i = 0; i < 3; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.50, groundY - h * 0.01 + i * h * 0.035),
          width: w * (0.52 + i * 0.16),
          height: h * 0.055,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = pal.secondary.withValues(alpha: 0.5 - i * 0.13),
      );
    }
    // Body.
    final body = Path()
      ..moveTo(w * 0.24, groundY - h * 0.10)
      ..quadraticBezierTo(
        w * 0.30,
        groundY - h * 0.30,
        w * 0.52,
        groundY - h * 0.32,
      )
      ..quadraticBezierTo(
        w * 0.74,
        groundY - h * 0.32,
        w * 0.80,
        groundY - h * 0.16,
      )
      ..quadraticBezierTo(
        w * 0.70,
        groundY - h * 0.04,
        w * 0.50,
        groundY - h * 0.04,
      )
      ..quadraticBezierTo(
        w * 0.32,
        groundY - h * 0.04,
        w * 0.24,
        groundY - h * 0.10,
      )
      ..close();
    canvas.drawPath(body, _paintMetal(body.getBounds(), pal));
    // Layered wing arcs.
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(
            w * (0.52 - i * 0.035),
            groundY - h * (0.17 + i * 0.012),
          ),
          width: w * (0.42 - i * 0.09),
          height: h * (0.24 - i * 0.04),
        ),
        math.pi * 1.05,
        math.pi * 0.85,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = pal.deep.withValues(alpha: 0.35),
      );
    }
    // S-neck as a tapered metallic stroke, head + gold beak.
    final neck = Path()
      ..moveTo(w * 0.72, groundY - h * 0.24)
      ..cubicTo(
        w * 0.86,
        groundY - h * 0.38,
        w * 0.66,
        groundY - h * 0.46,
        w * 0.74,
        groundY - h * 0.62,
      );
    canvas.drawPath(
      neck,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.085
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [pal.primary, pal.light],
        ).createShader(Rect.fromLTWH(w * 0.6, h * 0.1, w * 0.3, h * 0.6)),
    );
    final head = Offset(w * 0.76, groundY - h * 0.635);
    canvas.drawOval(
      Rect.fromCenter(center: head, width: w * 0.11, height: h * 0.085),
      _paintMetal(Rect.fromCircle(center: head, radius: h * 0.06), pal),
    );
    final beak = Path()
      ..moveTo(head.dx + w * 0.045, head.dy - h * 0.01)
      ..lineTo(head.dx + w * 0.13, head.dy + h * 0.015)
      ..lineTo(head.dx + w * 0.04, head.dy + h * 0.03)
      ..close();
    canvas.drawPath(beak, Paint()..color = const Color(0xFFD4AF37));
    canvas.drawCircle(
      head + Offset(w * 0.015, -h * 0.012),
      1.6,
      Paint()..color = pal.deep,
    );
  }

  void _starship(Canvas canvas, Size size, _Pal pal, double groundY) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.46;
    // Engine flame.
    final flame = Path()
      ..moveTo(w * 0.20, cy - h * 0.07)
      ..quadraticBezierTo(w * 0.06, cy, w * 0.20, cy + h * 0.07)
      ..close();
    canvas.drawPath(
      flame,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF7DD3FC).withValues(alpha: 0),
            const Color(0xFF38BDF8),
            Colors.white,
          ],
        ).createShader(flame.getBounds())
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    // Fins.
    for (final s in [-1, 1]) {
      final fin = Path()
        ..moveTo(w * 0.26, cy + s * h * 0.06)
        ..lineTo(w * 0.16, cy + s * h * 0.24)
        ..lineTo(w * 0.36, cy + s * h * 0.10)
        ..close();
      canvas.drawPath(fin, _paintMetal(fin.getBounds(), pal));
    }
    // Hull.
    final hull = Path()
      ..moveTo(w * 0.20, cy - h * 0.11)
      ..quadraticBezierTo(w * 0.55, cy - h * 0.20, w * 0.94, cy)
      ..quadraticBezierTo(w * 0.55, cy + h * 0.20, w * 0.20, cy + h * 0.11)
      ..quadraticBezierTo(w * 0.15, cy, w * 0.20, cy - h * 0.11)
      ..close();
    canvas.drawPath(hull, _paintMetal(hull.getBounds(), pal));
    canvas.save();
    canvas.clipPath(hull);
    canvas.drawLine(
      Offset(w * 0.24, cy + h * 0.055),
      Offset(w * 0.88, cy + h * 0.02),
      Paint()
        ..strokeWidth = 2
        ..color = pal.accent.withValues(alpha: 0.85),
    );
    canvas.drawLine(
      Offset(w * 0.30, cy - h * 0.115),
      Offset(w * 0.80, cy - h * 0.045),
      Paint()
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.6),
    );
    canvas.restore();
    // Canopy + portholes.
    final canopy = Path()
      ..moveTo(w * 0.52, cy - h * 0.085)
      ..quadraticBezierTo(w * 0.66, cy - h * 0.17, w * 0.82, cy - h * 0.03)
      ..quadraticBezierTo(w * 0.66, cy + h * 0.01, w * 0.52, cy - h * 0.085)
      ..close();
    _glass(canvas, canopy, pal);
    for (var i = 0; i < 3; i++) {
      canvas.drawCircle(
        Offset(w * (0.34 + i * 0.09), cy + h * 0.01),
        h * 0.028,
        Paint()..color = const Color(0xFFBAE6FD),
      );
    }
  }

  /// Polished metal ID plate with the engraved number from the name.
  void _idPlate(Canvas canvas, Size size, _Pal pal) {
    final c = Offset(size.width / 2, size.height / 2);
    final plate = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c,
        width: size.width * 0.72,
        height: size.height * 0.52,
      ),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      plate.shift(const Offset(0, 2)),
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );
    canvas.drawRRect(plate, _paintMetal(plate.outerRect, pal));
    canvas.drawRRect(
      plate.deflate(4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.deep.withValues(alpha: 0.55),
    );
    // Screws in the corners.
    for (final dx in [-0.31, 0.31]) {
      for (final dy in [-0.19, 0.19]) {
        final s = c + Offset(size.width * dx, size.height * dy);
        canvas.drawCircle(s, 2.6, Paint()..color = pal.dark);
        canvas.drawLine(
          s + const Offset(-1.6, 0),
          s + const Offset(1.6, 0),
          Paint()
            ..strokeWidth = 0.9
            ..color = pal.light,
        );
      }
    }
    final digits = item.name.replaceAll(RegExp(r'[^0-9]'), '');
    final painter = TextPainter(
      text: TextSpan(
        text: digits.isEmpty ? 'ID' : digits,
        style: TextStyle(
          fontSize: size.height * 0.30,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
          color: pal.deep,
          shadows: [
            Shadow(
              color: Colors.white.withValues(alpha: 0.45),
              offset: const Offset(0, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, c - Offset(painter.width / 2, painter.height / 2));
  }

  /// Two glass relation cards with interlocked metal rings.
  void _relationCard(Canvas canvas, Size size, _Pal pal) {
    final c = Offset(size.width / 2, size.height / 2);
    for (var i = 1; i >= 0; i--) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(i * 8.0, -i * 6.0),
          width: size.width * 0.58,
          height: size.height * 0.64,
        ),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        rect.shift(const Offset(0, 2)),
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: i == 0 ? [pal.dark, pal.deep] : [pal.primary, pal.dark],
          ).createShader(rect.outerRect),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..shader = _metalSweep(rect.outerRect, pal, t),
      );
    }
    // Interlocked rings.
    final ringR = size.height * 0.17;
    for (final dx in [-0.085, 0.085]) {
      final rc = c + Offset(size.width * dx, -size.height * 0.02);
      _ring(canvas, rc, ringR, size.height * 0.045, pal, t + dx * 4);
    }
    _gem(
      canvas,
      c + Offset(0, -size.height * 0.02 - ringR),
      size.height * 0.055,
      pal.accent,
      pal.light,
    );
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.t != t || old.item != item;
}
