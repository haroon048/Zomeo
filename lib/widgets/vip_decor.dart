import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'tag_glow.dart';

/// VIP 1-8 visual identity: frame asset, badge/tag colors and the
/// speaking mic effect. Tier 0 (non-VIP) renders nothing anywhere.
class VipStyle {
  final Color main;
  final Color light;
  final Color dark;
  const VipStyle(this.main, this.light, this.dark);

  static const _styles = <VipStyle>[
    VipStyle(Color(0xFFCD7F32), Color(0xFFFFC890), Color(0xFF5A2E0C)),
    VipStyle(Color(0xFFC0C8D4), Color(0xFFFFFFFF), Color(0xFF5A6472)),
    VipStyle(Color(0xFF1E7BFF), Color(0xFF9FD4FF), Color(0xFF042E7A)),
    VipStyle(Color(0xFF18C83C), Color(0xFFFFD75E), Color(0xFF04500F)),
    VipStyle(Color(0xFF963CDC), Color(0xFFDCAAFF), Color(0xFF2D0A5A)),
    VipStyle(Color(0xFFDC2830), Color(0xFFFFAAAA), Color(0xFF5A050F)),
    VipStyle(Color(0xFF1A1A1E), Color(0xFFFFD76E), Color(0xFF000000)),
    VipStyle(Color(0xFFAAE1FF), Color(0xFFFFFFFF), Color(0xFF468CC8)),
  ];

  static int clampTier(int tier) => tier.clamp(0, 8);
  static VipStyle? of(int tier) =>
      tier >= 1 && tier <= 8 ? _styles[tier - 1] : null;
  static String frameAsset(int tier) => 'assets/vip/vip-$tier-frame.webp';
  static String tagAsset(int tier) => 'assets/vip/vip-$tier-tag.webp';
  static String speakingAsset(int tier) => 'assets/vip/vip-$tier-speaking.webp';
  // Exact supplied VIP1-8 chat-bubble and mic-wave designs.
  static String bubbleAsset(int tier) => 'assets/vip/vip-$tier-bubble.webp';
  // Crown and VIP badge cut from the exact supplied bubble art,
  // so the live chat bubble carries the same design (the full
  // art has "Hello-!" baked in and cannot sit behind real text).
  static String bubbleCrownAsset(int tier) =>
      'assets/vip/vip-$tier-bubble-crown.webp';
  static String bubbleBadgeAsset(int tier) =>
      'assets/vip/vip-$tier-bubble-badge.webp';
  static String micWaveAsset(int tier) => 'assets/vip/vip-$tier-micwave.webp';
  static String label(int tier) => 'VIP $tier';

  /// Measured hole geometry per tier: (holeCx, holeCy, ringInnerD)
  /// as fractions of the square frame art. The ring inner diameter
  /// shrinks a lot on high tiers (VIP 8 is only 0.485 of the art),
  /// so a one-size hole left the DP tiny behind crown/banner.
  static const _geometry = <(double, double, double)>[
    (0.499, 0.483, 0.740),
    (0.499, 0.482, 0.674),
    (0.500, 0.454, 0.669),
    (0.500, 0.497, 0.608),
    (0.504, 0.477, 0.597),
    (0.499, 0.503, 0.618),
    (0.499, 0.503, 0.514),
    (0.499, 0.492, 0.485),
  ];
  static (double, double, double)? frameGeometry(int tier) =>
      tier >= 1 && tier <= 8 ? _geometry[tier - 1] : null;
}

/// Professional VIP/SVIP chat-bubble decoration: one exact tier
/// identity everywhere (room chat + private chat). SVIP is royal
/// red/gold, VIP uses that tier's exact style colours, gift keeps
/// gold, and a normal user keeps the deep maroon Mini Voice Party
/// bubble. No random purple palette per sender.
class VipBubbleStyle {
  static BoxDecoration decoration({
    required int vipTier,
    required int svipTier,
    bool isGift = false,
    double radius = 14,
  }) {
    final vip = VipStyle.of(vipTier);
    final colors = isGift
        ? const [Color(0xFF9A6A00), Color(0xFF5C3A00)]
        : svipTier >= 1 && svipTier <= 5
        ? const [Color(0xE65A0E18), Color(0xE62B050B)]
        : vip != null
        ? [
            Color.lerp(vip.dark, vip.main, 0.55)!.withValues(alpha: 0.92),
            vip.dark.withValues(alpha: 0.94),
          ]
        : const [Color(0xD93A0D16), Color(0xD921050A)];
    final border = isGift || svipTier >= 1
        ? const Color(0xFFFFD54F)
        : vip?.light ?? const Color(0xFFD4AF37);
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: colors,
      ),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: border.withValues(
          alpha: isGift || svipTier >= 1 || vip != null ? 0.95 : 0.55,
        ),
        width: isGift || svipTier >= 1 ? 1.8 : 1.2,
      ),
      boxShadow: [
        BoxShadow(
          color: border.withValues(alpha: 0.30),
          blurRadius: 10,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }
}

/// Live VIP chat bubble: the tier gradient bubble with the exact
/// supplied bubble design on it -- crown on the top-left corner
/// and the VIP badge on the bottom-right corner, like the
/// artwork. Non-VIP (and SVIP/gift) bubbles pass through plain.
class VipBubble extends StatelessWidget {
  final int vipTier;
  final int svipTier;
  final bool isGift;
  final Widget child;
  const VipBubble({
    super.key,
    required this.vipTier,
    this.svipTier = 0,
    this.isGift = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (isGift || svipTier >= 1 || VipStyle.of(vipTier) == null) {
      return child;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -13,
          left: 4,
          child: IgnorePointer(
            child: Image.asset(
              VipStyle.bubbleCrownAsset(vipTier),
              width: 34,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        Positioned(
          bottom: -9,
          right: -4,
          child: IgnorePointer(
            child: Image.asset(
              VipStyle.bubbleBadgeAsset(vipTier),
              width: 46,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Small premium VIP pill shown next to names (chat, leaderboard,
/// search, members, gift panel). Hidden for non-VIP.
class VipBadge extends StatelessWidget {
  final int tier;
  final double scale;
  const VipBadge({super.key, required this.tier, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    if (VipStyle.of(tier) == null) return const SizedBox.shrink();
    return TagGlow(
      seed: tier,
      intensity: 1.3,
      shine: true,
      child: Image.asset(
        VipStyle.tagAsset(tier),
        // No cacheHeight: decoding the 720px tag art down to 32px
        // then upscaling it on a 3x phone made the badge blurry.
        height: 13 * scale,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

/// Larger VIP tag for profile headers.
class VipTag extends StatelessWidget {
  final int tier;
  const VipTag({super.key, required this.tier});

  @override
  Widget build(BuildContext context) {
    if (VipStyle.of(tier) == null) return const SizedBox.shrink();
    return VipBadge(tier: tier, scale: 1.15);
  }
}

/// Transparent premium VIP frame over an avatar, with a gentle shine
/// pulse. One frame at a time: callers only use this when no equipped
/// store frame is active.
class VipFrameOverlay extends StatefulWidget {
  final int tier;
  final double size;
  final Widget child;
  // Mic-seat mode: DP is the full mic circle, frame ring on its
  // border, art in a 1.46x seat window (see _buildFrame).
  final bool seatMode;
  // Profile/Me mode: whole frame inside the reserved box, DP
  // exactly in the hole (see _buildFrame). Mic seat untouched.
  final bool profileMode;
  const VipFrameOverlay({
    super.key,
    required this.tier,
    required this.size,
    required this.child,
    this.seatMode = false,
    this.profileMode = false,
  });

  @override
  State<VipFrameOverlay> createState() => _VipFrameOverlayState();
}

class _VipFrameOverlayState extends State<VipFrameOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = VipStyle.of(widget.tier);
    if (style == null) return widget.child;
    // Constraint-safe centre (see AnimatedDecorationFrame): a
    // parent tighter than size*1.62 shifted the DP out of the
    // hole. Shrink the whole frame to the given space instead.
    return LayoutBuilder(
      builder: (context, constraints) {
        var eff = widget.size;
        final divW = widget.seatMode ? 1.46 : 1.62;
        final divH = widget.seatMode ? 1.34 : 1.62;
        if (constraints.maxWidth.isFinite) {
          eff = math.min(eff, constraints.maxWidth / divW);
        }
        if (constraints.maxHeight.isFinite) {
          eff = math.min(eff, constraints.maxHeight / divH);
        }
        final framed = _buildFrame(context, eff);
        return widget.profileMode ? ProfileFrameMotion(child: framed) : framed;
      },
    );
  }

  Widget _buildFrame(BuildContext context, double size) {
    final style = VipStyle.of(widget.tier)!;
    final boxW = size * (widget.seatMode ? 1.46 : 1.62);
    final boxH = size * (widget.seatMode ? 1.34 : 1.62);
    final box = boxW;
    // Scale the art so its measured ring hole is as large as the
    // avatar itself, but keep the WHOLE artwork inside the
    // reserved box: the old spill + upward shift stuck the DP to
    // the top and cut the crown/wings off on profile/seat/chat.
    // The hole centre sits a little below box centre, clamped so
    // the full frame (top crown to bottom banner) always shows.
    final (cx, cy, ringD) = VipStyle.frameGeometry(widget.tier)!;
    // Ayome seat look: the DP hole is the full mic circle and
    // the frame ring sits on its border, crown/wings spilling
    // outside. Capping the art inside the box shrank the hole
    // (and the face) far below the empty-seat circle.
    // Audit (22 Dec): VIP8 hole is only 0.485 of the art, so
    // hole = mic circle makes the whole art 2.06x the circle --
    // wider than the seat cell, overlapping neighbours. Ayome's
    // framed seat outer is only ~1.2x the empty circle. Seat
    // mode therefore keeps hole = circle (DP full and clear,
    // ring on the border) and CROPS the art to a rounded
    // seat window around the hole (see _seatClip): crown/
    // banner/wings show as a small spill, never a giant frame,
    // and the DP never shrinks inside the mic. Profile keeps
    // full art.
    // Seat balance (Haroon photo 22 Dec: frame upar sahi, right/
    // left se cut): window widened 1.32x -> 1.46x circle (still
    // inside the 1.59x cell pitch, ~6px gap between neighbours
    // on a 390px phone, no overlap) and the biggest art scaled
    // down a little so at least 82% of its width shows instead
    // of 64% (VIP8). Small-hole tiers keep DP = full circle;
    // VIP7/8 DP is 0.86-0.91x circle, still big and clear with
    // the face zoom. Whole art at full DP would be 2.06x the
    // circle and overlap both neighbours, so this is the
    // balance point. Profile keeps the full uncropped frame.
    // Profile (Haroon photo 22 Dec): art was size/ringD (VIP8
    // 2.06x size, wider than the 1.62x box) and DP 1.22x the
    // hole, so the DP covered the ring/wings and only the
    // crown peeked over the head -- frame profile par set
    // nahi tha. Profile fits the WHOLE frame in the box and
    // puts the DP (hole x1.02, no gap) on the hole centre.
    final artW = widget.seatMode
        ? math.min(size / ringD, size * 1.46 / 0.82)
        : widget.profileMode
        ? boxW
        : size / ringD;
    // Seat DP fit (Haroon photo 24 Dec, VIP8 seat): the capped
    // art made the hole 0.86x the mic circle, so the DP sat
    // small inside the frame next to full-size seats. DP is
    // the full mic circle again; the frame ring sits on its
    // border and the face shows through the hole full-size.
    final avatarD = widget.seatMode
        ? size * 0.98
        : widget.profileMode
        ? artW * ringD * 1.02
        : artW * ringD * 1.22;
    final centerX = widget.seatMode
        ? boxW / 2
        : widget.profileMode
        ? (boxW - artW) / 2 + cx * artW
        : (box / 2).clamp(
            math.min<double>(cx * artW, box - (1 - cx) * artW),
            math.max<double>(cx * artW, box - (1 - cx) * artW),
          );
    final centerY = widget.seatMode
        ? boxH / 2
        : widget.profileMode
        ? (boxH - artW) / 2 + cy * artW
        : (box / 2 + size * 0.04).clamp(
            math.min<double>(cy * artW, box - (1 - cy) * artW),
            math.max<double>(cy * artW, box - (1 - cy) * artW),
          );
    return SizedBox(
      width: boxW,
      height: boxH,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Glow BEHIND the DP and ring-only: the old filled
          // box-shadow circle sat OVER the avatar and washed the
          // face pale/blurry, with a visible pale ring above the
          // crown. A blurred ring stroke has a transparent centre,
          // so the DP stays clear and the frame looks set.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) {
                final t = Curves.easeInOut.transform(_pulse.value);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    CustomPaint(
                      size: Size(boxW, boxH),
                      painter: _FrameGlowPainter(
                        center: Offset(centerX, centerY),
                        radius: avatarD / 2 + 1.5,
                        color: style.main,
                        t: t,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          Positioned(
            left: centerX - avatarD / 2,
            top: centerY - avatarD / 2,
            width: avatarD,
            height: avatarD,
            child: FittedBox(fit: BoxFit.contain, child: widget.child),
          ),
          Positioned(
            left: centerX - cx * artW,
            top: centerY - cy * artW,
            width: artW,
            height: artW,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: _seatClip(
                  widget.seatMode,
                  size,
                  centerX,
                  centerY,
                  cx * artW,
                  cy * artW,
                  artW,
                  artW,
                  Image.asset(
                    VipStyle.frameAsset(widget.tier),
                    // Full-res 720px art, single GPU downscale:
                    // cacheWidth pre-shrink + rescale softened it.
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => CustomPaint(
                size: Size(boxW, boxH),
                painter: _SvipSparklePainter(
                  style,
                  _pulse.value,
                  widget.tier > 5 ? 5 : widget.tier,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Seat-mode art window: 1.46x the mic circle wide, so the
/// frame shows whole-looking (wings included) instead of the
/// right/left sides being cut flat (Haroon photo 22 Dec),
/// while still sitting inside the 1.59x cell pitch with a
/// ~6px gap between neighbours on a 390px phone -- no
/// overlap, edge seats clear of the screen edge. The biggest
/// art is scaled down a little first (see _buildFrame) so at
/// least 82% of its width is inside this window. The window
/// is asymmetric: 1.00x the circle ABOVE the hole centre so
/// the whole crown shows, only 0.67x below so the banner
/// never covers the name. Corner radius is small (0.22x) so
/// the sides do not look cut on a curve.
Widget _seatClip(
  bool seatMode,
  double size,
  double centerX,
  double centerY,
  double holeXInArt,
  double holeYInArt,
  double artW,
  double artH,
  Widget art,
) {
  if (!seatMode) return art;
  final clipW = size * 1.46;
  final clipTop = size * 1.00;
  final clipH = clipTop + size * 0.67;
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: holeXInArt - clipW / 2,
        top: holeYInArt - clipTop,
        width: clipW,
        height: clipH,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.22),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: clipW / 2 - holeXInArt,
                top: clipTop - holeYInArt,
                width: artW,
                height: artH,
                child: art,
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

/// Blurred ring glow with a fully transparent centre, so it can
/// never wash over the DP inside the frame hole.
class _FrameGlowPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final Color color;
  final double t;
  const _FrameGlowPainter({
    required this.center,
    required this.radius,
    required this.color,
    required this.t,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * (0.10 + 0.05 * t)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.09)
        ..color = color.withValues(alpha: 0.30 + 0.24 * t),
    );
    canvas.drawCircle(
      center,
      radius * (1.10 + 0.04 * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.05
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.10)
        ..color = color.withValues(alpha: 0.14 + 0.12 * t),
    );
  }

  @override
  bool shouldRepaint(_FrameGlowPainter old) =>
      old.center != center ||
      old.radius != radius ||
      old.color != color ||
      old.t != t;
}

/// Speaking mic effect for VIP seats: expanding rings + wave bars in
/// the tier color. Animates ONLY while real voice is detected
/// ([speaking] true) and never while muted; otherwise invisible.
class VipMicEffect extends StatefulWidget {
  final int tier;
  final bool speaking;
  final bool muted;
  final double level;
  final double size;
  const VipMicEffect({
    super.key,
    required this.tier,
    required this.speaking,
    required this.muted,
    this.level = 0,
    required this.size,
  });

  @override
  State<VipMicEffect> createState() => _VipMicEffectState();
}

class _VipMicEffectState extends State<VipMicEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _active =>
      VipStyle.of(widget.tier) != null && widget.speaking && !widget.muted;

  @override
  void initState() {
    super.initState();
    if (_active) _anim.repeat();
  }

  @override
  void didUpdateWidget(VipMicEffect old) {
    super.didUpdateWidget(old);
    if (_active && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!_active && _anim.isAnimating) {
      _anim.stop();
      _anim.value = 0;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = VipStyle.of(widget.tier);
    if (style == null || !_active) return const SizedBox.shrink();
    final amp = 0.45 + 0.55 * widget.level.clamp(0.0, 1.0);
    final box = widget.size * 1.5;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) {
          final wave = math.sin(_anim.value * math.pi * 2);
          final pulse = 0.5 + 0.5 * wave;
          // The exact supplied mic-wave design itself moves while
          // seated and speaking: it breathes with the voice level
          // and sways, with expanding tier rings around it. On a
          // seat it sits behind the DP/frame, so only its moving
          // outer wave shows and the face stays clear.
          return SizedBox(
            width: box,
            height: box,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  size: Size.square(box),
                  painter: _VipMicPainter(style, _anim.value, amp, widget.tier),
                ),
                Opacity(
                  opacity: 0.72 + 0.28 * pulse,
                  child: Transform.rotate(
                    angle: wave * 0.045,
                    child: Transform.scale(
                      scale: 0.94 + 0.10 * amp * pulse,
                      child: Image.asset(
                        VipStyle.micWaveAsset(widget.tier),
                        filterQuality: FilterQuality.high,
                        width: box,
                        height: box,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Image.asset(
                          VipStyle.speakingAsset(widget.tier),
                          filterQuality: FilterQuality.high,
                          width: box,
                          height: box,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _VipMicPainter extends CustomPainter {
  final VipStyle style;
  final double t;
  final double amp;
  final int tier;
  const _VipMicPainter(this.style, this.t, this.amp, this.tier);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = size.width / 3.4;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final r = base * (1 + phase * 0.85 * amp);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 - phase * 1.6
          ..color = style.main.withValues(alpha: (1 - phase) * 0.75),
      );
    }
    final bars = 5 + tier;
    for (var i = 0; i < bars; i++) {
      final a = i / bars * math.pi * 2 + t * math.pi * 2;
      final len = base * 0.16 * amp * (0.6 + 0.4 * math.sin(t * 12 + i));
      final p1 = center + Offset(math.cos(a), math.sin(a)) * base * 1.08;
      final p2 =
          center + Offset(math.cos(a), math.sin(a)) * (base * 1.08 + len);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = style.light.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_VipMicPainter old) =>
      old.t != t || old.amp != amp || old.tier != tier;
}

class SvipDecor {
  static const _styles = <VipStyle>[
    VipStyle(Color(0xFFD4AF37), Color(0xFFFFE9A8), Color(0xFF1A1A1E)),
    VipStyle(Color(0xFF963CDC), Color(0xFFDCAAFF), Color(0xFF2D0A5A)),
    VipStyle(Color(0xFFDC2830), Color(0xFFFFAAAA), Color(0xFF5A050F)),
    VipStyle(Color(0xFFF2C14E), Color(0xFFFFFFFF), Color(0xFF7A5410)),
    VipStyle(Color(0xFFFF5ED2), Color(0xFF9FE8FF), Color(0xFF3A0A5A)),
  ];

  // Exact name identity for each SVIP level. These are the same
  // colours the SVIP screen uses for that level's name, so Home
  // and the SVIP page can never show different tier colours.
  static const _nameColors = <List<Color>>[
    [Color(0xFFFFF3C4), Color(0xFFD4AF37)],
    [Color(0xFFBAE6FD), Color(0xFF38BDF8)],
    [Color(0xFFBFDBFE), Color(0xFF3B82F6)],
    [Color(0xFFFFE9A8), Color(0xFFF59E0B), Color(0xFFEC4899)],
    [Color(0xFF9FE8FF), Color(0xFFFF5ED2), Color(0xFFFFD76E)],
  ];

  static int clampTier(int tier) => tier.clamp(0, 5);
  static bool isValid(int tier) => tier >= 1 && tier <= 5;
  static VipStyle? styleOf(int tier) =>
      isValid(tier) ? _styles[tier - 1] : null;
  static List<Color>? nameColors(int tier) =>
      isValid(tier) ? _nameColors[tier - 1] : null;
  // Tiers with a supplied exact moving set (frame, tag, wave, entry,
  // vehicle, badge, nameplate) extracted from the client's grid videos.
  static const _movingSetTiers = {2, 4, 5};
  static String frameAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-frame.webp'
      : 'assets/svip/svip-$tier-frame.webp';
  static String tagAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-tag.webp'
      : 'assets/svip/svip-$tier-tag.webp';
  static String? waveAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-wave.webp'
      : null;
  static String? entryAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-entry.webp'
      : null;
  static String? vehicleAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-vehicle.webp'
      : null;
  static String? badgeAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-badge.webp'
      : null;
  static String? nameplateAsset(int tier) => _movingSetTiers.contains(tier)
      ? 'assets/svip/svip-$tier-nameplate.webp'
      : null;
  static String label(int tier) => 'SVIP $tier';

  /// Measured hole geometry per tier, same meaning as
  /// [VipStyle.frameGeometry].
  static const _geometry = <(double, double, double)>[
    (0.501, 0.485, 0.719),
    (0.500, 0.490, 0.660),
    (0.499, 0.500, 0.507),
    (0.501, 0.481, 0.517),
    (0.497, 0.478, 0.508),
  ];
  static (double, double, double)? frameGeometry(int tier) =>
      isValid(tier) ? _geometry[tier - 1] : null;

  static bool showSvip({required int vipTier, required int svipTier}) =>
      isValid(svipTier);

  static Widget badge({
    required int vipTier,
    required int svipTier,
    double scale = 1,
  }) {
    if (isValid(svipTier)) return SvipBadge(tier: svipTier, scale: scale);
    if (VipStyle.of(vipTier) != null) {
      return VipBadge(tier: vipTier, scale: scale);
    }
    return const SizedBox.shrink();
  }

  static Widget frame({
    required int vipTier,
    required int svipTier,
    required double size,
    required Widget child,
    bool speaking = false,
    bool muted = false,
    double level = 0,
    bool seatMode = false,
  }) {
    if (isValid(svipTier)) {
      return SvipFrameOverlay(
        tier: svipTier,
        size: size,
        speaking: speaking,
        muted: muted,
        level: level,
        seatMode: seatMode,
        child: child,
      );
    }
    if (VipStyle.of(vipTier) != null) {
      return VipFrameOverlay(
        tier: vipTier,
        size: size,
        seatMode: seatMode,
        child: child,
      );
    }
    return child;
  }
}

class SvipBadge extends StatelessWidget {
  final int tier;
  final double scale;
  const SvipBadge({super.key, required this.tier, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    if (!SvipDecor.isValid(tier)) return const SizedBox.shrink();
    return TagGlow(
      seed: 20 + tier,
      intensity: 1.7,
      shine: true,
      child: Image.asset(
        SvipDecor.tagAsset(tier),
        height: 15 * scale,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class SvipTag extends StatelessWidget {
  final int tier;
  const SvipTag({super.key, required this.tier});

  @override
  Widget build(BuildContext context) {
    if (!SvipDecor.isValid(tier)) return const SizedBox.shrink();
    return SvipBadge(tier: tier, scale: 1.1);
  }
}

class SvipFrameOverlay extends StatefulWidget {
  final int tier;
  final double size;
  final Widget child;
  final bool speaking;
  final bool muted;
  final double level;
  final bool seatMode;
  // Profile/Me mode: see VipFrameOverlay.profileMode.
  final bool profileMode;
  const SvipFrameOverlay({
    super.key,
    required this.tier,
    required this.size,
    required this.child,
    this.speaking = false,
    this.muted = false,
    this.level = 0,
    this.seatMode = false,
    this.profileMode = false,
  });

  @override
  State<SvipFrameOverlay> createState() => _SvipFrameOverlayState();
}

class _SvipFrameOverlayState extends State<SvipFrameOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  )..repeat(reverse: true);
  late final AnimationController _voice = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _speaking => widget.speaking && !widget.muted;

  @override
  void initState() {
    super.initState();
    if (_speaking) _voice.repeat();
  }

  @override
  void didUpdateWidget(SvipFrameOverlay old) {
    super.didUpdateWidget(old);
    if (_speaking && !_voice.isAnimating) {
      _voice.repeat();
    } else if (!_speaking && _voice.isAnimating) {
      _voice.stop();
      _voice.value = 0;
    }
  }

  @override
  void dispose() {
    _glow.dispose();
    _voice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = SvipDecor.styleOf(widget.tier);
    if (style == null) return widget.child;
    return LayoutBuilder(
      builder: (context, constraints) {
        var eff = widget.size;
        final divW = widget.seatMode ? 1.46 : 1.62;
        final divH = widget.seatMode ? 1.34 : 1.62;
        if (constraints.maxWidth.isFinite) {
          eff = math.min(eff, constraints.maxWidth / divW);
        }
        if (constraints.maxHeight.isFinite) {
          eff = math.min(eff, constraints.maxHeight / divH);
        }
        final framed = _buildFrame(context, eff);
        return widget.profileMode ? ProfileFrameMotion(child: framed) : framed;
      },
    );
  }

  Widget _buildFrame(BuildContext context, double size) {
    final style = SvipDecor.styleOf(widget.tier)!;
    final boxW = size * (widget.seatMode ? 1.46 : 1.62);
    final boxH = size * (widget.seatMode ? 1.34 : 1.62);
    final box = boxW;
    final amp = 0.45 + 0.55 * widget.level.clamp(0.0, 1.0);
    final (cx, cy, ringD) = SvipDecor.frameGeometry(widget.tier)!;
    // Ayome seat look (see VipFrameOverlay): DP hole full mic
    // size, frame ring on the border, wings spill outside.
    // Seat crop logic: see VipFrameOverlay audit note.
    // Same seat balance as VipFrameOverlay: 1.46x window, art
    // scaled so >=82% of its width shows, DP = frame hole.
    // Profile: whole frame in the box, DP on the hole centre
    // (see VipFrameOverlay profile note). Seat untouched.
    final artW = widget.seatMode
        ? math.min(size / ringD, size * 1.46 / 0.82)
        : widget.profileMode
        ? boxW
        : size / ringD;
    // Seat DP fit (Haroon photo 24 Dec, VIP8 seat): the capped
    // art made the hole 0.86x the mic circle, so the DP sat
    // small inside the frame next to full-size seats. DP is
    // the full mic circle again; the frame ring sits on its
    // border and the face shows through the hole full-size.
    final avatarD = widget.seatMode
        ? size * 0.98
        : widget.profileMode
        ? artW * ringD * 1.02
        : artW * ringD * 1.22;
    final centerX = widget.seatMode
        ? boxW / 2
        : widget.profileMode
        ? (boxW - artW) / 2 + cx * artW
        : (box / 2).clamp(
            math.min<double>(cx * artW, box - (1 - cx) * artW),
            math.max<double>(cx * artW, box - (1 - cx) * artW),
          );
    final centerY = widget.seatMode
        ? boxH / 2
        : widget.profileMode
        ? (boxH - artW) / 2 + cy * artW
        : (box / 2 + size * 0.04).clamp(
            math.min<double>(cy * artW, box - (1 - cy) * artW),
            math.max<double>(cy * artW, box - (1 - cy) * artW),
          );
    return SizedBox(
      width: boxW,
      height: boxH,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned(
            left: centerX - avatarD / 2,
            top: centerY - avatarD / 2,
            width: avatarD,
            height: avatarD,
            child: FittedBox(fit: BoxFit.contain, child: widget.child),
          ),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([_glow, _voice]),
              builder: (_, _) {
                final t = Curves.easeInOut.transform(_glow.value);
                final pulse = _speaking
                    ? 0.5 + 0.5 * math.sin(_voice.value * math.pi * 2)
                    : 0.0;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    // Ring-only glow, transparent centre: a filled
                    // shadow circle washed the DP pale.
                    CustomPaint(
                      size: Size(boxW, boxH),
                      painter: _FrameGlowPainter(
                        center: Offset(centerX, centerY),
                        radius: avatarD / 2 + 1.5,
                        color: style.main,
                        t: (t + pulse).clamp(0.0, 1.0),
                      ),
                    ),
                    if (_speaking)
                      CustomPaint(
                        size: Size(boxW, boxH),
                        painter: _SvipRingPainter(
                          style,
                          _voice.value,
                          amp,
                          widget.tier,
                        ),
                      ),
                    // Static art (see VipFrameOverlay): scaling
                    // the bitmap blurred it and shifted the hole.
                    SizedBox(
                      width: boxW,
                      height: boxH,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: centerX - cx * artW,
                            top: centerY - cy * artW,
                            width: artW,
                            height: artW,
                            child: RepaintBoundary(
                              child: _seatClip(
                                widget.seatMode,
                                size,
                                centerX,
                                centerY,
                                cx * artW,
                                cy * artW,
                                artW,
                                artW,
                                Image.asset(
                                  SvipDecor.frameAsset(widget.tier),
                                  // Full-res 720px art, single GPU
                                  // downscale: cacheWidth pre-shrink
                                  // + rescale softened the frame.
                                  fit: BoxFit.fill,
                                  filterQuality: FilterQuality.high,
                                  errorBuilder: (_, _, _) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    CustomPaint(
                      size: Size(boxW, boxH),
                      painter: _SvipSparklePainter(
                        style,
                        _glow.value,
                        widget.tier,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SvipMicEffect extends StatefulWidget {
  final int tier;
  final bool speaking;
  final bool muted;
  final double level;
  final double size;
  const SvipMicEffect({
    super.key,
    required this.tier,
    required this.speaking,
    required this.muted,
    this.level = 0,
    required this.size,
  });

  @override
  State<SvipMicEffect> createState() => _SvipMicEffectState();
}

class _SvipMicEffectState extends State<SvipMicEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _active =>
      SvipDecor.isValid(widget.tier) && widget.speaking && !widget.muted;

  @override
  void initState() {
    super.initState();
    if (_active) _anim.repeat();
  }

  @override
  void didUpdateWidget(SvipMicEffect old) {
    super.didUpdateWidget(old);
    if (_active && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!_active && _anim.isAnimating) {
      _anim.stop();
      _anim.value = 0;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = SvipDecor.styleOf(widget.tier);
    if (style == null || !_active) return const SizedBox.shrink();
    final amp = 0.45 + 0.55 * widget.level.clamp(0.0, 1.0);
    final box = widget.size * 1.55;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) {
          final wave = math.sin(_anim.value * math.pi * 2);
          final pulse = 0.5 + 0.5 * wave;
          return SizedBox(
            width: box,
            height: box,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                CustomPaint(
                  size: Size.square(box),
                  painter: _SvipRingPainter(
                    style,
                    _anim.value,
                    amp,
                    widget.tier,
                  ),
                ),
                Opacity(
                  opacity: 0.45 + 0.45 * pulse,
                  child: Transform.rotate(
                    angle: wave * 0.05,
                    child: Transform.scale(
                      scale: 0.90 + 0.12 * amp * pulse,
                      child: Image.asset(
                        SvipDecor.waveAsset(widget.tier) ??
                            SvipDecor.frameAsset(widget.tier),
                        filterQuality: FilterQuality.high,
                        width: box,
                        height: box,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Functional seated mic wave for VIP/SVIP users. SVIP wins over
/// VIP, and the wave moves only while the seated user is really
/// speaking and unmuted.
class TierMicWaveEffect extends StatelessWidget {
  final int vipTier;
  final int svipTier;
  final bool speaking;
  final bool muted;
  final double level;
  final double size;
  const TierMicWaveEffect({
    super.key,
    required this.vipTier,
    required this.svipTier,
    required this.speaking,
    required this.muted,
    this.level = 0,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    if (!speaking || muted) return const SizedBox.shrink();
    if (SvipDecor.isValid(svipTier)) {
      return SvipMicEffect(
        tier: svipTier,
        speaking: speaking,
        muted: muted,
        level: level,
        size: size,
      );
    }
    if (VipStyle.of(vipTier) != null) {
      return VipMicEffect(
        tier: vipTier,
        speaking: speaking,
        muted: muted,
        level: level,
        size: size,
      );
    }
    return const SizedBox.shrink();
  }
}

class _SvipRingPainter extends CustomPainter {
  final VipStyle style;
  final double t;
  final double amp;
  final int tier;
  const _SvipRingPainter(this.style, this.t, this.amp, this.tier);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = size.width / 3.1;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final r = base * (1 + phase * 0.55 * amp);
      final color = tier == 5
          ? HSVColor.fromAHSV(1, (i * 120 + t * 360) % 360, 0.75, 1).toColor()
          : style.main;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 - phase * 1.8
          ..color = color.withValues(alpha: (1 - phase) * 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(_SvipRingPainter old) =>
      old.t != t || old.amp != amp || old.tier != tier;
}

class _SvipSparklePainter extends CustomPainter {
  final VipStyle style;
  final double t;
  final int tier;
  const _SvipSparklePainter(this.style, this.t, this.tier);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    final count = 6 + tier * 2;
    for (var i = 0; i < count; i++) {
      final a = i / count * math.pi * 2 + t * math.pi * 0.35;
      final twinkle = 0.5 + 0.5 * math.sin(t * math.pi * 4 + i * 1.7);
      if (twinkle < 0.25) continue;
      final p = center + Offset(math.cos(a), math.sin(a)) * radius;
      final s = size.width * 0.023 * (0.6 + twinkle);
      final color = tier == 5
          ? HSVColor.fromAHSV(1, (i * 47 + t * 180) % 360, 0.65, 1).toColor()
          : style.light;
      final path = Path()
        ..moveTo(p.dx, p.dy - s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + s)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - s, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - s)
        ..close();
      canvas.drawPath(
        path,
        Paint()..color = color.withValues(alpha: 0.35 + 0.60 * twinkle),
      );
    }
  }

  @override
  bool shouldRepaint(_SvipSparklePainter old) => old.t != t || old.tier != tier;
}
