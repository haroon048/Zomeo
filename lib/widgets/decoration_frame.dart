import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/economy_catalog.dart';
import '../models/store_item.dart';
import 'entry_effect.dart';

/// Premium decoration system for the Zomeo earning platform.
///
/// Design language: mature luxury only — metallic gold, diamond,
/// ruby, emerald, platinum, crystal and phoenix fire. No cartoon
/// motifs (no butterflies, flowers or hearts). Every item is drawn
/// in code with layered metal gradients, faceted gems, laurel and
/// a slow moving shine, so it reads as a paid platform cosmetic
/// at both store-preview size and small room-seat size.
class DecorationAnimations {
  static bool enabled = true;
}

enum DecorationMotif {
  crown, // Imperial Gold — crown + laurel
  rose, // Ruby Crystal — faceted ruby ring
  wings, // Royal Amethyst — crown + swept metal wings
  star, // Neon Elite — diamond neon ring
  moon, // Platinum Swan — platinum ring, swan crest
  cherry, // Phoenix Fire — flame wings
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
      'golden-frame' => DecorationMotif.crown,
      'rose-frame' => DecorationMotif.rose,
      'royal-frame' => DecorationMotif.wings,
      'star-frame' => DecorationMotif.star,
      'night-frame' => DecorationMotif.moon,
      'cherry-frame' => DecorationMotif.cherry,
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
const _amethyst = _Pal(
  Color(0xFF160B33),
  Color(0xFF3B1D7A),
  Color(0xFF7C4DFF),
  Color(0xFFB388FF),
  Color(0xFFE6DBFF),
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
const _warrior = _Pal(
  Color(0xFF200A08),
  Color(0xFF6D1F16),
  Color(0xFFC98A3D),
  Color(0xFFF0C987),
  Color(0xFFFFF3E0),
  Color(0xFFDC2626),
);

_Pal _palFor(DecorationMotif motif) => switch (motif) {
  DecorationMotif.crown ||
  DecorationMotif.goldSeat ||
  DecorationMotif.goldWave => _gold,
  DecorationMotif.rose || DecorationMotif.throne => _ruby,
  DecorationMotif.wings => _amethyst,
  DecorationMotif.star || DecorationMotif.rainbow => _neon,
  DecorationMotif.moon || DecorationMotif.flower => _platinum,
  DecorationMotif.cherry || DecorationMotif.fire => _phoenix,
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

/// Avatar frame: one premium ring with crest, gems and laurel.
/// Rendered in two layers so the crest sits in front of the avatar
/// edge while the glow sits behind it.
class AnimatedDecorationFrame extends StatelessWidget {
  final String frameId;
  final double size;
  final Widget child;
  final bool animate;
  const AnimatedDecorationFrame({
    super.key,
    required this.frameId,
    required this.size,
    required this.child,
    this.animate = true,
  });

  static const _assetFrames = {
    'ice-dragon-frame',
    'royal-crown-frame',
    'pagoda-dragon-frame',
    'white-fire-dragon-frame',
    'admin-dragon-frame',
    'dragon-snake-frame',
    'pagoda-girl-frame',
    'twin-dragon-frame',
    'warrior-queen-frame',
  };

  @override
  Widget build(BuildContext context) {
    final style = DecorationStyle.forId(frameId);
    final outer = size * 1.34;
    Widget drawn(double t) => Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _FramePainter(style: style, t: t, front: false),
          ),
        ),
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _FramePainter(style: style, t: t, front: true),
            ),
          ),
        ),
      ],
    );
    return SizedBox(
      width: outer,
      height: outer,
      child: _AnimatedDecoration(
        duration: const Duration(seconds: 7),
        animate: animate,
        builder: (_, t) {
          if (!_assetFrames.contains(frameId)) return drawn(t);
          final art = size * 1.9;
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              child,
              IgnorePointer(
                child: OverflowBox(
                  maxWidth: art,
                  maxHeight: art,
                  child: SizedBox(
                    width: art,
                    height: art,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.asset(
                          'assets/frames/$frameId.png',
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) => drawn(t),
                        ),
                        CustomPaint(
                          painter: _AssetSparklePainter(
                            t: t,
                            colors: style.colors,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Animated shine + sparkles over an asset frame, so the supplied
/// artwork still glows/moves like the animated previews.
class _AssetSparklePainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  const _AssetSparklePainter({required this.t, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ringR = size.width * 0.285;
    final shine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.012
      ..strokeCap = StrokeCap.round
      ..color = Colors.white.withValues(alpha: 0.55);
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
      shine..color = colors.first.withValues(alpha: 0.7),
    );
    for (var i = 0; i < 8; i++) {
      final phase = (t + i / 8) % 1;
      final twinkle = math.sin(phase * math.pi);
      if (twinkle <= 0.15) continue;
      final angle = i * math.pi / 4 + 0.4;
      final r = ringR * (1.12 + (i % 3) * 0.16);
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      final s = size.width * 0.02 * twinkle;
      final paint = Paint()
        ..color = (i.isEven ? Colors.white : colors.first).withValues(
          alpha: 0.85 * twinkle,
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
      old.t != t || old.colors != colors;
}

/// Seat decoration: dark jewel disc + metal ring + pedestal.
/// On a room seat this is the ONE frame shown; the avatar frame is
/// not layered inside it (see room seat composition).
class SeatDecoration extends StatelessWidget {
  final String seatFrameId;
  final bool speaking;
  final bool animate;
  final Widget child;
  const SeatDecoration({
    super.key,
    required this.seatFrameId,
    required this.child,
    this.speaking = false,
    this.animate = true,
  });

  @override
  Widget build(BuildContext context) {
    if (seatFrameId.isEmpty) return child;
    final style = DecorationStyle.forId(seatFrameId);
    return SizedBox(
      width: 62,
      height: 58,
      child: _AnimatedDecoration(
        duration: const Duration(seconds: 6),
        animate: animate,
        builder: (_, t) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _SeatPainter(
                  style: style,
                  t: t,
                  speaking: speaking,
                  front: false,
                ),
              ),
            ),
            Padding(padding: const EdgeInsets.only(bottom: 6), child: child),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SeatPainter(
                    style: style,
                    t: t,
                    speaking: speaking,
                    front: true,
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
        return AnimatedDecorationFrame(
          frameId: item.id,
          size: 58,
          animate: animate,
          child: sampleAvatar,
        );
      case 'Seat Frame':
        return Transform.scale(
          scale: 1.45,
          child: SeatDecoration(
            seatFrameId: item.id,
            speaking: true,
            animate: animate,
            child: sampleAvatar,
          ),
        );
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

/// Four-point diamond sparkle.
void _sparkle(Canvas canvas, Offset c, double s, Color color, double alpha) {
  if (alpha <= 0.02) return;
  final p = Path()
    ..moveTo(c.dx, c.dy - s)
    ..quadraticBezierTo(c.dx, c.dy, c.dx + s, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + s)
    ..quadraticBezierTo(c.dx, c.dy, c.dx - s, c.dy)
    ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - s)
    ..close();
  canvas.drawPath(p, Paint()..color = color.withValues(alpha: alpha));
}

/// Laurel branch: tapered metal leaves along an arc.
void _laurel(
  Canvas canvas,
  Offset c,
  double r,
  double startDeg,
  double endDeg,
  _Pal pal,
  double leaf,
) {
  const count = 7;
  for (var i = 0; i < count; i++) {
    final f = i / (count - 1);
    final a = (startDeg + (endDeg - startDeg) * f) * math.pi / 180;
    final pos = c + Offset(math.cos(a), math.sin(a)) * r;
    final scale = 0.65 + 0.5 * math.sin(f * math.pi);
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(a + math.pi / 2.6);
    final p = Path()
      ..moveTo(0, -leaf * scale)
      ..quadraticBezierTo(
        leaf * 0.42 * scale,
        -leaf * 0.2 * scale,
        0,
        leaf * scale,
      )
      ..quadraticBezierTo(
        -leaf * 0.42 * scale,
        -leaf * 0.2 * scale,
        0,
        -leaf * scale,
      )
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [pal.light, pal.primary, pal.dark],
            ).createShader(
              Rect.fromLTWH(-leaf, -leaf * scale, leaf * 2, leaf * 2 * scale),
            ),
    );
    canvas.restore();
  }
}

/// Elegant crown crest with three points and gems.
void _crown(Canvas canvas, Offset c, double w, _Pal pal) {
  final h = w * 0.62;
  final p = Path()
    ..moveTo(c.dx - w / 2, c.dy + h / 2)
    ..lineTo(c.dx - w / 2, c.dy - h * 0.18)
    ..lineTo(c.dx - w * 0.24, c.dy + h * 0.08)
    ..lineTo(c.dx, c.dy - h / 2)
    ..lineTo(c.dx + w * 0.24, c.dy + h * 0.08)
    ..lineTo(c.dx + w / 2, c.dy - h * 0.18)
    ..lineTo(c.dx + w / 2, c.dy + h / 2)
    ..close();
  canvas.drawPath(
    p,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [pal.light, pal.primary, pal.dark],
      ).createShader(Rect.fromCenter(center: c, width: w, height: h)),
  );
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy + h * 0.42),
        width: w * 1.04,
        height: h * 0.24,
      ),
      Radius.circular(h * 0.12),
    ),
    Paint()..color = pal.dark,
  );
  _gem(canvas, Offset(c.dx, c.dy + h * 0.08), w * 0.11, pal.accent, pal.light);
  for (final dx in [-0.32, 0.32]) {
    canvas.drawCircle(
      Offset(c.dx + w * dx, c.dy + h * 0.14),
      w * 0.045,
      Paint()..color = pal.light,
    );
  }
  for (final dx in [-0.5, 0.0, 0.5]) {
    final y = dx == 0 ? c.dy - h / 2 : c.dy - h * 0.18;
    canvas.drawCircle(
      Offset(c.dx + w * dx, y - w * 0.05),
      w * 0.055,
      Paint()..color = pal.secondary,
    );
  }
}

/// Swept metal wing (royal / phoenix), mirrored by [dir].
void _wing(Canvas canvas, Offset base, double len, double dir, _Pal pal) {
  for (var i = 0; i < 3; i++) {
    final f = i / 2;
    final tip =
        base + Offset(dir * len * (1 - f * 0.28), -len * (0.34 - f * 0.3));
    final p = Path()
      ..moveTo(base.dx, base.dy + len * 0.10 * i)
      ..quadraticBezierTo(
        base.dx + dir * len * 0.55,
        base.dy - len * (0.30 - f * 0.22),
        tip.dx,
        tip.dy,
      )
      ..quadraticBezierTo(
        base.dx + dir * len * 0.5,
        base.dy + len * (0.02 + f * 0.1),
        base.dx,
        base.dy + len * (0.16 + 0.1 * i),
      )
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          colors: [pal.dark, pal.primary, pal.light],
        ).createShader(Rect.fromCircle(center: base, radius: len)),
    );
  }
}

// ---------------------------------------------------------------------------
// Premium scene helpers — dragons, pagoda, scepters, horse (original art)
// ---------------------------------------------------------------------------

/// Serpentine scaled body along an arc around the ring, with dorsal
/// spikes and a finned tail. [flip] mirrors the sweep direction.
void _dragonBody(
  Canvas canvas,
  Offset c,
  double r,
  _Pal pal,
  double t, {
  required double startDeg,
  required double sweepDeg,
  double thickness = 0.16,
  Color? bodyColor,
}) {
  const segments = 26;
  final base = bodyColor ?? pal.primary;
  for (var i = segments; i >= 0; i--) {
    final f = i / segments;
    final a = (startDeg + sweepDeg * f) * math.pi / 180;
    final wobble = math.sin((t * 2 + f * 2.4) * math.pi * 2) * r * 0.012;
    final pos = c + Offset(math.cos(a), math.sin(a)) * (r + wobble);
    final taper = 0.35 + 0.65 * math.sin(math.min(1.0, f * 1.15) * math.pi / 2);
    final rad = r * thickness * taper;
    canvas.drawCircle(
      pos,
      rad,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.5),
          colors: [
            Color.lerp(base, Colors.white, 0.55)!,
            base,
            Color.lerp(base, Colors.black, 0.45)!,
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: rad)),
    );
    // Scale arc highlight.
    canvas.drawArc(
      Rect.fromCircle(center: pos, radius: rad * 0.72),
      a + math.pi * 0.7,
      math.pi * 0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, rad * 0.14)
        ..color = pal.light.withValues(alpha: 0.55),
    );
    // Dorsal spike every other segment.
    if (i.isEven && i > 1) {
      final out = Offset(math.cos(a), math.sin(a));
      final tip = pos + out * rad * 1.9;
      final side = Offset(-out.dy, out.dx) * rad * 0.55;
      canvas.drawPath(
        Path()
          ..moveTo(pos.dx + side.dx, pos.dy + side.dy)
          ..lineTo(tip.dx, tip.dy)
          ..lineTo(pos.dx - side.dx, pos.dy - side.dy)
          ..close(),
        Paint()..color = pal.secondary.withValues(alpha: 0.92),
      );
    }
  }
}

/// Dragon head: snout, jaw with fangs, horns, whiskers, glowing eye.
/// Faces [dir] (+1 right, -1 left); gentle bob from [t].
void _dragonHead(
  Canvas canvas,
  Offset pos,
  double s,
  _Pal pal,
  double dir,
  double t, {
  Color? headColor,
}) {
  final bob = math.sin(t * math.pi * 2) * s * 0.05;
  final c = pos + Offset(0, bob);
  final base = headColor ?? pal.primary;
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(dir, 1);
  // Mane spikes behind the skull.
  for (var i = 0; i < 4; i++) {
    final a = math.pi * (0.72 + i * 0.24);
    final tip = Offset(math.cos(a), math.sin(a)) * s * 1.25;
    canvas.drawPath(
      Path()
        ..moveTo(-s * 0.25, -s * 0.1)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(-s * 0.05, s * 0.28)
        ..close(),
      Paint()..color = pal.secondary.withValues(alpha: 0.9),
    );
  }
  // Skull + snout.
  final skull = Path()
    ..moveTo(-s * 0.55, s * 0.42)
    ..quadraticBezierTo(-s * 0.72, -s * 0.35, -s * 0.18, -s * 0.55)
    ..quadraticBezierTo(s * 0.35, -s * 0.62, s * 0.72, -s * 0.28)
    ..lineTo(s * 1.02, -s * 0.02)
    ..quadraticBezierTo(s * 0.6, s * 0.16, s * 0.18, s * 0.14)
    ..quadraticBezierTo(-s * 0.2, s * 0.52, -s * 0.55, s * 0.42)
    ..close();
  canvas.drawPath(
    skull,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color.lerp(base, Colors.white, 0.5)!, base, pal.dark],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: s)),
  );
  // Lower jaw.
  final jaw = Path()
    ..moveTo(-s * 0.3, s * 0.34)
    ..quadraticBezierTo(s * 0.35, s * 0.5, s * 0.82, s * 0.26)
    ..quadraticBezierTo(s * 0.3, s * 0.62, -s * 0.28, s * 0.55)
    ..close();
  canvas.drawPath(jaw, Paint()..color = Color.lerp(base, Colors.black, 0.3)!);
  // Fangs.
  for (final fx in [0.62, 0.86]) {
    canvas.drawPath(
      Path()
        ..moveTo(s * fx, s * 0.08)
        ..lineTo(s * (fx + 0.09), s * 0.08)
        ..lineTo(s * (fx + 0.03), s * 0.3)
        ..close(),
      Paint()..color = Colors.white,
    );
  }
  // Horns sweeping back.
  for (final dy in [-0.42, -0.18]) {
    final horn = Path()
      ..moveTo(-s * 0.18, s * dy)
      ..quadraticBezierTo(
        -s * 0.85,
        s * (dy - 0.42),
        -s * 1.18,
        s * (dy - 0.18),
      )
      ..quadraticBezierTo(-s * 0.7, s * (dy - 0.05), -s * 0.3, s * (dy + 0.16))
      ..close();
    canvas.drawPath(horn, Paint()..color = pal.light);
  }
  // Brow ridge + glowing eye.
  canvas.drawArc(
    Rect.fromCircle(center: Offset(s * 0.18, -s * 0.22), radius: s * 0.24),
    math.pi * 1.05,
    math.pi * 0.8,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.1
      ..strokeCap = StrokeCap.round
      ..color = pal.dark,
  );
  canvas.drawCircle(
    Offset(s * 0.2, -s * 0.16),
    s * 0.13,
    Paint()..color = pal.accent.withValues(alpha: 0.35),
  );
  canvas.drawCircle(
    Offset(s * 0.2, -s * 0.16),
    s * 0.075,
    Paint()..color = pal.accent,
  );
  canvas.drawCircle(
    Offset(s * 0.23, -s * 0.19),
    s * 0.03,
    Paint()..color = Colors.white,
  );
  // Nostril + whiskers.
  canvas.drawCircle(
    Offset(s * 0.88, -s * 0.1),
    s * 0.045,
    Paint()..color = pal.dark,
  );
  for (final dy in [0.02, 0.18]) {
    final wave = math.sin((t * 2 + dy * 4) * math.pi * 2) * s * 0.08;
    canvas.drawPath(
      Path()
        ..moveTo(s * 0.8, s * dy)
        ..quadraticBezierTo(
          s * 1.35,
          s * (dy - 0.12) + wave,
          s * 1.7,
          s * (dy + 0.22) + wave,
        ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.045
        ..strokeCap = StrokeCap.round
        ..color = pal.light.withValues(alpha: 0.9),
    );
  }
  canvas.restore();
}

/// Tiered pagoda silhouette with upturned eaves and a spire.
void _pagoda(Canvas canvas, Offset base, double w, _Pal pal, {int tiers = 3}) {
  final tierH = w * 0.34;
  for (var i = 0; i < tiers; i++) {
    final f = i / tiers;
    final tw = w * (1 - f * 0.42);
    final y = base.dy - tierH * i;
    // Roof with upturned eaves.
    final roof = Path()
      ..moveTo(base.dx - tw * 0.62, y - tierH * 0.52)
      ..quadraticBezierTo(
        base.dx - tw * 0.3,
        y - tierH * 0.78,
        base.dx,
        y - tierH * 0.86,
      )
      ..quadraticBezierTo(
        base.dx + tw * 0.3,
        y - tierH * 0.78,
        base.dx + tw * 0.62,
        y - tierH * 0.52,
      )
      ..quadraticBezierTo(
        base.dx + tw * 0.34,
        y - tierH * 0.62,
        base.dx + tw * 0.3,
        y - tierH * 0.44,
      )
      ..lineTo(base.dx - tw * 0.3, y - tierH * 0.44)
      ..quadraticBezierTo(
        base.dx - tw * 0.34,
        y - tierH * 0.62,
        base.dx - tw * 0.62,
        y - tierH * 0.52,
      )
      ..close();
    canvas.drawPath(
      roof,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.secondary, pal.dark],
        ).createShader(roof.getBounds()),
    );
    // Body with lit window.
    final body = Rect.fromCenter(
      center: Offset(base.dx, y - tierH * 0.22),
      width: tw * 0.56,
      height: tierH * 0.46,
    );
    canvas.drawRect(body, Paint()..color = pal.deep);
    canvas.drawRect(
      Rect.fromCenter(
        center: body.center,
        width: tw * 0.16,
        height: tierH * 0.3,
      ),
      Paint()..color = const Color(0xFFFFD98A).withValues(alpha: 0.95),
    );
  }
  // Spire.
  final topY = base.dy - tierH * tiers - tierH * 0.55;
  canvas.drawLine(
    Offset(base.dx, base.dy - tierH * (tiers - 1) - tierH * 0.8),
    Offset(base.dx, topY),
    Paint()
      ..strokeWidth = w * 0.035
      ..color = pal.secondary,
  );
  _gem(
    canvas,
    Offset(base.dx, topY - w * 0.05),
    w * 0.09,
    pal.accent,
    pal.light,
  );
}

/// Royal scepter leaning outward, orb + cross finial.
void _scepter(Canvas canvas, Offset base, double len, double dir, _Pal pal) {
  final top = base + Offset(dir * len * 0.34, -len);
  canvas.drawLine(
    base,
    top,
    Paint()
      ..strokeWidth = len * 0.055
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [pal.dark, pal.primary, pal.light],
      ).createShader(Rect.fromPoints(base, top)),
  );
  for (var i = 1; i <= 3; i++) {
    final p = Offset.lerp(base, top, i / 4)!;
    canvas.drawCircle(p, len * 0.045, Paint()..color = pal.secondary);
  }
  _gem(
    canvas,
    top + Offset(dir * len * 0.03, -len * 0.1),
    len * 0.13,
    pal.accent,
    pal.light,
  );
  final cross = top + Offset(dir * len * 0.03, -len * 0.3);
  canvas.drawLine(
    cross + Offset(0, -len * 0.09),
    cross + Offset(0, len * 0.09),
    Paint()
      ..strokeWidth = len * 0.04
      ..strokeCap = StrokeCap.round
      ..color = pal.secondary,
  );
  canvas.drawLine(
    cross + Offset(-len * 0.07, -len * 0.03),
    cross + Offset(len * 0.07, -len * 0.03),
    Paint()
      ..strokeWidth = len * 0.04
      ..strokeCap = StrokeCap.round
      ..color = pal.secondary,
  );
}

/// Flickering flame wisps around the ring.
void _flames(
  Canvas canvas,
  Offset c,
  double r,
  _Pal pal,
  double t, {
  Color? color,
}) {
  final base = color ?? pal.accent;
  for (var i = 0; i < 9; i++) {
    final a = i * math.pi * 2 / 9 + 0.35;
    final flick = 0.75 + 0.45 * math.sin((t * 3 + i * 0.61) * math.pi * 2);
    final pos = c + Offset(math.cos(a), math.sin(a)) * r;
    final out = Offset(math.cos(a), math.sin(a));
    final side = Offset(-out.dy, out.dx);
    final len = r * 0.34 * flick;
    final wid = r * 0.11;
    final p = Path()
      ..moveTo(pos.dx - side.dx * wid, pos.dy - side.dy * wid)
      ..quadraticBezierTo(
        pos.dx + out.dx * len * 0.5 - side.dx * wid * 0.4,
        pos.dy + out.dy * len * 0.5 - side.dy * wid * 0.4,
        pos.dx + out.dx * len + side.dx * wid * 0.55,
        pos.dy + out.dy * len + side.dy * wid * 0.55,
      )
      ..quadraticBezierTo(
        pos.dx + out.dx * len * 0.42 + side.dx * wid * 0.5,
        pos.dy + out.dy * len * 0.42 + side.dy * wid * 0.5,
        pos.dx + side.dx * wid,
        pos.dy + side.dy * wid,
      )
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFFFF3C4).withValues(alpha: 0.95),
            base.withValues(alpha: 0.85),
            base.withValues(alpha: 0.1),
          ],
        ).createShader(Rect.fromCircle(center: pos, radius: len)),
    );
  }
}

/// Ice crystal shards radiating from the ring.
void _iceShards(Canvas canvas, Offset c, double r, _Pal pal, double t) {
  for (var i = 0; i < 10; i++) {
    final a = i * math.pi * 2 / 10 + 0.2;
    final grow = 0.85 + 0.25 * math.sin((t * 2 + i * 0.43) * math.pi * 2);
    final pos = c + Offset(math.cos(a), math.sin(a)) * r;
    final out = Offset(math.cos(a), math.sin(a));
    final side = Offset(-out.dy, out.dx);
    final len = r * (i.isEven ? 0.42 : 0.28) * grow;
    final wid = r * 0.075;
    final tip = pos + out * len;
    canvas.drawPath(
      Path()
        ..moveTo(pos.dx - side.dx * wid, pos.dy - side.dy * wid)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(pos.dx + side.dx * wid, pos.dy + side.dy * wid)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          colors: [pal.light, pal.primary.withValues(alpha: 0.55)],
        ).createShader(Rect.fromCircle(center: pos, radius: len)),
    );
    canvas.drawLine(
      pos,
      tip,
      Paint()
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.8),
    );
  }
}

/// Rearing horse silhouette (warrior queen), facing [dir].
void _horse(Canvas canvas, Offset c, double w, _Pal pal, double dir) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(dir * w / 100, w / 100);
  final body = Path()
    ..moveTo(-38, 30)
    ..quadraticBezierTo(-46, 2, -34, -14) // hindquarter
    ..quadraticBezierTo(-18, -26, 2, -24) // back
    ..quadraticBezierTo(14, -40, 26, -52) // neck up
    ..lineTo(34, -60) // ears
    ..lineTo(38, -50)
    ..quadraticBezierTo(50, -44, 52, -34) // face
    ..quadraticBezierTo(42, -28, 34, -30) // jaw
    ..quadraticBezierTo(26, -16, 24, -2) // chest
    ..lineTo(38, 16) // raised foreleg
    ..lineTo(34, 22)
    ..lineTo(18, 8)
    ..lineTo(14, 26) // second foreleg
    ..lineTo(8, 26)
    ..lineTo(4, 6)
    ..quadraticBezierTo(-12, 12, -20, 8) // belly
    ..lineTo(-16, 34) // hind leg
    ..lineTo(-22, 34)
    ..lineTo(-28, 12)
    ..lineTo(-34, 34)
    ..lineTo(-40, 34)
    ..close();
  canvas.drawPath(
    body,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF3A2418), Color(0xFF140B06)],
      ).createShader(const Rect.fromLTWH(-50, -62, 104, 98)),
  );
  // Flowing mane + tail in metal.
  final mane = Path()
    ..moveTo(28, -56)
    ..quadraticBezierTo(6, -44, 0, -24)
    ..quadraticBezierTo(12, -34, 20, -30)
    ..quadraticBezierTo(14, -44, 24, -50)
    ..close();
  canvas.drawPath(mane, Paint()..color = pal.primary);
  final tail = Path()
    ..moveTo(-38, -12)
    ..quadraticBezierTo(-58, 6, -52, 36)
    ..quadraticBezierTo(-44, 14, -32, 4)
    ..close();
  canvas.drawPath(tail, Paint()..color = pal.primary);
  // Saddle cloth + eye.
  canvas.drawPath(
    Path()
      ..moveTo(-14, -22)
      ..lineTo(8, -22)
      ..lineTo(4, -4)
      ..lineTo(-10, -4)
      ..close(),
    Paint()..color = pal.accent,
  );
  canvas.drawCircle(const Offset(36, -42), 2.2, Paint()..color = pal.light);
  canvas.restore();
}

/// Elegant lady silhouette with bun, hairpin and fan (pagoda girl).
void _lady(Canvas canvas, Offset c, double s, _Pal pal, double dir) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.scale(dir, 1);
  // Flowing robe.
  final robe = Path()
    ..moveTo(0, -s * 0.42)
    ..quadraticBezierTo(s * 0.34, -s * 0.1, s * 0.52, s * 0.72)
    ..quadraticBezierTo(0, s * 0.92, -s * 0.58, s * 0.72)
    ..quadraticBezierTo(-s * 0.3, s * 0.05, -s * 0.16, -s * 0.4)
    ..close();
  canvas.drawPath(
    robe,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [pal.primary, pal.dark],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: s)),
  );
  // Sash.
  canvas.drawPath(
    Path()
      ..moveTo(-s * 0.2, -s * 0.05)
      ..quadraticBezierTo(0, s * 0.08, s * 0.26, -s * 0.02)
      ..lineTo(s * 0.3, s * 0.12)
      ..quadraticBezierTo(0, s * 0.24, -s * 0.24, s * 0.1)
      ..close(),
    Paint()..color = pal.accent,
  );
  // Head profile + hair bun.
  canvas.drawCircle(
    Offset(s * 0.02, -s * 0.62),
    s * 0.21,
    Paint()..color = const Color(0xFFF2D5C4),
  );
  final hair = Path()
    ..moveTo(-s * 0.2, -s * 0.55)
    ..quadraticBezierTo(-s * 0.24, -s * 0.88, s * 0.05, -s * 0.86)
    ..quadraticBezierTo(s * 0.24, -s * 0.84, s * 0.22, -s * 0.62)
    ..quadraticBezierTo(s * 0.05, -s * 0.72, -s * 0.2, -s * 0.55)
    ..close();
  canvas.drawPath(hair, Paint()..color = const Color(0xFF1C1216));
  canvas.drawCircle(
    Offset(-s * 0.16, -s * 0.88),
    s * 0.13,
    Paint()..color = const Color(0xFF1C1216),
  );
  // Gold hairpin with dangling gem.
  canvas.drawLine(
    Offset(-s * 0.34, -s * 0.98),
    Offset(s * 0.02, -s * 0.8),
    Paint()
      ..strokeWidth = s * 0.045
      ..strokeCap = StrokeCap.round
      ..color = pal.accent,
  );
  _gem(
    canvas,
    Offset(-s * 0.36, -s * 0.82),
    s * 0.09,
    pal.secondary,
    pal.light,
  );
  // Fan in hand.
  final fanC = Offset(s * 0.44, -s * 0.18);
  canvas.drawArc(
    Rect.fromCircle(center: fanC, radius: s * 0.34),
    -math.pi * 0.95,
    math.pi * 0.85,
    true,
    Paint()..color = pal.light.withValues(alpha: 0.95),
  );
  for (var i = 0; i < 5; i++) {
    final a = -math.pi * 0.95 + i * math.pi * 0.85 / 4;
    canvas.drawLine(
      fanC,
      fanC + Offset(math.cos(a), math.sin(a)) * s * 0.34,
      Paint()
        ..strokeWidth = s * 0.025
        ..color = pal.primary,
    );
  }
  canvas.restore();
}

// ---------------------------------------------------------------------------
// Avatar frame painter
// ---------------------------------------------------------------------------

class _FramePainter extends CustomPainter {
  final DecorationStyle style;
  final double t;
  final bool front;
  const _FramePainter({
    required this.style,
    required this.t,
    required this.front,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pal = _palFor(style.motif);
    final c = Offset(size.width / 2, size.height / 2);
    final outer = size.width;
    final r = outer * 0.395;
    final ringW = outer * 0.052;

    if (!front) {
      // Jewel glow behind the avatar.
      canvas.drawCircle(
        c,
        r * 1.16,
        Paint()
          ..shader = RadialGradient(
            colors: [
              pal.primary.withValues(alpha: 0.34),
              pal.primary.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r * 1.16)),
      );
      // Laurel branches low on both sides.
      _laurel(canvas, c, r * 1.04, 118, 196, pal, outer * 0.045);
      _laurel(canvas, c, r * 1.04, 64, -16, pal, outer * 0.045);
      if (style.motif == DecorationMotif.wings ||
          style.motif == DecorationMotif.cherry ||
          style.motif == DecorationMotif.royalCrown ||
          style.motif == DecorationMotif.adminDragon) {
        final flap = 1 + 0.06 * math.sin(t * math.pi * 2);
        _wing(
          canvas,
          c + Offset(-r * 0.82, -r * 0.34),
          outer * 0.30 * flap,
          -1,
          pal,
        );
        _wing(
          canvas,
          c + Offset(r * 0.82, -r * 0.34),
          outer * 0.30 * flap,
          1,
          pal,
        );
      }
      // Premium scene frames: original drawn art behind the avatar.
      switch (style.motif) {
        case DecorationMotif.iceDragon:
          _iceShards(canvas, c, r * 1.14, pal, t);
          _dragonBody(
            canvas,
            c,
            r * 1.17,
            pal,
            t,
            startDeg: 150,
            sweepDeg: 235,
            thickness: 0.20,
          );
          _dragonHead(
            canvas,
            c + Offset(r * 1.18, -r * 0.92),
            outer * 0.155,
            pal,
            1,
            t,
          );
        case DecorationMotif.royalCrown:
          _scepter(
            canvas,
            c + Offset(-r * 1.14, r * 0.78),
            outer * 0.58,
            -1,
            pal,
          );
          _scepter(
            canvas,
            c + Offset(r * 1.14, r * 0.78),
            outer * 0.58,
            1,
            pal,
          );
        case DecorationMotif.pagodaDragon:
          _pagoda(canvas, c + Offset(-r * 1.16, r * 0.92), outer * 0.44, pal);
          _dragonBody(
            canvas,
            c,
            r * 1.17,
            pal,
            t,
            startDeg: 205,
            sweepDeg: 225,
            thickness: 0.20,
          );
          _dragonHead(
            canvas,
            c + Offset(r * 1.04, -r * 0.96),
            outer * 0.145,
            pal,
            1,
            t,
          );
        case DecorationMotif.whiteFireDragon:
          _flames(canvas, c, r * 1.15, pal, t);
          _dragonBody(
            canvas,
            c,
            r * 1.17,
            pal,
            t,
            startDeg: 140,
            sweepDeg: 245,
            thickness: 0.20,
            bodyColor: const Color(0xFFF3E9D7),
          );
          _dragonHead(
            canvas,
            c + Offset(r * 1.1, -r * 0.88),
            outer * 0.155,
            pal,
            1,
            t,
            headColor: const Color(0xFFF3E9D7),
          );
        case DecorationMotif.adminDragon:
          _dragonBody(
            canvas,
            c,
            r * 1.18,
            pal,
            t,
            startDeg: 165,
            sweepDeg: 150,
            thickness: 0.17,
          );
          _dragonBody(
            canvas,
            c,
            r * 1.18,
            pal,
            t,
            startDeg: 15,
            sweepDeg: -150,
            thickness: 0.17,
          );
          _dragonHead(
            canvas,
            c + Offset(-r * 1.12, -r * 0.84),
            outer * 0.135,
            pal,
            -1,
            t,
          );
          _dragonHead(
            canvas,
            c + Offset(r * 1.12, -r * 0.84),
            outer * 0.135,
            pal,
            1,
            t,
          );
        case DecorationMotif.dragonSnake:
          _dragonBody(
            canvas,
            c,
            r * 1.18,
            pal,
            t,
            startDeg: 120,
            sweepDeg: 290,
            thickness: 0.17,
          );
          _dragonHead(
            canvas,
            c + Offset(r * 0.78, -r * 1.12),
            outer * 0.14,
            pal,
            1,
            t,
          );
          // Forked tongue flick.
          final tongue = c + Offset(r * 0.78 + outer * 0.22, -r * 1.1);
          final flick = 0.6 + 0.4 * math.sin(t * math.pi * 6);
          for (final dy in [-0.03, 0.03]) {
            canvas.drawLine(
              tongue,
              tongue + Offset(outer * 0.07 * flick, outer * dy),
              Paint()
                ..strokeWidth = outer * 0.012
                ..strokeCap = StrokeCap.round
                ..color = pal.accent,
            );
          }
        case DecorationMotif.pagodaGirl:
          _pagoda(
            canvas,
            c + Offset(r * 1.16, r * 0.94),
            outer * 0.46,
            pal,
            tiers: 4,
          );
          _lady(canvas, c + Offset(-r * 1.2, r * 0.36), outer * 0.38, pal, 1);
          // Drifting petals / lanterns.
          for (var i = 0; i < 5; i++) {
            final a = i * math.pi * 2 / 5 + t * math.pi * 2;
            final pos = c + Offset(math.cos(a), math.sin(a)) * r * 1.18;
            _sparkle(canvas, pos, outer * 0.028, pal.primary, 0.8);
          }
        case DecorationMotif.twinDragon:
          _dragonBody(
            canvas,
            c,
            r * 1.18,
            pal,
            t,
            startDeg: 95,
            sweepDeg: 180,
            thickness: 0.19,
            bodyColor: const Color(0xFF23232E),
          );
          _dragonBody(
            canvas,
            c,
            r * 1.18,
            pal,
            t,
            startDeg: -85,
            sweepDeg: 180,
            thickness: 0.19,
            bodyColor: const Color(0xFFF5F7FA),
          );
          _dragonHead(
            canvas,
            c + Offset(-r * 1.1, -r * 0.78),
            outer * 0.13,
            pal,
            -1,
            t,
            headColor: const Color(0xFF23232E),
          );
          _dragonHead(
            canvas,
            c + Offset(r * 1.1, r * 0.78),
            outer * 0.13,
            pal,
            1,
            t,
            headColor: const Color(0xFFF5F7FA),
          );
        case DecorationMotif.warriorQueen:
          _horse(canvas, c + Offset(-r * 1.12, r * 0.58), outer * 0.72, pal, 1);
          _flames(canvas, c, r * 1.14, pal, t, color: const Color(0xFFDC2626));
        default:
          break;
      }
      return;
    }

    _ring(canvas, c, r, ringW, pal, t);

    // Faceted gems set into the ring.
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + math.pi / 8;
      final pos = c + Offset(math.cos(a), math.sin(a)) * r;
      _gem(
        canvas,
        pos,
        outer * (i.isEven ? 0.030 : 0.022),
        i.isEven ? pal.accent : pal.secondary,
        pal.light,
      );
    }

    // Moving shine comet on the metal.
    final cometA = t * math.pi * 2 - math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      cometA,
      0.85,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = ringW * 0.55
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.55),
    );

    // Crest at the top, per motif.
    final crest = Offset(c.dx, c.dy - r - outer * 0.018);
    switch (style.motif) {
      case DecorationMotif.crown:
      case DecorationMotif.wings:
      case DecorationMotif.royalCrown:
      case DecorationMotif.adminDragon:
        _crown(canvas, crest, outer * 0.40, pal);
      case DecorationMotif.warriorQueen:
        _crown(canvas, crest, outer * 0.34, pal);
        // Crossed sword behind the crown.
        canvas.drawLine(
          crest + Offset(outer * 0.16, outer * 0.10),
          crest + Offset(-outer * 0.13, -outer * 0.16),
          Paint()
            ..strokeWidth = outer * 0.022
            ..strokeCap = StrokeCap.round
            ..color = pal.light,
        );
        _gem(
          canvas,
          crest + Offset(outer * 0.17, outer * 0.11),
          outer * 0.035,
          pal.accent,
          pal.light,
        );
      case DecorationMotif.iceDragon:
      case DecorationMotif.pagodaDragon:
      case DecorationMotif.whiteFireDragon:
      case DecorationMotif.dragonSnake:
      case DecorationMotif.pagodaGirl:
      case DecorationMotif.twinDragon:
        _gem(canvas, crest, outer * 0.07, pal.accent, pal.light);
        _sparkle(
          canvas,
          crest + Offset(-outer * 0.12, 0),
          outer * 0.04,
          pal.light,
          0.9,
        );
        _sparkle(
          canvas,
          crest + Offset(outer * 0.12, 0),
          outer * 0.04,
          pal.light,
          0.9,
        );
      case DecorationMotif.moon:
        // Swan neck curve + diamond.
        final p = Path()
          ..moveTo(crest.dx - outer * 0.10, crest.dy + outer * 0.05)
          ..quadraticBezierTo(
            crest.dx - outer * 0.02,
            crest.dy - outer * 0.13,
            crest.dx + outer * 0.07,
            crest.dy - outer * 0.06,
          )
          ..quadraticBezierTo(
            crest.dx + outer * 0.13,
            crest.dy - outer * 0.01,
            crest.dx + outer * 0.08,
            crest.dy + outer * 0.04,
          );
        canvas.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = outer * 0.028
            ..strokeCap = StrokeCap.round
            ..color = pal.secondary,
        );
        _gem(
          canvas,
          crest + Offset(0, outer * 0.045),
          outer * 0.045,
          pal.accent,
          pal.light,
        );
      case DecorationMotif.cherry:
        _gem(canvas, crest, outer * 0.055, pal.accent, pal.light);
        _sparkle(
          canvas,
          crest + Offset(-outer * 0.11, -outer * 0.02),
          outer * 0.045,
          pal.secondary,
          0.9,
        );
        _sparkle(
          canvas,
          crest + Offset(outer * 0.11, -outer * 0.02),
          outer * 0.045,
          pal.secondary,
          0.9,
        );
      default:
        _gem(canvas, crest, outer * 0.062, pal.accent, pal.light);
    }

    // Bottom shield plaque.
    final plaque = Offset(c.dx, c.dy + r + outer * 0.012);
    final pw = outer * 0.13;
    final ph = outer * 0.15;
    final shield = Path()
      ..moveTo(plaque.dx - pw / 2, plaque.dy - ph / 2)
      ..lineTo(plaque.dx + pw / 2, plaque.dy - ph / 2)
      ..lineTo(plaque.dx + pw / 2, plaque.dy + ph * 0.08)
      ..quadraticBezierTo(
        plaque.dx + pw / 2,
        plaque.dy + ph * 0.42,
        plaque.dx,
        plaque.dy + ph / 2,
      )
      ..quadraticBezierTo(
        plaque.dx - pw / 2,
        plaque.dy + ph * 0.42,
        plaque.dx - pw / 2,
        plaque.dy + ph * 0.08,
      )
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.secondary, pal.primary, pal.dark],
        ).createShader(Rect.fromCenter(center: plaque, width: pw, height: ph)),
    );
    if (style.motif == DecorationMotif.adminDragon) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'ADMIN',
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: outer * 0.09,
            fontWeight: FontWeight.w900,
            letterSpacing: outer * 0.012,
            color: pal.deep,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      // Wider gold nameplate for the ADMIN wordmark.
      final plate = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: plaque,
          width: tp.width + outer * 0.09,
          height: ph * 0.92,
        ),
        Radius.circular(ph * 0.3),
      );
      canvas.drawRRect(
        plate,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [pal.light, pal.primary, pal.dark],
          ).createShader(plate.outerRect),
      );
      tp.paint(canvas, plaque - Offset(tp.width / 2, tp.height / 2));
    } else {
      _gem(canvas, plaque, outer * 0.032, pal.deep, pal.light);
    }

    // Twinkling diamond sparkles.
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2 + 0.6;
      final pos = c + Offset(math.cos(a), math.sin(a)) * r * 1.13;
      final tw =
          0.35 +
          0.65 * (0.5 + 0.5 * math.sin((t * 2 + i * 0.37) * math.pi * 2));
      _sparkle(canvas, pos, outer * 0.032, pal.light, tw);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.t != t || old.style != style || old.front != front;
}

// ---------------------------------------------------------------------------
// Seat painter — dark jewel disc, metal ring, pedestal
// ---------------------------------------------------------------------------

class _SeatPainter extends CustomPainter {
  final DecorationStyle style;
  final double t;
  final bool speaking;
  final bool front;
  const _SeatPainter({
    required this.style,
    required this.t,
    required this.speaking,
    required this.front,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final pal = _palFor(style.motif);
    final c = Offset(size.width / 2, size.height / 2 - 3);
    final r = size.width * 0.40;

    if (!front) {
      // Throne back for the ruby seat: tall arch behind the avatar.
      if (style.motif == DecorationMotif.throne) {
        final arch = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy - r * 0.18),
            width: r * 1.72,
            height: r * 2.05,
          ),
          Radius.circular(r * 0.86),
        );
        canvas.drawRRect(
          arch,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [pal.dark, pal.deep],
            ).createShader(arch.outerRect),
        );
        canvas.drawRRect(
          arch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..shader = _metalSweep(arch.outerRect, pal, t),
        );
      }
      // Jewel disc.
      canvas.drawCircle(
        c,
        r * 1.08,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.45),
            colors: [pal.dark, pal.deep],
          ).createShader(Rect.fromCircle(center: c, radius: r * 1.08)),
      );
      canvas.drawCircle(
        c,
        r * 1.22,
        Paint()
          ..shader = RadialGradient(
            colors: [
              pal.primary.withValues(alpha: speaking ? 0.42 : 0.24),
              pal.primary.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r * 1.22)),
      );
      _laurel(canvas, c, r * 1.02, 122, 192, pal, size.width * 0.055);
      _laurel(canvas, c, r * 1.02, 58, -12, pal, size.width * 0.055);
      // Pedestal platform.
      final baseY = c.dy + r * 1.02;
      final pedestal = Path()
        ..moveTo(c.dx - r * 0.78, baseY)
        ..lineTo(c.dx + r * 0.78, baseY)
        ..lineTo(c.dx + r * 0.58, baseY + size.height * 0.13)
        ..lineTo(c.dx - r * 0.58, baseY + size.height * 0.13)
        ..close();
      canvas.drawPath(
        pedestal,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [pal.secondary, pal.primary, pal.dark],
          ).createShader(pedestal.getBounds()),
      );
      _gem(
        canvas,
        Offset(c.dx, baseY + size.height * 0.065),
        size.width * 0.045,
        pal.accent,
        pal.light,
      );
      return;
    }

    _ring(canvas, c, r, size.width * 0.055, pal, t);
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 + math.pi / 6;
      _gem(
        canvas,
        c + Offset(math.cos(a), math.sin(a)) * r,
        size.width * 0.034,
        i.isEven ? pal.accent : pal.secondary,
        pal.light,
      );
    }
    final crest = Offset(c.dx, c.dy - r - 2);
    if (style.motif == DecorationMotif.throne ||
        style.motif == DecorationMotif.goldSeat) {
      _crown(canvas, crest, size.width * 0.34, pal);
    } else {
      _gem(canvas, crest, size.width * 0.065, pal.accent, pal.light);
    }
    final cometA = t * math.pi * 2 - math.pi / 2;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      cometA,
      0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.03
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.5),
    );
  }

  @override
  bool shouldRepaint(_SeatPainter old) =>
      old.t != t ||
      old.style != style ||
      old.speaking != speaking ||
      old.front != front;
}

// ---------------------------------------------------------------------------
// Mic wave painters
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
    const bars = 11;
    final barW = size.width / (bars * 1.9);
    for (var i = 0; i < bars; i++) {
      final f = i / (bars - 1);
      final envelope = math.sin(f * math.pi);
      final wave = speaking
          ? 0.35 +
                0.65 * (0.5 + 0.5 * math.sin((t * 2.2 + f * 1.6) * math.pi * 2))
          : 0.30;
      final h = size.height * (0.18 + 0.82 * envelope * wave);
      final x = size.width * (0.06 + 0.88 * f);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, size.height / 2),
          width: barW,
          height: h,
        ),
        Radius.circular(barW / 2),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [pal.light, pal.primary, pal.dark],
          ).createShader(rect.outerRect),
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
      final r = maxR * (0.52 + 0.48 * phase);
      final alpha = (speaking ? 0.75 : 0.30) * (1 - phase);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4 - phase * 1.2
          ..color = pal.primary.withValues(alpha: alpha),
      );
    }
    // Orbiting diamond on the outer ring.
    final a = t * math.pi * 2;
    _gem(
      canvas,
      c + Offset(math.cos(a), math.sin(a)) * maxR * 0.86,
      maxR * 0.09,
      pal.accent,
      pal.light,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.t != t || old.style != style || old.speaking != speaking;
}

// ---------------------------------------------------------------------------
// Preview painter — luxury car / special card / unique ID shield
// ---------------------------------------------------------------------------

class _PreviewPainter extends CustomPainter {
  final StoreItem item;
  final double t;
  const _PreviewPainter({required this.item, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final motif = DecorationStyle.forItem(item).motif;
    // Cars / special / ID items carry their own jewel colours so each
    // entrance looks distinct instead of all-gold.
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
    final c = Offset(size.width / 2, size.height / 2);
    // Dark jewel backdrop disc.
    canvas.drawCircle(
      c,
      size.height * 0.46,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          colors: [pal.dark, pal.deep],
        ).createShader(Rect.fromCircle(center: c, radius: size.height * 0.46)),
    );
    _ring(canvas, c, size.height * 0.44, 2.6, pal, t, alpha: 0.9);

    switch (item.category) {
      case 'Car':
        _car(canvas, size, pal);
      case 'Unique ID':
        _shield(canvas, c, size.height * 0.30, pal);
      default:
        _relationCard(canvas, size, pal);
    }
    final tw = 0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * math.pi * 4));
    _sparkle(
      canvas,
      Offset(size.width * 0.82, size.height * 0.18),
      7,
      pal.light,
      tw,
    );
    _sparkle(
      canvas,
      Offset(size.width * 0.16, size.height * 0.26),
      5,
      pal.light,
      1 - tw * 0.6,
    );
  }

  void _car(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final groundY = h * 0.74;
    // Sleek luxury sedan silhouette.
    final body = Path()
      ..moveTo(w * 0.08, groundY - h * 0.10)
      ..quadraticBezierTo(
        w * 0.10,
        groundY - h * 0.22,
        w * 0.24,
        groundY - h * 0.26,
      )
      ..quadraticBezierTo(
        w * 0.34,
        groundY - h * 0.46,
        w * 0.50,
        groundY - h * 0.47,
      )
      ..quadraticBezierTo(
        w * 0.68,
        groundY - h * 0.47,
        w * 0.78,
        groundY - h * 0.30,
      )
      ..quadraticBezierTo(
        w * 0.92,
        groundY - h * 0.26,
        w * 0.93,
        groundY - h * 0.14,
      )
      ..lineTo(w * 0.93, groundY - h * 0.06)
      ..lineTo(w * 0.08, groundY - h * 0.06)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.secondary, pal.primary, pal.dark],
        ).createShader(body.getBounds()),
    );
    // Glass cabin.
    final glass = Path()
      ..moveTo(w * 0.32, groundY - h * 0.28)
      ..quadraticBezierTo(
        w * 0.40,
        groundY - h * 0.43,
        w * 0.50,
        groundY - h * 0.43,
      )
      ..quadraticBezierTo(
        w * 0.63,
        groundY - h * 0.43,
        w * 0.72,
        groundY - h * 0.28,
      )
      ..close();
    canvas.drawPath(glass, Paint()..color = const Color(0xFF0B1220));
    canvas.drawLine(
      Offset(w * 0.52, groundY - h * 0.43),
      Offset(w * 0.52, groundY - h * 0.28),
      Paint()
        ..strokeWidth = 2
        ..color = pal.dark,
    );
    // Gold side line + headlight.
    canvas.drawLine(
      Offset(w * 0.12, groundY - h * 0.16),
      Offset(w * 0.90, groundY - h * 0.16),
      Paint()
        ..strokeWidth = 1.8
        ..color = pal.light.withValues(alpha: 0.85),
    );
    canvas.drawCircle(
      Offset(w * 0.90, groundY - h * 0.20),
      3.2,
      Paint()..color = const Color(0xFFFFF7CC),
    );
    // Wheels with gold rims.
    for (final fx in [0.26, 0.74]) {
      final wc = Offset(w * fx, groundY - h * 0.05);
      canvas.drawCircle(
        wc,
        h * 0.105,
        Paint()..color = const Color(0xFF0B0B10),
      );
      canvas.drawCircle(
        wc,
        h * 0.062,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..color = pal.secondary,
      );
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * 2 / 5 + t * math.pi * 2;
        canvas.drawLine(
          wc,
          wc + Offset(math.cos(a), math.sin(a)) * h * 0.058,
          Paint()
            ..strokeWidth = 1.6
            ..color = pal.light,
        );
      }
    }
    // Road glow.
    canvas.drawLine(
      Offset(w * 0.06, groundY + h * 0.07),
      Offset(w * 0.94, groundY + h * 0.07),
      Paint()
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            pal.primary.withValues(alpha: 0),
            pal.secondary,
            pal.primary.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, groundY, w, 4)),
    );
  }

  void _shield(Canvas canvas, Offset c, double s, _Pal pal) {
    final p = Path()
      ..moveTo(c.dx - s * 0.72, c.dy - s * 0.85)
      ..lineTo(c.dx + s * 0.72, c.dy - s * 0.85)
      ..lineTo(c.dx + s * 0.72, c.dy + s * 0.1)
      ..quadraticBezierTo(c.dx + s * 0.72, c.dy + s * 0.72, c.dx, c.dy + s)
      ..quadraticBezierTo(
        c.dx - s * 0.72,
        c.dy + s * 0.72,
        c.dx - s * 0.72,
        c.dy + s * 0.1,
      )
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.secondary, pal.primary, pal.dark],
        ).createShader(p.getBounds()),
    );
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = pal.light.withValues(alpha: 0.8),
    );
    _gem(canvas, c, s * 0.34, pal.accent, pal.light);
    _crown(canvas, Offset(c.dx, c.dy - s * 1.08), s * 0.9, pal);
  }

  void _relationCard(Canvas canvas, Size size, _Pal pal) {
    final c = Offset(size.width / 2, size.height / 2);
    for (var i = 1; i >= 0; i--) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(i * 7.0, -i * 5.0),
          width: size.width * 0.56,
          height: size.height * 0.62,
        ),
        const Radius.circular(10),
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
          ..strokeWidth = 1.8
          ..color = pal.secondary.withValues(alpha: 0.9),
      );
    }
    _gem(canvas, c, size.height * 0.16, pal.accent, pal.light);
    _laurel(canvas, c, size.height * 0.30, 125, 195, pal, 7);
    _laurel(canvas, c, size.height * 0.30, 55, -15, pal, 7);
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.t != t || old.item != item;
}
