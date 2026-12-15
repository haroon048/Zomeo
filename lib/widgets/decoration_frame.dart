import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/economy_catalog.dart';
import '../models/store_item.dart';

/// Global switch for decoration animation (kept for existing callers).
/// Animations are ON by default: every frame, seat and mic wave has a
/// moving glow / comet even when the user is not speaking; speaking
/// only makes mic rings pulse and expand harder.
class DecorationAnimations {
  static bool enabled = true;
}

enum DecorationMotif {
  crown,
  rose,
  wings,
  star,
  moon,
  cherry,
  goldSeat,
  throne,
  ocean,
  flower,
  fire,
  rainbow,
  goldWave,
  ice,
  generic,
}

class DecorationStyle {
  final List<Color> colors;
  final DecorationMotif motif;
  const DecorationStyle(this.colors, this.motif);

  static DecorationStyle forItem(StoreItem? item) {
    if (item == null) {
      return const DecorationStyle([
        Color(0xFFF5D76E),
        Color(0xFFD9A514),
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
      _ => DecorationMotif.generic,
    };
    return DecorationStyle(item.colors, motif);
  }

  static DecorationStyle forId(String id) =>
      forItem(EconomyCatalog.storeItemById(id));
}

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
      // A flattering still frame: comet visible, shine mid-sweep.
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
// Public widgets (API unchanged)
// ---------------------------------------------------------------------------

/// Avatar frame. Painted in two layers so the ring, crest and bottom
/// ornaments sit in FRONT of the avatar edge while rays / wings /
/// wreath glow sit behind it.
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

  @override
  Widget build(BuildContext context) {
    final style = DecorationStyle.forId(frameId);
    final outer = size * 1.38;
    return SizedBox(
      width: outer,
      height: outer,
      child: _AnimatedDecoration(
        duration: const Duration(seconds: 6),
        animate: animate,
        builder: (_, t) => Stack(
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
        ),
      ),
    );
  }
}

/// Seat decoration: chair / disc / arch behind the avatar, glowing
/// ring + comet + badge in front of the avatar edge.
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
      width: 56,
      height: 52,
      child: _AnimatedDecoration(
        duration: const Duration(milliseconds: 4500),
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
            Padding(padding: const EdgeInsets.only(bottom: 5), child: child),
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
        duration: const Duration(milliseconds: 1200),
        animate: animate,
        builder: (_, t) => CustomPaint(
          painter: _MicWavePainter(style: style, t: t, speaking: speaking),
        ),
      ),
    );
  }
}

/// Expanding glow rings around the seat. Always animated; while
/// [speaking] the rings pulse, expand outward and fade in waves.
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
      duration: const Duration(milliseconds: 1600),
      animate: animate,
      builder: (_, t) => CustomPaint(
        painter: _RingPainter(style: style, t: t, speaking: speaking),
      ),
    );
  }
}

/// Store / dress preview for every category, all fully drawn.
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
          size: 54,
          animate: animate,
          child: sampleAvatar,
        );
      case 'Seat Frame':
        return Transform.scale(
          scale: 1.32,
          child: SeatDecoration(
            seatFrameId: item.id,
            speaking: true,
            animate: animate,
            child: sampleAvatar,
          ),
        );
      case 'Mic Wave':
        return SizedBox(
          width: 88,
          height: 82,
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
                    width: 66,
                    height: 18,
                  ),
                ],
              ),
            ],
          ),
        );
      case 'Car':
      case 'Special':
      case 'Unique ID':
        return SizedBox(
          width: 96,
          height: 84,
          child: _AnimatedDecoration(
            duration: const Duration(seconds: 5),
            animate: animate,
            builder: (_, t) => CustomPaint(
              painter: _PreviewPainter(item: item, t: t),
            ),
          ),
        );
      default:
        return SizedBox(
          width: 84,
          height: 84,
          child: _AnimatedDecoration(
            duration: const Duration(seconds: 5),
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
// Palettes — one rich identity per motif (original, drawn in code)
// ---------------------------------------------------------------------------

class _Pal {
  final Color deep; // darkest velvet / enamel
  final Color dark; // shaded metal edge
  final Color primary; // main metal / neon
  final Color secondary; // second metal / neon
  final Color light; // highlight
  final Color accent; // gem / contrast
  final Color glow;
  const _Pal(
    this.deep,
    this.dark,
    this.primary,
    this.secondary,
    this.light,
    this.accent,
    this.glow,
  );
}

_Pal _palFor(DecorationStyle style) {
  switch (style.motif) {
    case DecorationMotif.crown: // sunshine gold
    case DecorationMotif.goldSeat:
    case DecorationMotif.goldWave:
      return const _Pal(
        Color(0xFF2E1C02),
        Color(0xFF8A5A00),
        Color(0xFFF5C542),
        Color(0xFFD9A514),
        Color(0xFFFFF3B0),
        Color(0xFFE63946),
        Color(0xFFFFC93C),
      );
    case DecorationMotif.rose:
      return const _Pal(
        Color(0xFF42081F),
        Color(0xFF9D1B4E),
        Color(0xFFFF5D8F),
        Color(0xFFE84393),
        Color(0xFFFFD6E8),
        Color(0xFF2FA36B),
        Color(0xFFFF7AA8),
      );
    case DecorationMotif.wings: // royal: gold wings, amethyst gem
      return const _Pal(
        Color(0xFF1E0A3C),
        Color(0xFF8A5A00),
        Color(0xFFF5C542),
        Color(0xFFB8860B),
        Color(0xFFFFF3B0),
        Color(0xFF9B5CFF),
        Color(0xFFB388FF),
      );
    case DecorationMotif.star: // neon aperture + sunshine ticks
      return const _Pal(
        Color(0xFF04222E),
        Color(0xFF0E7490),
        Color(0xFF22D3EE),
        Color(0xFF818CF8),
        Color(0xFFE0FBFF),
        Color(0xFFFDE047),
        Color(0xFF22D3EE),
      );
    case DecorationMotif.moon: // midnight turban / swan
      return const _Pal(
        Color(0xFF0B1026),
        Color(0xFF2E3A66),
        Color(0xFF7B5CFF),
        Color(0xFF38BDF8),
        Color(0xFFE8E6FF),
        Color(0xFFF5D76E),
        Color(0xFF7B5CFF),
      );
    case DecorationMotif.cherry:
      return const _Pal(
        Color(0xFF42060F),
        Color(0xFF9F1239),
        Color(0xFFFF4D6D),
        Color(0xFFD42B2B),
        Color(0xFFFFE0E6),
        Color(0xFF16A34A),
        Color(0xFFFF6A88),
      );
    case DecorationMotif.throne: // ruby chair, gold ring
      return const _Pal(
        Color(0xFF33040B),
        Color(0xFF8A5A00),
        Color(0xFFF5C542),
        Color(0xFFD9A514),
        Color(0xFFFFE8A3),
        Color(0xFFD42B2B),
        Color(0xFFE63946),
      );
    case DecorationMotif.ocean:
      return const _Pal(
        Color(0xFF03263B),
        Color(0xFF0369A1),
        Color(0xFF22D3EE),
        Color(0xFF2DD4BF),
        Color(0xFFE0FBFF),
        Color(0xFF38BDF8),
        Color(0xFF22D3EE),
      );
    case DecorationMotif.flower: // lavender
      return const _Pal(
        Color(0xFF2E1065),
        Color(0xFF7C3AED),
        Color(0xFFA78BFA),
        Color(0xFFC4B5FD),
        Color(0xFFF3E8FF),
        Color(0xFFFF9A8B),
        Color(0xFFB388FF),
      );
    case DecorationMotif.fire:
      return const _Pal(
        Color(0xFF330A00),
        Color(0xFF991B1B),
        Color(0xFFFF8A3D),
        Color(0xFFD42B2B),
        Color(0xFFFFE29A),
        Color(0xFFFFD54F),
        Color(0xFFFF8A3D),
      );
    case DecorationMotif.rainbow: // purple orbit
      return const _Pal(
        Color(0xFF24084A),
        Color(0xFF6D28D9),
        Color(0xFF9B5CFF),
        Color(0xFFE84393),
        Color(0xFFF5D0FE),
        Color(0xFF38BDF8),
        Color(0xFFB388FF),
      );
    case DecorationMotif.ice: // soft halo
      return const _Pal(
        Color(0xFF0C2D48),
        Color(0xFF0284C7),
        Color(0xFF7ED6F2),
        Color(0xFF4A90E2),
        Color(0xFFFFFFFF),
        Color(0xFFA5F3FC),
        Color(0xFF7ED6F2),
      );
    case DecorationMotif.generic:
      final a = style.colors.isNotEmpty
          ? style.colors.first
          : const Color(0xFFF5D76E);
      final b = style.colors.length > 1 ? style.colors.last : a;
      return _Pal(
        Color.lerp(a, Colors.black, 0.72)!,
        Color.lerp(a, Colors.black, 0.35)!,
        a,
        b,
        Color.lerp(a, Colors.white, 0.75)!,
        b,
        a,
      );
  }
}

// ---------------------------------------------------------------------------
// Shared drawing primitives
// ---------------------------------------------------------------------------

double _pulse(double t, [double speed = 1]) =>
    0.5 + 0.5 * math.sin(t * math.pi * 2 * speed);

Paint _metal(Rect rect, _Pal pal, {bool vertical = false}) =>
    Paint()
      ..shader = LinearGradient(
        begin: vertical ? Alignment.topCenter : Alignment.topLeft,
        end: vertical ? Alignment.bottomCenter : Alignment.bottomRight,
        colors: [pal.dark, pal.primary, pal.light, pal.secondary, pal.dark],
        stops: const [0, 0.32, 0.5, 0.72, 1],
      ).createShader(rect);

Paint _velvet(Rect rect, _Pal pal) => Paint()
  ..shader = RadialGradient(
    center: const Alignment(-0.35, -0.45),
    radius: 1.15,
    colors: [
      Color.lerp(pal.deep, pal.primary, 0.38)!,
      pal.deep,
      Color.lerp(pal.deep, Colors.black, 0.55)!,
    ],
    stops: const [0, 0.55, 1],
  ).createShader(rect);

/// Moving comet: bright head + fading trail travelling the ring.
void _comet(
  Canvas canvas,
  Offset center,
  double radius,
  double t,
  Color color, {
  double width = 3.4,
  double phase = 0,
  double speed = 1,
}) {
  final head = phase + t * math.pi * 2 * speed;
  final rect = Rect.fromCircle(center: center, radius: radius);
  for (var i = 5; i >= 0; i--) {
    canvas.drawArc(
      rect,
      head - 0.16 * (i + 1),
      0.17,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width * (1 - i * 0.13)
        ..color = (i == 0 ? Colors.white : color).withValues(
          alpha: 0.95 - i * 0.15,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
  }
  final hp = center + Offset(math.cos(head), math.sin(head)) * radius;
  canvas.drawCircle(
    hp,
    width * 1.15,
    Paint()
      ..color = Colors.white.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  _sparkle(canvas, hp, width * 2.1, Colors.white);
}

/// The premium ring: blurred glow, dark backing, rotating metallic
/// sweep, hairlines, shine arc, travelling comet, faceted gems.
void _ring(
  Canvas canvas,
  Offset center,
  double radius,
  double width,
  _Pal pal,
  double t, {
  int gems = 0,
  Color? gemColor,
  double cometSpeed = 1,
  double glowAlpha = 0.42,
}) {
  final rect = Rect.fromCircle(center: center, radius: radius);
  final breathe = 0.85 + 0.3 * _pulse(t);
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 2.6 * breathe
      ..color = pal.glow.withValues(alpha: glowAlpha * breathe)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.5),
  );
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width + 2.6
      ..color = pal.deep.withValues(alpha: 0.92),
  );
  canvas.drawCircle(
    center,
    radius,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = SweepGradient(
        colors: [
          pal.dark,
          pal.primary,
          pal.light,
          pal.secondary,
          pal.primary,
          pal.dark,
        ],
        stops: const [0, 0.24, 0.42, 0.62, 0.84, 1],
        transform: GradientRotation(t * math.pi * 2),
      ).createShader(rect),
  );
  for (final side in [-1.0, 1.0]) {
    canvas.drawCircle(
      center,
      radius + side * (width / 2 + 0.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = pal.light.withValues(alpha: 0.85),
    );
  }
  // Shine sweep: a soft white arc gliding over the metal.
  canvas.drawArc(
    rect,
    -t * math.pi * 2 + 0.6,
    0.85,
    false,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width * 0.62
      ..color = Colors.white.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );
  if (gems > 0) {
    for (var i = 0; i < gems; i++) {
      final a = i * math.pi * 2 / gems + math.pi / gems;
      final p = center + Offset(math.cos(a), math.sin(a)) * radius;
      _gem(canvas, p, width * 0.52, gemColor ?? pal.accent, a + math.pi / 2);
    }
  }
  _comet(
    canvas,
    center,
    radius,
    t,
    pal.glow,
    width: width * 0.72,
    speed: cometSpeed,
  );
}

/// Four-point sparkle with a glowing core.
void _sparkle(Canvas canvas, Offset pos, double r, Color color) {
  if (r <= 0.4) return;
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final a = i * math.pi / 4 - math.pi / 2;
    final rr = i.isEven ? r : r * 0.26;
    final p = pos + Offset(math.cos(a), math.sin(a)) * rr;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  path.close();
  canvas.drawPath(
    path,
    Paint()
      ..color = color.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
  );
  canvas.drawPath(path, Paint()..color = color);
  canvas.drawCircle(pos, r * 0.16, Paint()..color = Colors.white);
}

void _orbitSparkles(
  Canvas canvas,
  Offset center,
  double radius,
  double t,
  _Pal pal, {
  int count = 8,
  double speed = 1,
  double size = 3.4,
}) {
  for (var i = 0; i < count; i++) {
    final a = t * math.pi * 2 * speed + i * math.pi * 2 / count;
    final rr = radius + math.sin(t * math.pi * 4 + i * 1.7) * 2.2;
    final tw = _pulse(t, 3) * 0.5 + 0.5 * math.sin(i * 2.3 + t * 9);
    _sparkle(
      canvas,
      center + Offset(math.cos(a), math.sin(a)) * rr,
      size * (0.55 + 0.65 * tw.clamp(0, 1)),
      (i.isEven ? Colors.white : pal.light).withValues(
        alpha: 0.45 + 0.55 * tw.clamp(0, 1),
      ),
    );
  }
}

/// Faceted gem: pointed oval, inner facet lines, hot highlight.
void _gem(Canvas canvas, Offset pos, double r, Color color, double rot) {
  if (r <= 0.6) return;
  canvas.save();
  canvas.translate(pos.dx, pos.dy);
  canvas.rotate(rot);
  final path = Path()
    ..moveTo(0, -r * 1.25)
    ..lineTo(r * 0.82, -r * 0.25)
    ..lineTo(r * 0.5, r * 1.05)
    ..lineTo(-r * 0.5, r * 1.05)
    ..lineTo(-r * 0.82, -r * 0.25)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..color = color.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
  );
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, 0.65)!,
          color,
          Color.lerp(color, Colors.black, 0.45)!,
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 1.3)),
  );
  final facet = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(0.5, r * 0.12)
    ..color = Colors.white.withValues(alpha: 0.75);
  canvas.drawLine(
    Offset(-r * 0.82, -r * 0.25),
    Offset(r * 0.82, -r * 0.25),
    facet,
  );
  canvas.drawLine(Offset(0, -r * 1.25), Offset(0, r * 1.05), facet);
  canvas.drawLine(Offset(-r * 0.82, -r * 0.25), Offset(0, r * 1.05), facet);
  canvas.drawLine(Offset(r * 0.82, -r * 0.25), Offset(0, r * 1.05), facet);
  canvas.drawCircle(
    Offset(-r * 0.3, -r * 0.62),
    r * 0.17,
    Paint()..color = Colors.white.withValues(alpha: 0.95),
  );
  canvas.restore();
}

/// Pointed leaf / petal with gradient + centre vein.
void _leaf(
  Canvas canvas,
  Offset pos,
  double len,
  double angle,
  Color a,
  Color b, {
  double widthFactor = 0.42,
}) {
  canvas.save();
  canvas.translate(pos.dx, pos.dy);
  canvas.rotate(angle);
  final w = len * widthFactor;
  final path = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(w, -len * 0.38, 0, -len)
    ..quadraticBezierTo(-w, -len * 0.38, 0, 0)
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [b, a, Color.lerp(a, Colors.white, 0.45)!],
      ).createShader(Rect.fromLTWH(-w, -len, w * 2, len)),
  );
  canvas.drawLine(
    const Offset(0, -1),
    Offset(0, -len * 0.88),
    Paint()
      ..strokeWidth = math.max(0.6, len * 0.05)
      ..color = Colors.white.withValues(alpha: 0.55),
  );
  canvas.restore();
}

/// Layered flower: outer petals, inner petals, dotted stamen heart.
void _flower(
  Canvas canvas,
  Offset pos,
  double r,
  _Pal pal,
  double rot, {
  int petals = 6,
  Color? petalA,
  Color? petalB,
}) {
  final a = petalA ?? pal.primary;
  final b = petalB ?? pal.dark;
  canvas.drawCircle(
    pos,
    r * 1.05,
    Paint()
      ..color = pal.glow.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  for (var layer = 0; layer < 2; layer++) {
    final n = petals;
    final len = r * (layer == 0 ? 1.15 : 0.78);
    for (var i = 0; i < n; i++) {
      final ang = rot + layer * math.pi / n + i * math.pi * 2 / n;
      _leaf(
        canvas,
        pos,
        len,
        ang + math.pi / 2,
        layer == 0 ? a : Color.lerp(a, Colors.white, 0.4)!,
        b,
        widthFactor: 0.52,
      );
    }
  }
  canvas.drawCircle(
    pos,
    r * 0.34,
    Paint()
      ..shader = RadialGradient(
        colors: [const Color(0xFFFFF3B0), const Color(0xFFFFB300)],
      ).createShader(Rect.fromCircle(center: pos, radius: r * 0.34)),
  );
  for (var i = 0; i < 6; i++) {
    final ang = i * math.pi / 3 + rot;
    canvas.drawCircle(
      pos + Offset(math.cos(ang), math.sin(ang)) * r * 0.2,
      r * 0.055,
      Paint()..color = const Color(0xFF8A5A00),
    );
  }
}

/// Rose head: scalloped outer petals + spiral heart.
void _rose(Canvas canvas, Offset pos, double r, _Pal pal, double rot) {
  canvas.drawCircle(
    pos,
    r * 1.1,
    Paint()
      ..color = pal.glow.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
  );
  for (var i = 0; i < 7; i++) {
    final ang = rot + i * math.pi * 2 / 7;
    _leaf(
      canvas,
      pos + Offset(math.cos(ang), math.sin(ang)) * r * 0.32,
      r * 0.95,
      ang + math.pi / 2,
      pal.primary,
      pal.dark,
      widthFactor: 0.62,
    );
  }
  for (var ring = 3; ring >= 1; ring--) {
    final rr = r * 0.24 * ring;
    canvas.drawArc(
      Rect.fromCircle(center: pos, radius: rr),
      rot + ring * 1.15,
      math.pi * 1.55,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = r * 0.17
        ..color = Color.lerp(pal.primary, Colors.white, 0.16 * (4 - ring))!,
    );
  }
  canvas.drawCircle(
    pos + Offset(-r * 0.3, -r * 0.34),
    r * 0.14,
    Paint()..color = Colors.white.withValues(alpha: 0.8),
  );
}

Path _heartPath(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy + r * 0.95)
  ..cubicTo(
    c.dx - r * 1.75,
    c.dy - r * 0.1,
    c.dx - r * 0.88,
    c.dy - r * 1.4,
    c.dx,
    c.dy - r * 0.42,
  )
  ..cubicTo(
    c.dx + r * 0.88,
    c.dy - r * 1.4,
    c.dx + r * 1.75,
    c.dy - r * 0.1,
    c.dx,
    c.dy + r * 0.95,
  )
  ..close();

void _heart(
  Canvas canvas,
  Offset c,
  double r,
  _Pal pal, {
  Color? color,
  bool outline = false,
}) {
  final col = color ?? pal.primary;
  final path = _heartPath(c, r);
  canvas.drawPath(
    path,
    Paint()
      ..color = col.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  canvas.drawPath(
    path,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(col, Colors.white, 0.55)!,
          col,
          Color.lerp(col, Colors.black, 0.4)!,
        ],
      ).createShader(Rect.fromCircle(center: c, radius: r * 1.5)),
  );
  if (outline) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.14)
        ..color = pal.light.withValues(alpha: 0.9),
    );
  }
  canvas.drawOval(
    Rect.fromCenter(
      center: c + Offset(-r * 0.44, -r * 0.5),
      width: r * 0.42,
      height: r * 0.24,
    ),
    Paint()..color = Colors.white.withValues(alpha: 0.85),
  );
}

/// Rotating sunshine rays (golden frame + star ticks + badges).
void _rays(
  Canvas canvas,
  Offset center,
  double rInner,
  double rOuter,
  double t,
  _Pal pal, {
  int count = 16,
  double alpha = 0.5,
  double speed = 0.5,
}) {
  for (var i = 0; i < count; i++) {
    final long = i.isEven;
    final a = t * math.pi * 2 * speed + i * math.pi * 2 / count;
    final len =
        (rOuter - rInner) *
        (long ? 1 : 0.58) *
        (0.9 + 0.18 * math.sin(t * math.pi * 4 + i * 1.3));
    final half = math.pi / count * 0.42;
    final p1 = center + Offset(math.cos(a - half), math.sin(a - half)) * rInner;
    final p2 = center + Offset(math.cos(a), math.sin(a)) * (rInner + len);
    final p3 = center + Offset(math.cos(a + half), math.sin(a + half)) * rInner;
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [
            pal.primary.withValues(alpha: alpha),
            pal.glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: rOuter)),
    );
  }
}

/// Ornate crown with velvet inset, orb finials and gem band.
void _crown(Canvas canvas, Offset base, double width, _Pal pal, double t) {
  final h = width * 0.66;
  final rect = Rect.fromCenter(
    center: Offset(base.dx, base.dy - h / 2),
    width: width,
    height: h,
  );
  canvas.drawOval(
    Rect.fromCenter(
      center: base + Offset(0, -h * 0.4),
      width: width * 1.15,
      height: h * 1.05,
    ),
    Paint()
      ..color = pal.glow.withValues(alpha: 0.4 + 0.25 * _pulse(t))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
  );
  // Velvet cap behind the points.
  final cap = Path()
    ..moveTo(base.dx - width * 0.42, base.dy - h * 0.18)
    ..quadraticBezierTo(
      base.dx,
      base.dy - h * 1.18,
      base.dx + width * 0.42,
      base.dy - h * 0.18,
    )
    ..close();
  canvas.drawPath(cap, _velvet(rect, pal));
  final body = Path()
    ..moveTo(base.dx - width / 2, base.dy)
    ..lineTo(base.dx - width / 2, base.dy - h * 0.78)
    ..lineTo(base.dx - width * 0.24, base.dy - h * 0.36)
    ..lineTo(base.dx, base.dy - h)
    ..lineTo(base.dx + width * 0.24, base.dy - h * 0.36)
    ..lineTo(base.dx + width / 2, base.dy - h * 0.78)
    ..lineTo(base.dx + width / 2, base.dy)
    ..close();
  canvas.drawPath(body, _metal(rect, pal, vertical: true));
  canvas.drawPath(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, width * 0.028)
      ..color = pal.dark.withValues(alpha: 0.8),
  );
  // Orb finials on the three points.
  for (final fx in [-0.5, 0.0, 0.5]) {
    final fy = fx == 0 ? -h : -h * 0.78;
    final p = base + Offset(width * fx, fy - width * 0.045);
    canvas.drawCircle(
      p,
      width * 0.075,
      _metal(Rect.fromCircle(center: p, radius: width * 0.08), pal),
    );
    canvas.drawCircle(
      p + Offset(-width * 0.025, -width * 0.025),
      width * 0.022,
      Paint()..color = Colors.white,
    );
  }
  // Gem band.
  const gemCols = [Color(0xFFE63946), Color(0xFF2FA36B), Color(0xFF3B82F6)];
  for (var i = 0; i < 5; i++) {
    final x = base.dx + (i - 2) * width * 0.19;
    _gem(
      canvas,
      Offset(x, base.dy - h * 0.17),
      width * (i == 2 ? 0.085 : 0.062),
      gemCols[i % 3],
      0,
    );
  }
  canvas.drawLine(
    Offset(base.dx - width / 2, base.dy - h * 0.32),
    Offset(base.dx + width / 2, base.dy - h * 0.32),
    Paint()
      ..strokeWidth = math.max(0.8, width * 0.03)
      ..color = pal.light.withValues(alpha: 0.9),
  );
  _shineSweep(canvas, body, rect, t);
}

/// Feathered wing: three rows of shaded feathers, gentle flap.
void _wing(
  Canvas canvas,
  Offset center,
  double radius,
  double side,
  _Pal pal,
  double t,
) {
  final flap = math.sin(t * math.pi * 2) * radius * 0.05;
  for (var row = 0; row < 3; row++) {
    final feathers = 5 - row;
    for (var i = 0; i < feathers; i++) {
      final f = i / (feathers - 1);
      final base = Offset(
        center.dx + side * radius * (0.72 + row * 0.05),
        center.dy -
            radius * (0.52 - row * 0.3) +
            f * radius * 0.34 +
            flap * (1 - row * 0.3),
      );
      final len = radius * (0.62 - row * 0.13) * (1 - f * 0.34);
      final ang = side * (1.25 - f * 0.75 - row * 0.16);
      _leaf(
        canvas,
        base,
        len,
        ang,
        row == 0 ? pal.primary : Color.lerp(pal.primary, pal.light, row * 0.3)!,
        pal.dark,
        widthFactor: 0.3,
      );
    }
  }
}

/// Laurel branches sweeping up both lower sides of the ring.
void _laurel(Canvas canvas, Offset center, double radius, _Pal pal, double t) {
  for (final side in [-1.0, 1.0]) {
    for (var i = 0; i < 7; i++) {
      final f = i / 6;
      final a = math.pi / 2 + side * (0.18 + f * 1.05);
      final pos = center + Offset(math.cos(a), math.sin(a)) * (radius * 1.02);
      final sway = math.sin(t * math.pi * 2 + i * 0.8) * 0.05;
      _leaf(
        canvas,
        pos,
        radius * (0.34 - f * 0.1),
        a + side * (0.85) + sway,
        i.isEven ? pal.primary : Color.lerp(pal.primary, pal.accent, 0.25)!,
        pal.dark,
        widthFactor: 0.36,
      );
      if (i % 2 == 0) {
        _gem(
          canvas,
          center + Offset(math.cos(a), math.sin(a)) * radius * 0.99,
          radius * 0.045,
          pal.accent,
          a,
        );
      }
    }
  }
  // Ribbon knot where the branches meet.
  final knot = Offset(center.dx, center.dy + radius * 1.04);
  for (final side in [-1.0, 1.0]) {
    final tail = Path()
      ..moveTo(knot.dx, knot.dy)
      ..quadraticBezierTo(
        knot.dx + side * radius * 0.3,
        knot.dy + radius * 0.1,
        knot.dx + side * radius * 0.34,
        knot.dy + radius * 0.34,
      )
      ..lineTo(knot.dx + side * radius * 0.16, knot.dy + radius * 0.3)
      ..quadraticBezierTo(
        knot.dx + side * radius * 0.08,
        knot.dy + radius * 0.14,
        knot.dx,
        knot.dy + radius * 0.1,
      )
      ..close();
    canvas.drawPath(
      tail,
      _metal(Rect.fromCircle(center: knot, radius: radius * 0.4), pal),
    );
  }
  _gem(canvas, knot, radius * 0.085, pal.accent, 0);
}

/// Layered flickering flame. [base] is the bottom centre.
void _flame(
  Canvas canvas,
  Offset base,
  double w,
  double h,
  double t,
  double phase,
) {
  final sway = math.sin(t * math.pi * 6 + phase * 7) * w * 0.16;
  final layers = <(double, Color)>[
    (1, const Color(0xFFD42B2B)),
    (0.72, const Color(0xFFFF8A3D)),
    (0.46, const Color(0xFFFFD54F)),
    (0.24, const Color(0xFFFFF6D8)),
  ];
  canvas.drawCircle(
    base + Offset(0, -h * 0.4),
    w * 0.9,
    Paint()
      ..color = const Color(0xFFFF8A3D).withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  for (final (scale, color) in layers) {
    final ww = w * scale;
    final hh =
        h *
        scale *
        (0.92 + 0.14 * math.sin(t * math.pi * 8 + phase * 5 + scale * 4));
    final path = Path()
      ..moveTo(base.dx + sway * scale, base.dy - hh)
      ..quadraticBezierTo(
        base.dx + ww,
        base.dy - hh * 0.42,
        base.dx + ww * 0.62,
        base.dy,
      )
      ..quadraticBezierTo(
        base.dx,
        base.dy + hh * 0.1,
        base.dx - ww * 0.62,
        base.dy,
      )
      ..quadraticBezierTo(
        base.dx - ww,
        base.dy - hh * 0.42,
        base.dx + sway * scale,
        base.dy - hh,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.95));
  }
}

void _butterfly(
  Canvas canvas,
  Offset center,
  double size,
  _Pal pal,
  double t,
  double phase,
  double heading,
) {
  final flap = 0.3 + 0.7 * math.sin((t * 3 + phase) * math.pi * 2).abs();
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(heading);
  canvas.drawCircle(
    Offset.zero,
    size * 0.8,
    Paint()
      ..color = pal.glow.withValues(alpha: 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  for (final side in [-1.0, 1.0]) {
    canvas.save();
    canvas.scale(side * flap, 1);
    final upper = Path()
      ..moveTo(0, -size * 0.06)
      ..quadraticBezierTo(size * 1.0, -size * 1.0, size * 1.08, -size * 0.16)
      ..quadraticBezierTo(size * 0.62, size * 0.24, 0, size * 0.12)
      ..close();
    canvas.drawPath(
      upper,
      Paint()
        ..shader = LinearGradient(
          colors: [pal.light, pal.primary, pal.secondary],
        ).createShader(Rect.fromLTWH(0, -size, size * 1.1, size * 1.25)),
    );
    final lower = Path()
      ..moveTo(0, size * 0.1)
      ..quadraticBezierTo(size * 0.8, size * 0.16, size * 0.72, size * 0.8)
      ..quadraticBezierTo(size * 0.28, size * 0.94, 0, size * 0.4)
      ..close();
    canvas.drawPath(
      lower,
      Paint()..color = pal.secondary.withValues(alpha: 0.92),
    );
    canvas.drawCircle(
      Offset(size * 0.6, -size * 0.4),
      size * 0.13,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      Offset(size * 0.42, size * 0.44),
      size * 0.09,
      Paint()..color = pal.accent.withValues(alpha: 0.9),
    );
    canvas.restore();
  }
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset.zero,
      width: size * 0.22,
      height: size * 0.95,
    ),
    Paint()..color = pal.deep,
  );
  final antenna = Paint()
    ..color = pal.deep
    ..strokeWidth = math.max(0.8, size * 0.07)
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(
    Offset(0, -size * 0.42),
    Offset(-size * 0.34, -size * 0.78),
    antenna,
  );
  canvas.drawLine(
    Offset(0, -size * 0.42),
    Offset(size * 0.34, -size * 0.78),
    antenna,
  );
  canvas.restore();
}

void _fallingPetals(Canvas canvas, Rect bounds, double t, _Pal pal) {
  for (var i = 0; i < 9; i++) {
    final phase = (t * 0.5 + i / 9) % 1;
    final x =
        bounds.left +
        bounds.width * (0.1 + (i * 0.37) % 0.8) +
        math.sin((t * 2 + i) * math.pi * 2) * 4;
    final y = bounds.top + bounds.height * phase;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(t * math.pi * 2 + i * 1.3);
    final r = 3.0 + (i % 3);
    final petal = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(r * 0.8, 0, 0, r)
      ..quadraticBezierTo(-r * 0.8, 0, 0, -r)
      ..close();
    canvas.drawPath(
      petal,
      Paint()
        ..color = (i.isEven ? pal.primary : pal.light).withValues(
          alpha: 0.3 + 0.5 * math.sin(phase * math.pi),
        ),
    );
    canvas.restore();
  }
}

/// Diagonal shine band gliding across a clipped shape.
void _shineSweep(Canvas canvas, Path clip, Rect rect, double t) {
  canvas.save();
  canvas.clipPath(clip);
  final travel = (t * 1.35) % 1.35 - 0.18;
  final x = rect.left + rect.width * travel;
  canvas.translate(x, rect.center.dy);
  canvas.rotate(0.5);
  final band = Rect.fromCenter(
    center: Offset.zero,
    width: rect.width * 0.34,
    height: rect.height * 2.4,
  );
  canvas.drawRect(
    band,
    Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.42),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(band),
  );
  canvas.restore();
}

void _text(
  Canvas canvas,
  String text,
  Offset center,
  double size,
  Color color, {
  FontWeight weight = FontWeight.w800,
  double spacing = 0,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: spacing,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
}

// ---------------------------------------------------------------------------
// Frames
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
    final pal = _palFor(style);
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.368;
    if (front) {
      _front(canvas, size, center, radius, pal);
    } else {
      _back(canvas, size, center, radius, pal);
    }
  }

  // ---- behind the avatar -------------------------------------------------
  void _back(Canvas canvas, Size size, Offset c, double r, _Pal pal) {
    // Soft halo disc so the frame lifts off any room background.
    canvas.drawCircle(
      c,
      r * 1.22,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pal.glow.withValues(alpha: 0.34 + 0.14 * _pulse(t)),
            pal.glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.22)),
    );
    switch (style.motif) {
      case DecorationMotif.crown:
        // Sunshine: rotating golden rays + breathing glow.
        _rays(
          canvas,
          c,
          r * 0.98,
          r * 1.34,
          t,
          pal,
          count: 18,
          alpha: 0.55,
          speed: 0.22,
        );
        _rays(
          canvas,
          c,
          r * 1.0,
          r * 1.2,
          t,
          pal,
          count: 18,
          alpha: 0.35,
          speed: -0.13,
        );
        break;
      case DecorationMotif.wings:
        _wing(canvas, c, r, -1, pal, t);
        _wing(canvas, c, r, 1, pal, t);
        break;
      case DecorationMotif.star:
        // Neon sunshine ticks counter-rotating behind the aperture.
        _rays(
          canvas,
          c,
          r * 1.02,
          r * 1.3,
          t,
          pal,
          count: 24,
          alpha: 0.42,
          speed: -0.3,
        );
        break;
      case DecorationMotif.rose:
        _wreath(canvas, c, r, pal, back: true);
        _fallingPetals(canvas, Offset.zero & size, t, pal);
        break;
      case DecorationMotif.cherry:
        _fallingPetals(canvas, Offset.zero & size, t, pal);
        _flame(
          canvas,
          Offset(c.dx - r * 1.08, c.dy + r * 0.72),
          r * 0.3,
          r * 0.62,
          t,
          0.2,
        );
        _flame(
          canvas,
          Offset(c.dx + r * 1.08, c.dy + r * 0.72),
          r * 0.3,
          r * 0.62,
          t,
          0.65,
        );
        break;
      case DecorationMotif.moon:
        // Starfield + crescent.
        for (var i = 0; i < 14; i++) {
          final a = i * 2.39996; // golden-angle scatter
          final rr = r * (1.04 + (i % 4) * 0.075);
          final tw = _pulse(t, 2 + (i % 3));
          _sparkle(
            canvas,
            c + Offset(math.cos(a), math.sin(a)) * rr,
            1.8 + tw * 2.4,
            Colors.white.withValues(alpha: 0.35 + tw * 0.6),
          );
        }
        break;
      default:
        _orbitSparkles(canvas, c, r * 1.14, t, pal, count: 10);
    }
  }

  // ---- in front of the avatar edge ---------------------------------------
  void _front(Canvas canvas, Size size, Offset c, double r, _Pal pal) {
    final w = math.max(3.2, r * 0.14);
    switch (style.motif) {
      case DecorationMotif.crown:
        _ring(canvas, c, r, w, pal, t, gems: 8);
        _laurel(canvas, c, r, pal, t);
        _crown(canvas, Offset(c.dx, c.dy - r * 0.88), r * 0.74, pal, t);
        _orbitSparkles(canvas, c, r * 1.16, t, pal, count: 8, size: 3.2);
        break;
      case DecorationMotif.rose:
        _ring(
          canvas,
          c,
          r,
          w * 0.72,
          pal,
          t,
          gems: 0,
          gemColor: pal.accent,
          glowAlpha: 0.36,
        );
        _wreath(canvas, c, r, pal, back: false);
        _heart(
          canvas,
          Offset(c.dx, c.dy + r * 1.06),
          r * 0.17,
          pal,
          outline: true,
        );
        break;
      case DecorationMotif.wings:
        _ring(canvas, c, r, w, pal, t, gems: 6, gemColor: pal.accent);
        _filigree(canvas, c, r, pal);
        _gemCrest(canvas, Offset(c.dx, c.dy - r * 0.99), r * 0.27, pal, t);
        _orbitSparkles(canvas, c, r * 1.18, t, pal, count: 8, size: 3.2);
        break;
      case DecorationMotif.star:
        _aperture(canvas, c, r, pal);
        _ring(
          canvas,
          c,
          r * 1.04,
          w * 0.55,
          pal,
          t,
          gems: 0,
          cometSpeed: 1.6,
          glowAlpha: 0.5,
        );
        // Sunshine star crest.
        final crest = Offset(c.dx, c.dy - r * 1.03);
        _rays(
          canvas,
          crest,
          r * 0.1,
          r * 0.3,
          t,
          pal,
          count: 12,
          alpha: 0.75,
          speed: 0.8,
        );
        _sparkle(canvas, crest, r * 0.3, pal.accent);
        _gem(canvas, crest, r * 0.11, pal.primary, 0);
        _orbitSparkles(canvas, c, r * 1.2, t, pal, count: 10, speed: -1.2);
        break;
      case DecorationMotif.moon:
        _ring(canvas, c, r, w * 0.85, pal, t, gems: 8, gemColor: pal.accent);
        _turban(canvas, Offset(c.dx, c.dy - r * 0.86), r * 0.82, pal, t);
        _swanPair(canvas, c, r, pal);
        break;
      case DecorationMotif.cherry:
        _ring(canvas, c, r, w * 0.85, pal, t, gems: 6);
        // Blossom clusters on the ring.
        for (var i = 0; i < 6; i++) {
          final a =
              i * math.pi / 3 + 0.5 + math.sin(t * math.pi * 2 + i) * 0.04;
          _flower(
            canvas,
            c + Offset(math.cos(a), math.sin(a)) * r * 1.03,
            r * (i.isEven ? 0.2 : 0.15),
            pal,
            t * math.pi * 0.5 + i,
            petals: 5,
          );
        }
        _cherries(canvas, Offset(c.dx + r * 0.82, c.dy - r * 0.72), r * 0.24);
        _heart(
          canvas,
          Offset(c.dx, c.dy - r * 1.08),
          r * 0.24,
          pal,
          outline: true,
        );
        _nationalRosette(canvas, Offset(c.dx, c.dy + r * 1.05), r * 0.3, pal);
        final phase = t % 1;
        final ba = phase * math.pi * 2;
        _butterfly(
          canvas,
          c + Offset(math.cos(ba) * r * 1.16, math.sin(ba) * r * 1.08),
          r * 0.3,
          pal,
          t,
          0.1,
          ba + math.pi / 2,
        );
        break;
      default:
        _ring(canvas, c, r, w, pal, t, gems: 8);
        _orbitSparkles(canvas, c, r * 1.16, t, pal, count: 8);
    }
  }

  /// Rose wreath: roses, blossoms, buds and leaves all the way round.
  void _wreath(
    Canvas canvas,
    Offset c,
    double r,
    _Pal pal, {
    required bool back,
  }) {
    const leafGreen = Color(0xFF2FA36B);
    const leafDark = Color(0xFF14532D);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + 0.26;
      final isRose = i % 3 == 0;
      if (back == isRose) continue; // roses front, leaves/blossom behind
      final sway = math.sin(t * math.pi * 2 + i * 1.1) * 0.045;
      final pos = c + Offset(math.cos(a + sway), math.sin(a + sway)) * r * 1.04;
      if (isRose) {
        _rose(canvas, pos, r * 0.3, pal, t * math.pi * 0.4 + i);
      } else if (i.isEven) {
        _flower(canvas, pos, r * 0.2, pal, -t * math.pi * 0.4 + i, petals: 5);
      } else {
        _leaf(
          canvas,
          pos,
          r * 0.42,
          a + 2.2,
          leafGreen,
          leafDark,
          widthFactor: 0.4,
        );
        _leaf(
          canvas,
          pos,
          r * 0.36,
          a + 0.9,
          leafGreen,
          leafDark,
          widthFactor: 0.4,
        );
        // Bud.
        _gem(
          canvas,
          pos + Offset(math.cos(a), math.sin(a)) * r * 0.14,
          r * 0.09,
          pal.primary,
          a + math.pi / 2,
        );
      }
    }
  }

  /// Royal filigree scrolls + hanging gem at the bottom.
  void _filigree(Canvas canvas, Offset c, double r, _Pal pal) {
    for (final side in [-1.0, 1.0]) {
      final base = Offset(c.dx + side * r * 0.42, c.dy + r * 0.98);
      for (var s = 0; s < 2; s++) {
        final path = Path();
        for (var i = 0; i <= 24; i++) {
          final f = i / 24;
          final ang = f * math.pi * 3.4 * side + (side > 0 ? math.pi : 0);
          final rr = r * (0.2 - f * 0.15) * (s == 0 ? 1 : 0.62);
          final p =
              base +
              Offset(
                side * (s * r * 0.3) + math.cos(ang) * rr,
                math.sin(ang) * rr * 0.8 + math.sin(t * math.pi * 2 + s) * 1.2,
              );
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = math.max(1.4, r * 0.045)
            ..color = pal.primary.withValues(alpha: 0.95),
        );
      }
      _leaf(
        canvas,
        base + Offset(side * r * 0.16, -r * 0.05),
        r * 0.3,
        side * 2.0,
        pal.primary,
        pal.dark,
        widthFactor: 0.36,
      );
    }
    _gem(canvas, Offset(c.dx, c.dy + r * 1.1), r * 0.16, pal.accent, 0);
  }

  /// Big faceted amethyst in a gold prong setting (royal crest).
  void _gemCrest(Canvas canvas, Offset c, double r, _Pal pal, double t) {
    canvas.drawCircle(
      c,
      r * 1.35,
      Paint()
        ..color = pal.glow.withValues(alpha: 0.45 + 0.25 * _pulse(t))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Gold halo ring + prongs.
    canvas.drawCircle(
      c,
      r * 1.02,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.2
        ..shader = SweepGradient(
          colors: [pal.dark, pal.primary, pal.light, pal.secondary, pal.dark],
          transform: GradientRotation(t * math.pi * 2),
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3 - math.pi / 2;
      canvas.drawCircle(
        c + Offset(math.cos(a), math.sin(a)) * r * 1.02,
        r * 0.13,
        _metal(Rect.fromCircle(center: c, radius: r), pal),
      );
    }
    _gem(canvas, c, r * 0.78, pal.accent, 0);
    _sparkle(canvas, c + Offset(r * 0.55, -r * 0.6), r * 0.42, Colors.white);
  }

  /// Neon camera-aperture: rotating blades, segmented glow ring.
  void _aperture(Canvas canvas, Offset c, double r, _Pal pal) {
    // Dark enamel track.
    canvas.drawCircle(
      c,
      r * 0.97,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.17
        ..color = pal.deep.withValues(alpha: 0.94),
    );
    // Blades.
    for (var i = 0; i < 6; i++) {
      final a = t * math.pi * 2 * 0.14 + i * math.pi / 3;
      final hue = Color.lerp(pal.primary, pal.secondary, i / 5)!;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 0.97),
        a,
        math.pi / 3 * 0.78,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.13
          ..color = hue.withValues(alpha: 0.95)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
      );
      // Blade chord line.
      final p1 = c + Offset(math.cos(a), math.sin(a)) * r * 1.04;
      final p2 = c + Offset(math.cos(a + 0.62), math.sin(a + 0.62)) * r * 0.9;
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = math.max(1.2, r * 0.04)
          ..strokeCap = StrokeCap.round
          ..color = pal.light.withValues(alpha: 0.85),
      );
      _gem(
        canvas,
        c + Offset(math.cos(a + 0.41), math.sin(a + 0.41)) * r * 0.97,
        r * 0.07,
        i.isEven ? pal.accent : Colors.white,
        a,
      );
    }
    // Counter-rotating dashed neon ring.
    for (var i = 0; i < 18; i++) {
      final a = -t * math.pi * 2 * 0.35 + i * math.pi / 9;
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * 1.13),
        a,
        0.16,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = math.max(1.6, r * 0.055)
          ..color = (i.isEven ? pal.primary : pal.accent).withValues(
            alpha: 0.55 + 0.45 * _pulse(t, 2),
          ),
      );
    }
  }

  /// Wrapped turban crest with jewel + feather plume (night frame).
  void _turban(Canvas canvas, Offset base, double width, _Pal pal, double t) {
    final h = width * 0.62;
    final rect = Rect.fromCenter(
      center: Offset(base.dx, base.dy - h / 2),
      width: width,
      height: h,
    );
    canvas.drawOval(
      rect.inflate(width * 0.08),
      Paint()
        ..color = pal.glow.withValues(alpha: 0.4 + 0.2 * _pulse(t))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    // Feather plume sweeping up-right.
    final sway = math.sin(t * math.pi * 2) * width * 0.03;
    _leaf(
      canvas,
      Offset(base.dx + width * 0.1, base.dy - h * 0.82),
      width * 0.52,
      0.55 + sway,
      pal.secondary,
      pal.dark,
      widthFactor: 0.3,
    );
    _leaf(
      canvas,
      Offset(base.dx + width * 0.06, base.dy - h * 0.8),
      width * 0.42,
      0.95 + sway,
      pal.primary,
      pal.deep,
      widthFactor: 0.3,
    );
    // Dome.
    final dome = Path()
      ..moveTo(base.dx - width / 2, base.dy)
      ..quadraticBezierTo(
        base.dx - width * 0.52,
        base.dy - h * 0.95,
        base.dx - width * 0.12,
        base.dy - h,
      )
      ..quadraticBezierTo(
        base.dx + width * 0.34,
        base.dy - h * 1.06,
        base.dx + width / 2,
        base.dy - h * 0.42,
      )
      ..quadraticBezierTo(
        base.dx + width * 0.52,
        base.dy - h * 0.1,
        base.dx + width / 2,
        base.dy,
      )
      ..close();
    canvas.drawPath(
      dome,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [pal.secondary, pal.primary, pal.deep, pal.dark],
          stops: const [0, 0.4, 0.75, 1],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipPath(dome);
    // Wrap bands.
    for (var i = 0; i < 4; i++) {
      final y = base.dy - h * (0.18 + i * 0.22);
      final band = Path()
        ..moveTo(base.dx - width * 0.55, y + h * 0.14)
        ..quadraticBezierTo(
          base.dx,
          y - h * 0.24,
          base.dx + width * 0.55,
          y + h * 0.1,
        );
      canvas.drawPath(
        band,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.075
          ..color = (i.isEven ? pal.light : pal.accent).withValues(alpha: 0.75),
      );
    }
    canvas.restore();
    canvas.drawPath(
      dome,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, width * 0.026)
        ..color = pal.accent.withValues(alpha: 0.9),
    );
    // Centre jewel in gold setting + hanging pearls.
    _gemCrest(
      canvas,
      Offset(base.dx, base.dy - h * 0.52),
      width * 0.17,
      _Pal(
        pal.deep,
        pal.dark,
        pal.accent,
        pal.dark,
        pal.light,
        const Color(0xFF38BDF8),
        pal.accent,
      ),
      t,
    );
    for (var i = -2; i <= 2; i++) {
      final drop = width * (0.05 + (2 - i.abs()) * 0.035);
      final x = base.dx + i * width * 0.17;
      canvas.drawLine(
        Offset(x, base.dy),
        Offset(x, base.dy + drop),
        Paint()
          ..strokeWidth = 1
          ..color = pal.accent.withValues(alpha: 0.8),
      );
      canvas.drawCircle(
        Offset(x, base.dy + drop + width * 0.035),
        width * 0.038,
        Paint()..color = pal.light,
      );
    }
  }

  /// Two swans facing each other, necks forming a heart (night frame).
  void _swanPair(Canvas canvas, Offset c, double r, _Pal pal) {
    final bob = math.sin(t * math.pi * 2) * r * 0.02;
    for (final side in [-1.0, 1.0]) {
      final bodyC = Offset(c.dx + side * r * 0.62, c.dy + r * 1.02 + bob);
      canvas.save();
      canvas.translate(bodyC.dx, bodyC.dy);
      canvas.scale(side, 1);
      // Body: layered feather teardrop.
      for (var layer = 0; layer < 3; layer++) {
        final body = Path()
          ..moveTo(-r * 0.42, r * 0.1)
          ..quadraticBezierTo(
            -r * 0.3,
            -r * (0.3 - layer * 0.07),
            r * 0.08,
            -r * (0.34 - layer * 0.08),
          )
          ..quadraticBezierTo(r * 0.44, -r * 0.22, r * 0.4, r * 0.08)
          ..quadraticBezierTo(r * 0.1, r * 0.24, -r * 0.42, r * 0.1)
          ..close();
        canvas.drawPath(
          body,
          Paint()
            ..shader =
                LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white,
                    Color.lerp(pal.light, pal.secondary, 0.25 + layer * 0.22)!,
                  ],
                ).createShader(
                  Rect.fromCircle(center: Offset.zero, radius: r * 0.45),
                ),
        );
      }
      // Tail feathers.
      _leaf(
        canvas,
        Offset(-r * 0.36, r * 0.02),
        r * 0.34,
        -2.2,
        pal.light,
        pal.secondary,
        widthFactor: 0.34,
      );
      // S-neck rising toward the centre.
      final neck = Path()
        ..moveTo(r * 0.3, -r * 0.12)
        ..cubicTo(r * 0.52, -r * 0.44, r * 0.14, -r * 0.52, r * 0.3, -r * 0.78);
      canvas.drawPath(
        neck,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.17
          ..color = Colors.white,
      );
      canvas.drawPath(
        neck,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = r * 0.07
          ..color = pal.light.withValues(alpha: 0.9),
      );
      // Head + golden beak pointing inward/down.
      final head = Offset(r * 0.32, -r * 0.8);
      canvas.drawCircle(head, r * 0.13, Paint()..color = Colors.white);
      final beak = Path()
        ..moveTo(head.dx + r * 0.08, head.dy - r * 0.04)
        ..lineTo(head.dx + r * 0.3, head.dy + r * 0.08)
        ..lineTo(head.dx + r * 0.05, head.dy + r * 0.1)
        ..close();
      canvas.drawPath(beak, Paint()..color = pal.accent);
      canvas.drawCircle(
        head + Offset(r * 0.04, -r * 0.03),
        r * 0.028,
        Paint()..color = pal.deep,
      );
      // Tiny crown sparkle on head.
      _sparkle(
        canvas,
        head + Offset(-r * 0.05, -r * 0.2),
        r * 0.12,
        pal.accent,
      );
      canvas.restore();
    }
    // Heart where the necks meet + water ripple.
    _heart(
      canvas,
      Offset(c.dx, c.dy + r * 0.94 + bob),
      r * 0.2,
      pal,
      color: const Color(0xFFFF5D8F),
      outline: true,
    );
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 1.22),
          width: r * (0.7 + phase * 1.1),
          height: r * (0.16 + phase * 0.2),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = pal.secondary.withValues(alpha: (1 - phase) * 0.55),
      );
    }
  }

  void _cherries(Canvas canvas, Offset p, double r) {
    final stem = Paint()
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = math.max(1.2, r * 0.09)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final top = p + Offset(r * 0.3, -r * 0.95);
    canvas.drawPath(
      Path()
        ..moveTo(p.dx - r * 0.5, p.dy + r * 0.35)
        ..quadraticBezierTo(p.dx - r * 0.1, p.dy - r * 0.5, top.dx, top.dy),
      stem,
    );
    canvas.drawPath(
      Path()
        ..moveTo(p.dx + r * 0.62, p.dy + r * 0.6)
        ..quadraticBezierTo(p.dx + r * 0.72, p.dy - r * 0.4, top.dx, top.dy),
      stem,
    );
    _leaf(
      canvas,
      top,
      r * 0.72,
      1.15,
      const Color(0xFF2FA36B),
      const Color(0xFF14532D),
      widthFactor: 0.44,
    );
    for (final (off, rr, col) in [
      (Offset(-r * 0.52, r * 0.55), r * 0.58, const Color(0xFFD42B2B)),
      (Offset(r * 0.66, r * 0.82), r * 0.5, const Color(0xFFFF3355)),
    ]) {
      canvas.drawCircle(
        p + off,
        rr,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.45),
            colors: [
              Color.lerp(col, Colors.white, 0.55)!,
              col,
              Color.lerp(col, Colors.black, 0.4)!,
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: p + off, radius: rr)),
      );
      canvas.drawCircle(
        p + off + Offset(-rr * 0.36, -rr * 0.4),
        rr * 0.18,
        Paint()..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  /// Green-white national rosette ribbon (cherry frame bottom).
  void _nationalRosette(Canvas canvas, Offset c, double r, _Pal pal) {
    // Ribbon tails: green + white stripes.
    for (final side in [-1.0, 1.0]) {
      for (var stripe = 0; stripe < 3; stripe++) {
        final x0 = c.dx + side * r * (0.08 + stripe * 0.24);
        final tail = Path()
          ..moveTo(x0, c.dy + r * 0.2)
          ..lineTo(x0 + side * r * 0.22, c.dy + r * 0.28)
          ..lineTo(x0 + side * r * 0.3, c.dy + r * 1.05)
          ..lineTo(x0 + side * r * 0.1, c.dy + r * 0.88)
          ..lineTo(x0 - side * r * 0.02, c.dy + r * 1.02)
          ..close();
        canvas.drawPath(
          tail,
          Paint()
            ..color = stripe == 1
                ? Colors.white
                : const Color(0xFF16A34A).withValues(alpha: 0.95),
        );
      }
    }
    // Pleated rosette.
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + t * math.pi * 0.25;
      _leaf(
        canvas,
        c,
        r * 0.92,
        a + math.pi / 2,
        i.isEven ? const Color(0xFF16A34A) : Colors.white,
        i.isEven ? const Color(0xFF14532D) : const Color(0xFFCBD5E1),
        widthFactor: 0.42,
      );
    }
    canvas.drawCircle(
      c,
      r * 0.44,
      _metal(Rect.fromCircle(center: c, radius: r * 0.44), pal),
    );
    _heart(canvas, c, r * 0.26, pal, color: const Color(0xFFD42B2B));
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      old.t != t || old.style.motif != style.motif || old.front != front;
}

// ---------------------------------------------------------------------------
// Seats — gold ring on dark / ruby throne / aqua mic ring / lavender ring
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
    final pal = _palFor(style);
    final c = Offset(size.width / 2, size.height * 0.48);
    final r = size.width * 0.435;
    if (front) {
      _front(canvas, size, c, r, pal);
    } else {
      _back(canvas, size, c, r, pal);
    }
  }

  void _back(Canvas canvas, Size size, Offset c, double r, _Pal pal) {
    // Halo + ground platform with moving glow arc.
    canvas.drawCircle(
      c,
      r * 1.28,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pal.glow.withValues(
              alpha: (speaking ? 0.42 : 0.3) + 0.12 * _pulse(t),
            ),
            pal.glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * 1.28)),
    );
    switch (style.motif) {
      case DecorationMotif.throne:
        _throneChair(canvas, size, c, r, pal);
        break;
      case DecorationMotif.goldSeat:
        // Dark velvet disc the gold ring glows against.
        canvas.drawCircle(
          c,
          r * 1.12,
          _velvet(Rect.fromCircle(center: c, radius: r * 1.12), pal),
        );
        _rays(
          canvas,
          c,
          r * 1.02,
          r * 1.3,
          t,
          pal,
          count: 16,
          alpha: 0.4,
          speed: 0.25,
        );
        break;
      case DecorationMotif.ocean:
        canvas.drawCircle(
          c,
          r * 1.1,
          Paint()
            ..shader = RadialGradient(
              colors: [
                pal.primary.withValues(alpha: 0.32),
                pal.deep.withValues(alpha: 0.55),
              ],
            ).createShader(Rect.fromCircle(center: c, radius: r * 1.1)),
        );
        _bubbles(canvas, size, pal);
        break;
      case DecorationMotif.flower:
        _fallingPetals(canvas, Offset.zero & size, t, pal);
        break;
      default:
        break;
    }
    _platform(canvas, size, pal);
  }

  void _front(Canvas canvas, Size size, Offset c, double r, _Pal pal) {
    final boost = speaking ? 1.25 : 1.0;
    switch (style.motif) {
      case DecorationMotif.goldSeat:
        _ring(
          canvas,
          c,
          r,
          4.6,
          pal,
          t,
          gems: 8,
          cometSpeed: boost,
          glowAlpha: 0.55,
        );
        _crown(canvas, Offset(c.dx, c.dy - r * 0.92), r * 0.52, pal, t);
        _badge(
          canvas,
          Offset(c.dx, c.dy + r * 1.02),
          r * 0.3,
          pal,
          (cc, rr) => _gem(canvas, cc, rr * 0.62, pal.accent, 0),
        );
        break;
      case DecorationMotif.throne:
        _ring(
          canvas,
          c,
          r,
          4.4,
          pal,
          t,
          gems: 6,
          gemColor: pal.accent,
          cometSpeed: boost,
          glowAlpha: 0.5,
        );
        _badge(
          canvas,
          Offset(c.dx, c.dy + r * 1.04),
          r * 0.32,
          pal,
          (cc, rr) => _heart(canvas, cc, rr * 0.55, pal, color: pal.accent),
        );
        break;
      case DecorationMotif.ocean:
        _aquaRing(canvas, c, r, pal);
        _badge(
          canvas,
          Offset(c.dx, c.dy + r * 1.04),
          r * 0.34,
          pal,
          (cc, rr) => _micGlyph(canvas, cc, rr, pal),
        );
        _bubbles(canvas, size, pal, front: true);
        break;
      case DecorationMotif.flower:
        _lavenderRing(canvas, c, r, pal);
        final a = t * math.pi * 2;
        _butterfly(
          canvas,
          c + Offset(math.cos(a) * r * 1.18, math.sin(a) * r * 1.05 - 2),
          8.5,
          pal,
          t,
          0.3,
          a + math.pi / 2,
        );
        break;
      default:
        _ring(canvas, c, r, 4.2, pal, t, gems: 6, cometSpeed: boost);
    }
    if (speaking) {
      // Extra expanding pulse so speaking reads instantly.
      final phase = (t * 2.2) % 1;
      canvas.drawCircle(
        c,
        r * (1.04 + phase * 0.34),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 * (1 - phase) + 0.6
          ..color = pal.glow.withValues(alpha: (1 - phase) * 0.75)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
      );
    }
    _orbitSparkles(
      canvas,
      c,
      r * 1.16,
      t,
      pal,
      count: 7,
      size: 2.8,
      speed: boost,
    );
  }

  void _platform(Canvas canvas, Size size, _Pal pal) {
    final platform = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.94),
      width: size.width * 0.94,
      height: size.height * 0.2,
    );
    canvas.drawOval(
      platform.inflate(3),
      Paint()
        ..color = pal.glow.withValues(alpha: speaking ? 0.45 : 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawOval(platform, _metal(platform, pal));
    canvas.drawOval(
      platform.deflate(2.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.light.withValues(alpha: 0.85),
    );
    // Moving glow travelling the platform rim.
    canvas.drawArc(
      platform.inflate(1.5),
      t * math.pi * 2,
      1.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.8
        ..color = Colors.white.withValues(alpha: 0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
  }

  /// Ruby king chair: tall tufted back, gold trim, crown, armrests.
  void _throneChair(Canvas canvas, Size size, Offset c, double r, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final back = Path()
      ..moveTo(w * 0.06, h * 0.96)
      ..lineTo(w * 0.08, h * 0.3)
      ..quadraticBezierTo(w * 0.08, h * 0.1, w * 0.3, h * 0.16)
      ..lineTo(w * 0.5, h * 0.02)
      ..lineTo(w * 0.7, h * 0.16)
      ..quadraticBezierTo(w * 0.92, h * 0.1, w * 0.92, h * 0.3)
      ..lineTo(w * 0.94, h * 0.96)
      ..close();
    canvas.drawPath(
      back,
      Paint()
        ..color = pal.accent.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      back,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(pal.accent, Colors.white, 0.22)!,
            pal.accent,
            pal.deep,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Offset.zero & size),
    );
    // Tufted diamond stitching.
    canvas.save();
    canvas.clipPath(back);
    final stitch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = Colors.black.withValues(alpha: 0.28);
    for (var i = -4; i < 9; i++) {
      canvas.drawLine(Offset(i * 9.0, 0), Offset(i * 9.0 + h * 0.7, h), stitch);
      canvas.drawLine(Offset(i * 9.0, 0), Offset(i * 9.0 - h * 0.7, h), stitch);
    }
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 4; col++) {
        final p = Offset(w * (0.22 + col * 0.19), h * (0.3 + row * 0.18));
        canvas.drawCircle(
          p,
          1.5,
          _metal(Rect.fromCircle(center: p, radius: 2), pal),
        );
      }
    }
    canvas.restore();
    // Gold trim + finials.
    canvas.drawPath(
      back,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..shader = SweepGradient(
          colors: [pal.dark, pal.primary, pal.light, pal.secondary, pal.dark],
          transform: GradientRotation(t * math.pi * 2),
        ).createShader(Offset.zero & size),
    );
    for (final fx in [0.1, 0.5, 0.9]) {
      final p = Offset(w * fx, h * (fx == 0.5 ? 0.02 : 0.14));
      canvas.drawCircle(
        p,
        3.4,
        _metal(Rect.fromCircle(center: p, radius: 3.4), pal),
      );
      _gem(canvas, p, 1.9, pal.accent, 0);
    }
    _crown(canvas, Offset(c.dx, h * 0.16), r * 0.5, pal, t);
    // Armrests with gold scroll ends.
    for (final side in [-1.0, 1.0]) {
      final arm = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(c.dx + side * r * 1.06, h * 0.74),
          width: r * 0.42,
          height: h * 0.34,
        ),
        const Radius.circular(6),
      );
      canvas.drawRRect(arm, Paint()..color = pal.accent);
      canvas.drawRRect(
        arm,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = pal.primary,
      );
      canvas.drawCircle(
        Offset(c.dx + side * r * 1.06, h * 0.58),
        3.6,
        _metal(Rect.fromCircle(center: c, radius: r), pal),
      );
    }
  }

  /// Aqua ring with rotating wave dashes + droplet gems.
  void _aquaRing(Canvas canvas, Offset c, double r, _Pal pal) {
    _ring(
      canvas,
      c,
      r,
      4.2,
      pal,
      t,
      gems: 0,
      cometSpeed: speaking ? 1.5 : 1,
      glowAlpha: 0.5,
    );
    for (var i = 0; i < 12; i++) {
      final a = -t * math.pi * 2 * 0.7 + i * math.pi / 6;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      // Wave crest: little arc bulging outward.
      canvas.drawArc(
        Rect.fromCircle(center: p, radius: 3.4),
        a - 1.2,
        2.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 1.9
          ..color = (i.isEven ? Colors.white : pal.secondary).withValues(
            alpha: 0.9,
          ),
      );
      if (i % 3 == 0) {
        _gem(
          canvas,
          c + Offset(math.cos(a + 0.26), math.sin(a + 0.26)) * r,
          2.6,
          pal.accent,
          a + math.pi / 2,
        );
      }
    }
  }

  /// Lavender petal ring: alternating blossoms, petals and leaves.
  void _lavenderRing(Canvas canvas, Offset c, double r, _Pal pal) {
    _ring(
      canvas,
      c,
      r,
      3.4,
      pal,
      t,
      gems: 0,
      cometSpeed: speaking ? 1.3 : 0.9,
      glowAlpha: 0.45,
    );
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5 + math.sin(t * math.pi * 2 + i) * 0.04;
      final pos = c + Offset(math.cos(a), math.sin(a)) * r * 1.02;
      if (i.isEven) {
        _flower(canvas, pos, 6.4, pal, t * math.pi * 0.6 + i, petals: 5);
      } else {
        _leaf(
          canvas,
          pos,
          9,
          a + 2.4,
          const Color(0xFF7FB069),
          const Color(0xFF2F5233),
          widthFactor: 0.42,
        );
        _gem(canvas, pos, 2.4, pal.accent, a);
      }
    }
  }

  void _bubbles(Canvas canvas, Size size, _Pal pal, {bool front = false}) {
    for (var i = 0; i < 7; i++) {
      final phase = (t * 0.65 + i / 7) % 1;
      final x =
          size.width * (0.12 + (i * 0.29) % 0.76) +
          math.sin((t * 2 + i) * math.pi * 2) * 2;
      final y = size.height * (0.92 - phase * 0.84);
      final rr = 1.4 + phase * 2.4;
      canvas.drawCircle(
        Offset(x, y),
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(
            alpha: (front ? 0.75 : 0.5) * math.sin(phase * math.pi),
          ),
      );
      canvas.drawCircle(
        Offset(x - rr * 0.35, y - rr * 0.35),
        rr * 0.28,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
  }

  /// Small round medallion badge hanging at the bottom of the ring.
  void _badge(
    Canvas canvas,
    Offset c,
    double r,
    _Pal pal,
    void Function(Offset, double) glyph,
  ) {
    canvas.drawCircle(
      c,
      r * 1.25,
      Paint()
        ..color = pal.glow.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawCircle(
      c,
      r,
      _velvet(Rect.fromCircle(center: c, radius: r), pal),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, r * 0.22)
        ..shader = SweepGradient(
          colors: [pal.dark, pal.primary, pal.light, pal.secondary, pal.dark],
          transform: GradientRotation(t * math.pi * 2),
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    glyph(c, r);
  }

  void _micGlyph(Canvas canvas, Offset c, double r, _Pal pal) {
    final capsule = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c + Offset(0, -r * 0.18),
        width: r * 0.52,
        height: r * 0.95,
      ),
      Radius.circular(r * 0.3),
    );
    canvas.drawRRect(
      capsule,
      _metal(Rect.fromCircle(center: c, radius: r), pal, vertical: true),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        c + Offset(-r * 0.16, -r * (0.42 - i * 0.22)),
        c + Offset(r * 0.16, -r * (0.42 - i * 0.22)),
        Paint()
          ..strokeWidth = 1
          ..color = pal.deep.withValues(alpha: 0.7),
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: c + Offset(0, -r * 0.05), radius: r * 0.52),
      0.25,
      math.pi - 0.5,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = math.max(1.3, r * 0.16)
        ..color = pal.light,
    );
    canvas.drawLine(
      c + Offset(0, r * 0.48),
      c + Offset(0, r * 0.72),
      Paint()
        ..strokeWidth = math.max(1.3, r * 0.16)
        ..color = pal.light,
    );
  }

  @override
  bool shouldRepaint(_SeatPainter old) =>
      old.t != t ||
      old.style.motif != style.motif ||
      old.speaking != speaking ||
      old.front != front;
}

// ---------------------------------------------------------------------------
// Mic waves — golden star ring / purple orbit / soft halo / fire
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
    final pal = _palFor(style);
    // Soft halo bed under the bars (strongest for ice).
    final halo = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 1.02,
      height: size.height * 1.7,
    );
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            pal.glow.withValues(
              alpha:
                  (style.motif == DecorationMotif.ice ? 0.5 : 0.32) *
                  (speaking ? 1 : 0.65),
            ),
            pal.glow.withValues(alpha: 0),
          ],
        ).createShader(halo),
    );

    const bars = 11;
    final barWidth = size.width / (bars * 1.85);
    for (var i = 0; i < bars; i++) {
      final centre = 1 - (i - bars ~/ 2).abs() / (bars * 0.72);
      final wave = speaking
          ? 0.3 + 0.7 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + i * 0.8))
          : 0.34 + 0.16 * math.sin(t * math.pi * 2 + i * 0.9);
      final height = math.max(3.0, size.height * centre * wave);
      final x = size.width * (i + 0.5) / bars;
      final rect = Rect.fromCenter(
        center: Offset(x, size.height / 2),
        width: barWidth,
        height: height,
      );
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(99));
      final f = i / (bars - 1);
      final top = switch (style.motif) {
        DecorationMotif.fire => Color.lerp(
          const Color(0xFFFFD54F),
          const Color(0xFFFF8A3D),
          f,
        )!,
        DecorationMotif.rainbow => Color.lerp(pal.light, pal.secondary, f)!,
        DecorationMotif.ice => Colors.white,
        _ => pal.light,
      };
      final bottom = switch (style.motif) {
        DecorationMotif.fire => const Color(0xFFD42B2B),
        DecorationMotif.rainbow => pal.dark,
        DecorationMotif.ice => pal.secondary,
        _ => pal.dark,
      };
      // Glow copy, body, bright core line, gem cap.
      canvas.drawRRect(
        rrect.inflate(1.6),
        Paint()
          ..color = pal.glow.withValues(alpha: speaking ? 0.5 : 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [top, Color.lerp(top, bottom, 0.5)!, bottom],
          ).createShader(rect),
      );
      canvas.drawLine(
        Offset(x, size.height / 2 - height / 2 + 1.5),
        Offset(x, size.height / 2 + height / 2 - 1.5),
        Paint()
          ..strokeWidth = math.max(0.8, barWidth * 0.3)
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.55),
      );
      if (style.motif == DecorationMotif.fire && i.isEven) {
        _flame(
          canvas,
          Offset(x, size.height / 2 - height / 2 + 1),
          barWidth * 1.15,
          height * 0.62 + 4,
          t,
          i * 0.17,
        );
      }
    }

    // Themed particles travelling above the bars.
    for (var i = 0; i < 6; i++) {
      final phase = (t * (speaking ? 1.15 : 0.6) + i / 6) % 1;
      final pos = Offset(
        size.width * (0.08 + i * 0.168),
        size.height * (1.02 - phase * 1.05),
      );
      final alpha = math.sin(phase * math.pi) * (speaking ? 0.95 : 0.55);
      switch (style.motif) {
        case DecorationMotif.goldWave:
          _sparkle(canvas, pos, 3.6, pal.primary.withValues(alpha: alpha));
          break;
        case DecorationMotif.rainbow:
          canvas.drawCircle(
            pos,
            2.2,
            Paint()
              ..color = (i.isEven ? pal.primary : pal.secondary).withValues(
                alpha: alpha,
              )
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
          );
          break;
        case DecorationMotif.ice:
          _sparkle(canvas, pos, 3, Colors.white.withValues(alpha: alpha));
          break;
        case DecorationMotif.fire:
          canvas.drawCircle(
            pos,
            1.7,
            Paint()
              ..color = const Color(0xFFFFB74D).withValues(alpha: alpha)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
          );
          break;
        default:
          _sparkle(canvas, pos, 3, pal.light.withValues(alpha: alpha));
      }
    }
    // Purple orbit arc sweeping over the bars.
    if (style.motif == DecorationMotif.rainbow) {
      final orbit = Rect.fromCenter(
        center: Offset(size.width / 2, size.height / 2),
        width: size.width * 1.04,
        height: size.height * 1.55,
      );
      canvas.drawArc(
        orbit,
        t * math.pi * 2,
        2.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2
          ..color = pal.primary.withValues(alpha: 0.8)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
      );
      final a = t * math.pi * 2 + 2.4;
      _gem(
        canvas,
        Offset(
          size.width / 2 + math.cos(a) * orbit.width / 2,
          size.height / 2 + math.sin(a) * orbit.height / 2,
        ),
        3,
        pal.secondary,
        a,
      );
    }
  }

  @override
  bool shouldRepaint(_MicWavePainter old) =>
      old.t != t || old.style.motif != style.motif || old.speaking != speaking;
}

/// Speaking rings: pulse + expand + fade for EVERY mic wave, each with
/// its own identity (stars / orbit / halo / flames).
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
    final pal = _palFor(style);
    final c = Offset(size.width / 2, size.height / 2);
    final maxR = size.shortestSide * 0.49;
    final baseR = maxR * 0.8;

    // Expanding pulse waves (the speaking heartbeat).
    final waves = speaking ? 3 : 2;
    for (var i = 0; i < waves; i++) {
      final phase = (t * (speaking ? 1.5 : 0.55) + i / waves) % 1;
      final radius = baseR * (0.92 + phase * 0.42);
      final alpha = (1 - phase) * (speaking ? 0.85 : 0.34);
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (speaking ? 3.4 : 2) * (1 - phase) + 0.7
          ..color = pal.glow.withValues(alpha: alpha)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            style.motif == DecorationMotif.ice ? 3.2 : 1.6,
          ),
      );
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1
          ..color = Colors.white.withValues(alpha: alpha * 0.75),
      );
    }

    // Identity ring hugging the avatar, comet always travelling.
    _ring(
      canvas,
      c,
      baseR,
      speaking ? 3.6 : 2.8,
      pal,
      t,
      gems: style.motif == DecorationMotif.goldWave ? 6 : 0,
      cometSpeed: speaking ? 1.7 : 1,
      glowAlpha: speaking ? 0.55 : 0.36,
    );

    switch (style.motif) {
      case DecorationMotif.goldWave:
        // Golden star ring: stars orbiting on the ring.
        for (var i = 0; i < 8; i++) {
          final a = t * math.pi * 2 * (speaking ? 1.2 : 0.7) + i * math.pi / 4;
          final p = c + Offset(math.cos(a), math.sin(a)) * baseR * 1.09;
          _sparkle(
            canvas,
            p,
            i.isEven ? 4.6 : 3.2,
            (i.isEven ? pal.primary : Colors.white).withValues(
              alpha: speaking ? 1 : 0.75,
            ),
          );
        }
        break;
      case DecorationMotif.rainbow:
        // Purple orbit: tilted ellipse rings with planet gems.
        for (var o = 0; o < 2; o++) {
          canvas.save();
          canvas.translate(c.dx, c.dy);
          canvas.rotate(o == 0 ? -0.42 : 0.5);
          final orbit = Rect.fromCenter(
            center: Offset.zero,
            width: baseR * 2.42,
            height: baseR * 1.5,
          );
          canvas.drawOval(
            orbit,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.7
              ..color = (o == 0 ? pal.primary : pal.secondary).withValues(
                alpha: speaking ? 0.85 : 0.5,
              )
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
          );
          final a = t * math.pi * 2 * (o == 0 ? 1.15 : -0.85) + o * 2.1;
          final planet = Offset(
            math.cos(a) * orbit.width / 2,
            math.sin(a) * orbit.height / 2,
          );
          canvas.drawCircle(
            planet,
            speaking ? 4.4 : 3.6,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.4, -0.4),
                colors: [Colors.white, o == 0 ? pal.secondary : pal.primary],
              ).createShader(Rect.fromCircle(center: planet, radius: 5)),
          );
          _sparkle(canvas, planet, 7, pal.light.withValues(alpha: 0.8));
          canvas.restore();
        }
        break;
      case DecorationMotif.ice:
        // Soft halo: wide blurred breathing glow + snow sparkles.
        final breathe = 0.85 + 0.3 * _pulse(t, speaking ? 2.4 : 1);
        canvas.drawCircle(
          c,
          baseR * 1.08 * breathe,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 9 * breathe
            ..color = pal.glow.withValues(alpha: speaking ? 0.4 : 0.24)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
        _orbitSparkles(
          canvas,
          c,
          baseR * 1.14,
          t,
          pal,
          count: 9,
          size: 3.4,
          speed: speaking ? 1.3 : 0.7,
        );
        break;
      case DecorationMotif.fire:
        // Flame tongues licking around the ring + rising embers.
        for (var i = 0; i < 14; i++) {
          final a = i * math.pi / 7 + math.sin(t * math.pi * 4 + i) * 0.05;
          final base = c + Offset(math.cos(a), math.sin(a)) * baseR * 1.02;
          canvas.save();
          canvas.translate(base.dx, base.dy);
          canvas.rotate(a + math.pi / 2);
          _flame(canvas, Offset.zero, 4.6, speaking ? 13 : 9, t, i * 0.13);
          canvas.restore();
        }
        for (var i = 0; i < 8; i++) {
          final phase = (t * 1.3 + i / 8) % 1;
          final pos = Offset(
            c.dx + math.sin(i * 2.7 + t * 6) * baseR * 0.85,
            c.dy + baseR * (0.95 - phase * 1.9),
          );
          canvas.drawCircle(
            pos,
            1.8 * (1 - phase) + 0.6,
            Paint()
              ..color = const Color(
                0xFFFFB74D,
              ).withValues(alpha: (1 - phase) * (speaking ? 0.95 : 0.5))
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.4),
          );
        }
        break;
      default:
        _orbitSparkles(
          canvas,
          c,
          baseR * 1.12,
          t,
          pal,
          count: 8,
          size: 3.2,
          speed: speaking ? 1.4 : 0.8,
        );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.t != t || old.style.motif != style.motif || old.speaking != speaking;
}

// ---------------------------------------------------------------------------
// Store previews: Car entrances, Special relation cards, Unique ID badges
// ---------------------------------------------------------------------------

class _PreviewPainter extends CustomPainter {
  final StoreItem item;
  final double t;
  const _PreviewPainter({required this.item, required this.t});

  _Pal get _pal {
    final motif = switch (item.id) {
      'golden-suv' ||
      'golden-knight' ||
      'hero-descends' => DecorationMotif.crown,
      'queen-descends' || 'cp-love-card' => DecorationMotif.rose,
      'cp-swan' ||
      'cp-separation-card' ||
      'brother-separation' => DecorationMotif.moon,
      'magic-lamp' => DecorationMotif.cherry,
      'spaceship' || 'bomber' => DecorationMotif.star,
      'golden-lambor' => DecorationMotif.generic,
      _ => DecorationMotif.generic,
    };
    return _palFor(DecorationStyle(item.colors, motif));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pal = _pal;
    final c = Offset(size.width / 2, size.height / 2);
    // Entrance backdrop: radial glow, rotating rays, comet arc.
    canvas.drawCircle(
      c,
      size.shortestSide * 0.52,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                pal.glow.withValues(alpha: 0.36 + 0.14 * _pulse(t)),
                pal.glow.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: c, radius: size.shortestSide * 0.52),
            ),
    );
    _rays(
      canvas,
      c,
      size.shortestSide * 0.34,
      size.shortestSide * 0.52,
      t,
      pal,
      count: 16,
      alpha: 0.3,
      speed: 0.18,
    );
    switch (item.category) {
      case 'Car':
        _entrance(canvas, size, pal);
        break;
      case 'Special':
        _relationCards(canvas, size, pal);
        break;
      case 'Unique ID':
        _idBadge(canvas, size, pal);
        break;
      default:
        _ring(canvas, c, size.shortestSide * 0.36, 5, pal, t, gems: 8);
        _gem(canvas, c, size.shortestSide * 0.2, pal.accent, 0);
    }
    _comet(canvas, c, size.shortestSide * 0.47, t, pal.glow, width: 2.6);
    _orbitSparkles(
      canvas,
      c,
      size.shortestSide * 0.48,
      t,
      pal,
      count: 7,
      size: 3,
      speed: 0.8,
    );
  }

  // ---- Car / entrance -----------------------------------------------------
  void _entrance(Canvas canvas, Size size, _Pal pal) {
    final groundY = size.height * 0.82;
    // Light trail sweeping in behind the entrance.
    for (var i = 0; i < 4; i++) {
      final y = size.height * (0.42 + i * 0.11);
      final shift = ((t * 1.6 + i * 0.23) % 1) * size.width * 0.5;
      canvas.drawLine(
        Offset(size.width * 0.04 + shift * 0.4, y),
        Offset(size.width * 0.34 + shift * 0.4, y),
        Paint()
          ..strokeWidth = 2.2 - i * 0.3
          ..strokeCap = StrokeCap.round
          ..color = pal.light.withValues(alpha: 0.35 - i * 0.06)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
      );
    }
    // Ground shadow + underglow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, groundY + 4),
        width: size.width * 0.86,
        height: 13,
      ),
      Paint()
        ..color = pal.glow.withValues(alpha: 0.4 + 0.18 * _pulse(t))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width / 2, groundY + 4),
        width: size.width * 0.78,
        height: 8,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );

    switch (item.id) {
      case 'bomber':
        _plane(canvas, size, pal);
        break;
      case 'spaceship':
        _rocket(canvas, size, pal);
        break;
      case 'magic-lamp':
        _lamp(canvas, size, pal);
        break;
      case 'cp-swan':
        _swanEntrance(canvas, size, pal);
        break;
      case 'golden-knight':
        _knight(canvas, size, pal);
        break;
      case 'queen-descends':
        _royalFigure(canvas, size, pal, queen: true);
        break;
      case 'hero-descends':
        _royalFigure(canvas, size, pal, queen: false);
        break;
      case 'golden-lambor':
        _vehicle(canvas, size, pal, sports: true);
        break;
      case 'golden-suv':
        _vehicle(canvas, size, pal, suv: true);
        break;
      default:
        _vehicle(canvas, size, pal);
    }
  }

  void _vehicle(
    Canvas canvas,
    Size size,
    _Pal pal, {
    bool suv = false,
    bool sports = false,
  }) {
    final w = size.width;
    final h = size.height;
    final bob = math.sin(t * math.pi * 4) * 1.1;
    final baseY = h * 0.8 + bob;
    final body = Path();
    if (suv) {
      body
        ..moveTo(w * 0.08, baseY - h * 0.1)
        ..lineTo(w * 0.1, baseY - h * 0.34)
        ..quadraticBezierTo(
          w * 0.11,
          baseY - h * 0.44,
          w * 0.2,
          baseY - h * 0.45,
        )
        ..lineTo(w * 0.72, baseY - h * 0.45)
        ..quadraticBezierTo(
          w * 0.86,
          baseY - h * 0.44,
          w * 0.9,
          baseY - h * 0.3,
        )
        ..lineTo(w * 0.93, baseY - h * 0.12)
        ..quadraticBezierTo(
          w * 0.93,
          baseY - h * 0.04,
          w * 0.85,
          baseY - h * 0.04,
        )
        ..lineTo(w * 0.16, baseY - h * 0.04)
        ..quadraticBezierTo(
          w * 0.08,
          baseY - h * 0.04,
          w * 0.08,
          baseY - h * 0.1,
        )
        ..close();
    } else if (sports) {
      body
        ..moveTo(w * 0.05, baseY - h * 0.06)
        ..quadraticBezierTo(
          w * 0.06,
          baseY - h * 0.2,
          w * 0.24,
          baseY - h * 0.24,
        )
        ..quadraticBezierTo(
          w * 0.38,
          baseY - h * 0.42,
          w * 0.58,
          baseY - h * 0.42,
        )
        ..quadraticBezierTo(
          w * 0.78,
          baseY - h * 0.4,
          w * 0.94,
          baseY - h * 0.2,
        )
        ..quadraticBezierTo(
          w * 0.97,
          baseY - h * 0.08,
          w * 0.9,
          baseY - h * 0.05,
        )
        ..lineTo(w * 0.12, baseY - h * 0.05)
        ..quadraticBezierTo(
          w * 0.05,
          baseY - h * 0.05,
          w * 0.05,
          baseY - h * 0.06,
        )
        ..close();
    } else {
      body
        ..moveTo(w * 0.07, baseY - h * 0.08)
        ..quadraticBezierTo(
          w * 0.09,
          baseY - h * 0.24,
          w * 0.26,
          baseY - h * 0.27,
        )
        ..quadraticBezierTo(
          w * 0.36,
          baseY - h * 0.46,
          w * 0.56,
          baseY - h * 0.46,
        )
        ..quadraticBezierTo(
          w * 0.76,
          baseY - h * 0.45,
          w * 0.86,
          baseY - h * 0.27,
        )
        ..quadraticBezierTo(
          w * 0.94,
          baseY - h * 0.22,
          w * 0.94,
          baseY - h * 0.1,
        )
        ..quadraticBezierTo(
          w * 0.94,
          baseY - h * 0.04,
          w * 0.86,
          baseY - h * 0.04,
        )
        ..lineTo(w * 0.15, baseY - h * 0.04)
        ..quadraticBezierTo(
          w * 0.07,
          baseY - h * 0.04,
          w * 0.07,
          baseY - h * 0.08,
        )
        ..close();
    }
    final bodyRect = Rect.fromLTWH(0, baseY - h * 0.5, w, h * 0.5);
    canvas.drawPath(
      body,
      Paint()
        ..color = pal.glow.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(body, _metal(bodyRect, pal, vertical: true));
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = pal.dark.withValues(alpha: 0.85),
    );
    // Glass cabin.
    final glass = Path();
    if (suv) {
      glass
        ..moveTo(w * 0.17, baseY - h * 0.29)
        ..lineTo(w * 0.19, baseY - h * 0.41)
        ..lineTo(w * 0.46, baseY - h * 0.41)
        ..lineTo(w * 0.46, baseY - h * 0.29)
        ..close()
        ..moveTo(w * 0.5, baseY - h * 0.29)
        ..lineTo(w * 0.5, baseY - h * 0.41)
        ..lineTo(w * 0.7, baseY - h * 0.41)
        ..quadraticBezierTo(
          w * 0.8,
          baseY - h * 0.4,
          w * 0.83,
          baseY - h * 0.29,
        )
        ..close();
    } else {
      glass
        ..moveTo(w * (sports ? 0.34 : 0.32), baseY - h * 0.27)
        ..quadraticBezierTo(
          w * 0.42,
          baseY - h * 0.41,
          w * 0.56,
          baseY - h * 0.41,
        )
        ..quadraticBezierTo(
          w * 0.7,
          baseY - h * 0.4,
          w * 0.78,
          baseY - h * 0.27,
        )
        ..close();
    }
    canvas.drawPath(
      glass,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFFBFE9FF),
            const Color(0xFF1E3A5F),
            const Color(0xFF0B1D33),
          ],
        ).createShader(bodyRect),
    );
    canvas.drawLine(
      Offset(w * 0.38, baseY - h * 0.4),
      Offset(w * 0.52, baseY - h * 0.28),
      Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.5),
    );
    // Spoiler (sports) / roof rails (SUV).
    if (sports) {
      final spoiler = Path()
        ..moveTo(w * 0.04, baseY - h * 0.34)
        ..lineTo(w * 0.24, baseY - h * 0.3)
        ..lineTo(w * 0.22, baseY - h * 0.24)
        ..lineTo(w * 0.12, baseY - h * 0.25)
        ..lineTo(w * 0.12, baseY - h * 0.18)
        ..lineTo(w * 0.07, baseY - h * 0.18)
        ..close();
      canvas.drawPath(spoiler, _metal(bodyRect, pal));
    }
    if (suv) {
      canvas.drawLine(
        Offset(w * 0.2, baseY - h * 0.48),
        Offset(w * 0.72, baseY - h * 0.48),
        Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = pal.light,
      );
    }
    // Door line, handle, side skirt shine.
    canvas.drawLine(
      Offset(w * 0.48, baseY - h * 0.27),
      Offset(w * 0.48, baseY - h * 0.07),
      Paint()
        ..strokeWidth = 1.1
        ..color = pal.dark.withValues(alpha: 0.6),
    );
    canvas.drawLine(
      Offset(w * 0.54, baseY - h * 0.22),
      Offset(w * 0.62, baseY - h * 0.22),
      Paint()
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = pal.light,
    );
    canvas.drawLine(
      Offset(w * 0.14, baseY - h * 0.09),
      Offset(w * 0.88, baseY - h * 0.09),
      Paint()
        ..strokeWidth = 1.6
        ..color = pal.light.withValues(alpha: 0.75),
    );
    // Headlight + beam, tail light.
    final beam = Path()
      ..moveTo(w * 0.92, baseY - h * 0.18)
      ..lineTo(w * 1.02, baseY - h * 0.26)
      ..lineTo(w * 1.02, baseY - h * 0.02)
      ..close();
    canvas.drawPath(
      beam,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFFFF3B0).withValues(alpha: 0.55),
            const Color(0xFFFFF3B0).withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(w * 0.9, 0, w * 0.14, h)),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.9, baseY - h * 0.17),
        width: 9,
        height: 5,
      ),
      Paint()..color = const Color(0xFFFFF6D8),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.1, baseY - h * 0.17),
        width: 7,
        height: 4.5,
      ),
      Paint()..color = const Color(0xFFFF3355),
    );
    _shineSweep(canvas, body, bodyRect, t);
    _wheel(
      canvas,
      Offset(w * 0.26, baseY - h * 0.03),
      sports ? 10.5 : 11.5,
      pal,
    );
    _wheel(
      canvas,
      Offset(w * 0.74, baseY - h * 0.03),
      sports ? 10.5 : 11.5,
      pal,
    );
  }

  void _wheel(Canvas canvas, Offset c, double r, _Pal pal) {
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFF14181F));
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      c,
      r * 0.62,
      _metal(Rect.fromCircle(center: c, radius: r * 0.62), pal),
    );
    for (var i = 0; i < 5; i++) {
      final a = t * math.pi * 4 + i * math.pi * 2 / 5;
      canvas.drawLine(
        c,
        c + Offset(math.cos(a), math.sin(a)) * r * 0.58,
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = pal.deep.withValues(alpha: 0.85),
      );
    }
    canvas.drawCircle(c, r * 0.2, Paint()..color = pal.light);
  }

  void _plane(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final bob = math.sin(t * math.pi * 2) * 2;
    final cy = h * 0.46 + bob;
    // Contrails.
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(w * 0.02, cy + 6 + i * 6),
        Offset(w * (0.3 - i * 0.05), cy + 4 + i * 5),
        Paint()
          ..strokeWidth = 2.4 - i * 0.5
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.4 - i * 0.1)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    // Far wing + tail.
    final farWing = Path()
      ..moveTo(w * 0.52, cy)
      ..lineTo(w * 0.34, cy - h * 0.3)
      ..lineTo(w * 0.46, cy - h * 0.3)
      ..lineTo(w * 0.64, cy - h * 0.02)
      ..close();
    canvas.drawPath(farWing, Paint()..color = pal.dark);
    final tail = Path()
      ..moveTo(w * 0.16, cy - 2)
      ..lineTo(w * 0.08, cy - h * 0.26)
      ..lineTo(w * 0.2, cy - h * 0.26)
      ..lineTo(w * 0.28, cy - 2)
      ..close();
    canvas.drawPath(tail, _metal(Rect.fromLTWH(0, 0, w, h), pal));
    // Fuselage.
    final body = Path()
      ..moveTo(w * 0.1, cy + 4)
      ..quadraticBezierTo(w * 0.12, cy - h * 0.13, w * 0.34, cy - h * 0.14)
      ..lineTo(w * 0.78, cy - h * 0.12)
      ..quadraticBezierTo(w * 0.95, cy - h * 0.1, w * 0.96, cy)
      ..quadraticBezierTo(w * 0.95, cy + h * 0.11, w * 0.76, cy + h * 0.12)
      ..lineTo(w * 0.3, cy + h * 0.12)
      ..quadraticBezierTo(w * 0.12, cy + h * 0.11, w * 0.1, cy + 4)
      ..close();
    canvas.drawPath(
      body,
      _metal(Rect.fromLTWH(0, cy - h * 0.16, w, h * 0.32), pal, vertical: true),
    );
    _shineSweep(canvas, body, Rect.fromLTWH(0, cy - h * 0.16, w, h * 0.32), t);
    // Near wing.
    final wing = Path()
      ..moveTo(w * 0.56, cy + h * 0.06)
      ..lineTo(w * 0.4, cy + h * 0.34)
      ..lineTo(w * 0.54, cy + h * 0.34)
      ..lineTo(w * 0.7, cy + h * 0.08)
      ..close();
    canvas.drawPath(wing, _metal(Rect.fromLTWH(0, cy, w, h * 0.4), pal));
    _gem(canvas, Offset(w * 0.52, cy + h * 0.22), 4, pal.accent, 0);
    // Windows + nose light.
    for (var i = 0; i < 5; i++) {
      canvas.drawCircle(
        Offset(w * (0.62 + i * 0.062), cy - h * 0.045),
        2.6,
        Paint()..color = const Color(0xFFBFE9FF),
      );
    }
    _sparkle(canvas, Offset(w * 0.95, cy), 6, Colors.white);
  }

  void _rocket(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final bob = math.sin(t * math.pi * 2) * 2.4;
    final cx = w / 2;
    final top = h * 0.1 + bob;
    // Exhaust flame.
    _flame(canvas, Offset(cx, h * 0.86 + bob), 13, 24, t, 0.4);
    // Fins.
    for (final side in [-1.0, 1.0]) {
      final fin = Path()
        ..moveTo(cx + side * 13, h * 0.52 + bob)
        ..quadraticBezierTo(
          cx + side * 30,
          h * 0.68 + bob,
          cx + side * 28,
          h * 0.82 + bob,
        )
        ..lineTo(cx + side * 12, h * 0.78 + bob)
        ..close();
      canvas.drawPath(fin, _metal(Rect.fromLTWH(0, 0, w, h), pal));
    }
    // Body.
    final body = Path()
      ..moveTo(cx, top)
      ..quadraticBezierTo(cx + 17, top + h * 0.2, cx + 15, h * 0.58 + bob)
      ..lineTo(cx + 13, h * 0.8 + bob)
      ..lineTo(cx - 13, h * 0.8 + bob)
      ..lineTo(cx - 15, h * 0.58 + bob)
      ..quadraticBezierTo(cx - 17, top + h * 0.2, cx, top)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          colors: [pal.light, Colors.white, pal.primary, pal.dark],
          stops: const [0, 0.35, 0.75, 1],
        ).createShader(Rect.fromLTWH(cx - 17, top, 34, h * 0.72)),
    );
    _shineSweep(canvas, body, Rect.fromLTWH(cx - 17, top, 34, h * 0.72), t);
    // Nose band + portholes.
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, top + h * 0.24),
        width: 31,
        height: 16,
      ),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = pal.secondary,
    );
    for (var i = 0; i < 2; i++) {
      final p = Offset(cx, h * (0.4 + i * 0.17) + bob);
      canvas.drawCircle(
        p,
        7 - i * 1.4,
        _metal(Rect.fromCircle(center: p, radius: 7), pal),
      );
      canvas.drawCircle(
        p,
        5 - i * 1.4,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [const Color(0xFFBFE9FF), const Color(0xFF1E3A5F)],
          ).createShader(Rect.fromCircle(center: p, radius: 6)),
      );
    }
    // Orbit ring around the rocket.
    canvas.save();
    canvas.translate(cx, h * 0.52 + bob);
    canvas.rotate(-0.35);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: w * 0.92, height: h * 0.34),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = pal.accent.withValues(alpha: 0.8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );
    final a = t * math.pi * 2;
    _gem(
      canvas,
      Offset(math.cos(a) * w * 0.46, math.sin(a) * h * 0.17),
      4,
      pal.accent,
      a,
    );
    canvas.restore();
  }

  void _lamp(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.62;
    // Magic smoke swirl rising from the spout.
    for (var i = 0; i < 3; i++) {
      final phase = (t * 0.8 + i / 3) % 1;
      final pos = Offset(
        w * 0.78 + math.sin(phase * math.pi * 3 + i) * 7,
        cy - phase * h * 0.52,
      );
      canvas.drawCircle(
        pos,
        4 + phase * 8,
        Paint()
          ..color = pal.primary.withValues(alpha: (1 - phase) * 0.4)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      _sparkle(
        canvas,
        pos + const Offset(6, -4),
        4.4 * (1 - phase) + 1.6,
        pal.light.withValues(alpha: 1 - phase),
      );
    }
    _heart(
      canvas,
      Offset(w * 0.8, h * 0.16 + math.sin(t * math.pi * 2) * 2),
      7,
      pal,
      outline: true,
    );
    // Handle.
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.2, cy - 4), width: 26, height: 30),
      math.pi * 0.55,
      math.pi * 1.15,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = pal.secondary,
    );
    // Body with spout.
    final body = Path()
      ..moveTo(w * 0.18, cy + h * 0.1)
      ..quadraticBezierTo(w * 0.16, cy - h * 0.16, w * 0.42, cy - h * 0.18)
      ..quadraticBezierTo(w * 0.62, cy - h * 0.2, w * 0.74, cy - h * 0.3)
      ..lineTo(w * 0.86, cy - h * 0.34)
      ..quadraticBezierTo(w * 0.78, cy - h * 0.14, w * 0.66, cy - h * 0.02)
      ..quadraticBezierTo(w * 0.7, cy + h * 0.14, w * 0.5, cy + h * 0.17)
      ..lineTo(w * 0.3, cy + h * 0.17)
      ..quadraticBezierTo(w * 0.18, cy + h * 0.16, w * 0.18, cy + h * 0.1)
      ..close();
    canvas.drawPath(
      body,
      _metal(Rect.fromLTWH(0, cy - h * 0.36, w, h * 0.56), pal, vertical: true),
    );
    _shineSweep(canvas, body, Rect.fromLTWH(0, cy - h * 0.36, w, h * 0.56), t);
    // Lid + finial + gems + foot.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.44, cy - h * 0.19),
        width: 30,
        height: 11,
      ),
      _metal(Rect.fromLTWH(0, cy - h * 0.26, w, 14), pal),
    );
    _gem(canvas, Offset(w * 0.44, cy - h * 0.3), 5.5, pal.accent, 0);
    for (var i = 0; i < 4; i++) {
      _gem(
        canvas,
        Offset(w * (0.3 + i * 0.11), cy + h * 0.05),
        3.4,
        i.isEven ? pal.accent : const Color(0xFF38BDF8),
        0,
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.42, cy + h * 0.2),
        width: 34,
        height: 8,
      ),
      _metal(Rect.fromLTWH(0, cy, w, h * 0.3), pal),
    );
  }

  void _swanEntrance(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    // Water ripples.
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1;
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w / 2, h * 0.8),
          width: w * (0.4 + phase * 0.55),
          height: 8 + phase * 9,
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = pal.secondary.withValues(alpha: (1 - phase) * 0.6),
      );
    }
    final bob = math.sin(t * math.pi * 2) * 1.6;
    for (final side in [-1.0, 1.0]) {
      final bodyC = Offset(w / 2 + side * w * 0.24, h * 0.68 + bob);
      canvas.save();
      canvas.translate(bodyC.dx, bodyC.dy);
      canvas.scale(side, 1);
      for (var layer = 0; layer < 3; layer++) {
        final body = Path()
          ..moveTo(-19, 5)
          ..quadraticBezierTo(-14, -13 + layer * 3, 4, -15 + layer * 3.4)
          ..quadraticBezierTo(20, -10, 18, 4)
          ..quadraticBezierTo(4, 11, -19, 5)
          ..close();
        canvas.drawPath(
          body,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white,
                Color.lerp(pal.light, pal.secondary, 0.25 + layer * 0.22)!,
              ],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: 20)),
        );
      }
      _leaf(
        canvas,
        const Offset(-16, 1),
        15,
        -2.2,
        pal.light,
        pal.secondary,
        widthFactor: 0.34,
      );
      final neck = Path()
        ..moveTo(13, -5)
        ..cubicTo(23, -19, 6, -23, 13, -34);
      canvas.drawPath(
        neck,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 7.5
          ..color = Colors.white,
      );
      const head = Offset(14, -35);
      canvas.drawCircle(head, 5.6, Paint()..color = Colors.white);
      final beak = Path()
        ..moveTo(head.dx + 3.4, head.dy - 1.6)
        ..lineTo(head.dx + 13, head.dy + 3.4)
        ..lineTo(head.dx + 2, head.dy + 4.4)
        ..close();
      canvas.drawPath(beak, Paint()..color = const Color(0xFFF5C542));
      canvas.drawCircle(
        head + const Offset(1.6, -1.2),
        1.2,
        Paint()..color = pal.deep,
      );
      _crown(canvas, head + const Offset(-1, -6), 13, pal, t);
      canvas.restore();
    }
    _heart(
      canvas,
      Offset(w / 2, h * 0.34 + bob),
      10,
      pal,
      color: const Color(0xFFFF5D8F),
      outline: true,
    );
  }

  void _knight(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.5);
    // Crossed swords behind the shield.
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(side * 0.62);
      final blade = Path()
        ..moveTo(0, -h * 0.46)
        ..lineTo(3.4, -h * 0.34)
        ..lineTo(3.4, h * 0.3)
        ..lineTo(-3.4, h * 0.3)
        ..lineTo(-3.4, -h * 0.34)
        ..close();
      canvas.drawPath(
        blade,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Colors.white,
              const Color(0xFFB8C4D4),
              const Color(0xFF64748B),
            ],
          ).createShader(Rect.fromLTWH(-4, -h * 0.46, 8, h * 0.8)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(0, h * 0.33), width: 22, height: 5),
          const Radius.circular(2.5),
        ),
        _metal(Rect.fromCircle(center: Offset.zero, radius: 16), pal),
      );
      canvas.drawCircle(
        Offset(0, h * 0.42),
        4.4,
        _metal(Rect.fromCircle(center: Offset.zero, radius: 8), pal),
      );
      canvas.restore();
    }
    // Shield.
    final shield = Path()
      ..moveTo(c.dx - w * 0.27, h * 0.2)
      ..quadraticBezierTo(c.dx, h * 0.12, c.dx + w * 0.27, h * 0.2)
      ..lineTo(c.dx + w * 0.27, h * 0.52)
      ..quadraticBezierTo(c.dx + w * 0.26, h * 0.78, c.dx, h * 0.9)
      ..quadraticBezierTo(c.dx - w * 0.26, h * 0.78, c.dx - w * 0.27, h * 0.52)
      ..close();
    canvas.drawPath(
      shield,
      _metal(Rect.fromLTWH(0, 0, w, h), pal, vertical: true),
    );
    final inner = Path()
      ..moveTo(c.dx - w * 0.2, h * 0.25)
      ..quadraticBezierTo(c.dx, h * 0.18, c.dx + w * 0.2, h * 0.25)
      ..lineTo(c.dx + w * 0.2, h * 0.52)
      ..quadraticBezierTo(c.dx + w * 0.19, h * 0.72, c.dx, h * 0.82)
      ..quadraticBezierTo(c.dx - w * 0.19, h * 0.72, c.dx - w * 0.2, h * 0.52)
      ..close();
    canvas.drawPath(inner, _velvet(Rect.fromLTWH(0, 0, w, h), pal));
    _shineSweep(canvas, shield, Rect.fromLTWH(0, 0, w, h), t);
    // Helmet plume + emblem.
    _leaf(
      canvas,
      Offset(c.dx, h * 0.2),
      20,
      0.5 + math.sin(t * math.pi * 2) * 0.06,
      pal.accent,
      pal.dark,
      widthFactor: 0.34,
    );
    _sparkle(canvas, Offset(c.dx, h * 0.42), 15, pal.primary);
    _gem(canvas, Offset(c.dx, h * 0.42), 7, pal.accent, 0);
    _crown(canvas, Offset(c.dx, h * 0.68), 30, pal, t);
  }

  void _royalFigure(Canvas canvas, Size size, _Pal pal, {required bool queen}) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final bob = math.sin(t * math.pi * 2) * 2;
    // Descending light cone.
    final cone = Path()
      ..moveTo(cx - 10, h * 0.04)
      ..lineTo(cx + 10, h * 0.04)
      ..lineTo(cx + w * 0.42, h * 0.88)
      ..lineTo(cx - w * 0.42, h * 0.88)
      ..close();
    canvas.drawPath(
      cone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            pal.light.withValues(alpha: 0.4),
            pal.glow.withValues(alpha: 0.05),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    // Wings / cape.
    if (queen) {
      _wing(canvas, Offset(cx, h * 0.44 + bob), 30, -1, pal, t);
      _wing(canvas, Offset(cx, h * 0.44 + bob), 30, 1, pal, t);
    } else {
      for (final side in [-1.0, 1.0]) {
        final cape = Path()
          ..moveTo(cx + side * 8, h * 0.34 + bob)
          ..quadraticBezierTo(
            cx + side * w * 0.42,
            h * 0.44 + bob,
            cx + side * w * 0.36,
            h * 0.82 + bob,
          )
          ..quadraticBezierTo(
            cx + side * w * 0.16,
            h * 0.72 + bob,
            cx + side * 7,
            h * 0.78 + bob,
          )
          ..close();
        canvas.drawPath(
          cape,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [pal.accent, pal.deep],
            ).createShader(Rect.fromLTWH(0, 0, w, h)),
        );
      }
    }
    // Gown / suit body.
    final body = Path()
      ..moveTo(cx - 9, h * 0.36 + bob)
      ..quadraticBezierTo(cx, h * 0.32 + bob, cx + 9, h * 0.36 + bob)
      ..quadraticBezierTo(
        cx + (queen ? w * 0.3 : 13),
        h * 0.72 + bob,
        cx + (queen ? w * 0.34 : 12),
        h * 0.86 + bob,
      )
      ..quadraticBezierTo(
        cx,
        h * 0.92 + bob,
        cx - (queen ? w * 0.34 : 12),
        h * 0.86 + bob,
      )
      ..quadraticBezierTo(
        cx - (queen ? w * 0.3 : 13),
        h * 0.72 + bob,
        cx - 9,
        h * 0.36 + bob,
      )
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [pal.light, pal.primary, pal.secondary, pal.dark],
          stops: const [0, 0.35, 0.7, 1],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );
    _shineSweep(canvas, body, Rect.fromLTWH(0, 0, w, h), t);
    if (queen) {
      for (var i = 0; i < 5; i++) {
        _flower(
          canvas,
          Offset(cx + (i - 2) * 11, h * 0.8 + bob - (i.isEven ? 3 : 0)),
          5.4,
          pal,
          t * math.pi + i,
          petals: 5,
        );
      }
    } else {
      _sparkle(canvas, Offset(cx, h * 0.5 + bob), 12, Colors.white);
      _gem(canvas, Offset(cx, h * 0.5 + bob), 5.6, pal.accent, 0);
    }
    // Head + crown.
    canvas.drawCircle(
      Offset(cx, h * 0.27 + bob),
      10,
      Paint()..color = const Color(0xFFFFD9B3),
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(cx, h * 0.27 + bob), radius: 10),
      math.pi * 1.05,
      math.pi * 0.9,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.4
        ..strokeCap = StrokeCap.round
        ..color = queen ? const Color(0xFF5B3A1E) : const Color(0xFF2B2B2B),
    );
    _crown(canvas, Offset(cx, h * 0.2 + bob), 27, pal, t);
  }

  // ---- Special relation cards ---------------------------------------------
  void _relationCards(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.48);
    // Stacked back cards.
    for (final (angle, dx, alpha) in [(-0.16, -7.0, 0.55), (0.13, 7.0, 0.75)]) {
      canvas.save();
      canvas.translate(c.dx + dx, c.dy + 2);
      canvas.rotate(angle + math.sin(t * math.pi * 2 + dx) * 0.012);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: w * 0.58, height: h * 0.78),
        const Radius.circular(10),
      );
      canvas.drawRRect(rect, _metal(rect.outerRect, pal, vertical: true));
      canvas.drawRRect(
        rect.deflate(3.4),
        Paint()..color = pal.deep.withValues(alpha: alpha),
      );
      canvas.restore();
    }
    // Front card.
    final front = RRect.fromRectAndRadius(
      Rect.fromCenter(center: c, width: w * 0.6, height: h * 0.82),
      const Radius.circular(11),
    );
    canvas.drawRRect(
      front.inflate(2),
      Paint()
        ..color = pal.glow.withValues(alpha: 0.45 + 0.2 * _pulse(t))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawRRect(front, _metal(front.outerRect, pal, vertical: true));
    canvas.drawRRect(front.deflate(3.6), _velvet(front.outerRect, pal));
    canvas.drawRRect(
      front.deflate(7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.light.withValues(alpha: 0.7),
    );
    // Corner gems.
    for (final corner in [
      front.outerRect.topLeft + const Offset(9, 9),
      front.outerRect.topRight + const Offset(-9, 9),
      front.outerRect.bottomLeft + const Offset(9, -9),
      front.outerRect.bottomRight + const Offset(-9, -9),
    ]) {
      _gem(canvas, corner, 3.6, pal.accent, 0);
    }
    final emblemC = Offset(c.dx, c.dy - h * 0.1);
    switch (item.id) {
      case 'cp-love-card':
        // Interlocked rings + twin hearts.
        for (final side in [-1.0, 1.0]) {
          canvas.drawCircle(
            emblemC + Offset(side * 11, 8),
            12,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.4
              ..shader = SweepGradient(
                colors: [
                  pal.dark,
                  pal.primary,
                  pal.light,
                  pal.secondary,
                  pal.dark,
                ],
                transform: GradientRotation(t * math.pi * 2),
              ).createShader(Rect.fromCircle(center: emblemC, radius: 24)),
          );
          _gem(
            canvas,
            emblemC + Offset(side * 11, -5),
            4.4,
            side < 0 ? const Color(0xFFFF5D8F) : const Color(0xFF38BDF8),
            0,
          );
        }
        _heart(canvas, emblemC + const Offset(0, -14), 12, pal, outline: true);
        break;
      case 'cp-separation-card':
        _brokenHeart(canvas, emblemC, 17, pal);
        break;
      case 'brother-relation':
        _handshake(canvas, emblemC, pal);
        break;
      case 'brother-separation':
        _separatedPair(canvas, emblemC, pal);
        break;
      default:
        _heart(canvas, emblemC, 15, pal, outline: true);
    }
    _shineSweep(canvas, Path()..addRRect(front), front.outerRect, t);
    // Ribbon banner with the relation name.
    final bannerY = c.dy + h * 0.3;
    for (final side in [-1.0, 1.0]) {
      final tail = Path()
        ..moveTo(c.dx + side * w * 0.26, bannerY - 7)
        ..lineTo(c.dx + side * w * 0.38, bannerY - 4)
        ..lineTo(c.dx + side * w * 0.34, bannerY + 3)
        ..lineTo(c.dx + side * w * 0.38, bannerY + 9)
        ..lineTo(c.dx + side * w * 0.26, bannerY + 8)
        ..close();
      canvas.drawPath(tail, Paint()..color = pal.dark);
    }
    final banner = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(c.dx, bannerY),
        width: w * 0.56,
        height: 17,
      ),
      const Radius.circular(5),
    );
    canvas.drawRRect(banner, _metal(banner.outerRect, pal));
    final label = switch (item.id) {
      'cp-love-card' => 'CP LOVE',
      'cp-separation-card' => 'SEPARATION',
      'brother-relation' => 'BROTHER',
      'brother-separation' => 'SEPARATION',
      _ => 'SPECIAL',
    };
    _text(canvas, label, Offset(c.dx, bannerY), 9.5, pal.deep, spacing: 1.2);
  }

  void _brokenHeart(Canvas canvas, Offset c, double r, _Pal pal) {
    final drift = 2.4 + math.sin(t * math.pi * 2) * 1.1;
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(side * drift, side * drift * 0.35);
      canvas.rotate(side * 0.1);
      canvas.clipRect(
        Rect.fromLTWH(
          side < 0 ? c.dx - r * 2 : c.dx,
          c.dy - r * 2,
          r * 2,
          r * 4,
        ),
      );
      _heart(
        canvas,
        c,
        r,
        pal,
        color: side < 0 ? const Color(0xFFFF5D8F) : pal.primary,
        outline: true,
      );
      canvas.restore();
    }
    // Crack spark + falling shard.
    _sparkle(canvas, c + const Offset(0, -4), 7, Colors.white);
    _gem(
      canvas,
      c + Offset(3, r * 1.15 + math.sin(t * math.pi * 2) * 2),
      4,
      pal.primary,
      0.5,
    );
  }

  void _handshake(Canvas canvas, Offset c, _Pal pal) {
    // Sleeves from both sides.
    for (final side in [-1.0, 1.0]) {
      final sleeve = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: c + Offset(side * 24, -8),
          width: 24,
          height: 15,
        ),
        const Radius.circular(4),
      );
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(side * 0.32);
      canvas.translate(-c.dx, -c.dy);
      canvas.drawRRect(
        sleeve,
        Paint()..color = side < 0 ? pal.secondary : pal.primary,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c + Offset(side * 13.5, -8),
            width: 6,
            height: 16,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white,
      );
      canvas.restore();
    }
    // Clasped hands: overlapping rounded forms + finger lines.
    final bob = math.sin(t * math.pi * 4) * 1.4;
    final clasp = Offset(c.dx, c.dy + 3 + bob);
    canvas.drawOval(
      Rect.fromCenter(center: clasp, width: 34, height: 24),
      Paint()
        ..shader = LinearGradient(
          colors: [const Color(0xFFFFD9B3), const Color(0xFFE8A87C)],
        ).createShader(Rect.fromCircle(center: clasp, radius: 18)),
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawArc(
        Rect.fromCenter(
          center: clasp + Offset(-9 + i * 6.0, 4),
          width: 9,
          height: 15,
        ),
        0.3,
        math.pi - 0.6,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFB97A4E),
      );
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: clasp + const Offset(0, -7),
        width: 26,
        height: 12,
      ),
      Paint()..color = const Color(0xFFFFD9B3),
    );
    _heart(canvas, c + const Offset(0, -24), 7.5, pal, outline: true);
    _sparkle(canvas, clasp + const Offset(15, -9), 5.5, pal.light);
  }

  void _separatedPair(Canvas canvas, Offset c, _Pal pal) {
    final drift = 3 + math.sin(t * math.pi * 2) * 1.2;
    for (final side in [-1.0, 1.0]) {
      final p = c + Offset(side * (17 + drift), 0);
      canvas.drawCircle(
        p + const Offset(0, -11),
        7.5,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: [pal.light, pal.primary],
          ).createShader(Rect.fromCircle(center: p, radius: 16)),
      );
      final shoulders = Path()
        ..moveTo(p.dx - 11, p.dy + 16)
        ..quadraticBezierTo(p.dx - 10, p.dy + 1, p.dx, p.dy)
        ..quadraticBezierTo(p.dx + 10, p.dy + 1, p.dx + 11, p.dy + 16)
        ..close();
      canvas.drawPath(shoulders, Paint()..color = pal.primary);
    }
    // Dashed broken link between them.
    for (var i = 0; i < 3; i++) {
      final x = c.dx - 9 + i * 9.0;
      canvas.drawLine(
        Offset(x, c.dy - 4),
        Offset(x + 5, c.dy - 4),
        Paint()
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round
          ..color = pal.light.withValues(alpha: 0.55),
      );
    }
    _brokenHeart(canvas, c + const Offset(0, -26), 8.5, pal);
  }

  // ---- Unique ID badge ------------------------------------------------------
  void _idBadge(Canvas canvas, Size size, _Pal pal) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h * 0.46);
    // Ribbon tails.
    for (final side in [-1.0, 1.0]) {
      final tail = Path()
        ..moveTo(c.dx + side * 10, c.dy + h * 0.2)
        ..lineTo(c.dx + side * w * 0.34, c.dy + h * 0.3)
        ..lineTo(c.dx + side * w * 0.27, c.dy + h * 0.44)
        ..lineTo(c.dx + side * w * 0.15, c.dy + h * 0.38)
        ..lineTo(c.dx + side * 6, c.dy + h * 0.42)
        ..close();
      canvas.drawPath(
        tail,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [pal.secondary, pal.deep],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    }
    // Shield plaque.
    final shield = Path()
      ..moveTo(c.dx - w * 0.34, h * 0.16)
      ..quadraticBezierTo(c.dx, h * 0.07, c.dx + w * 0.34, h * 0.16)
      ..lineTo(c.dx + w * 0.34, h * 0.5)
      ..quadraticBezierTo(c.dx + w * 0.33, h * 0.76, c.dx, h * 0.88)
      ..quadraticBezierTo(c.dx - w * 0.33, h * 0.76, c.dx - w * 0.34, h * 0.5)
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..color = pal.glow.withValues(alpha: 0.5 + 0.2 * _pulse(t))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawPath(
      shield,
      _metal(Rect.fromLTWH(0, 0, w, h), pal, vertical: true),
    );
    final inner = Path()
      ..moveTo(c.dx - w * 0.27, h * 0.2)
      ..quadraticBezierTo(c.dx, h * 0.13, c.dx + w * 0.27, h * 0.2)
      ..lineTo(c.dx + w * 0.27, h * 0.5)
      ..quadraticBezierTo(c.dx + w * 0.26, h * 0.71, c.dx, h * 0.81)
      ..quadraticBezierTo(c.dx - w * 0.26, h * 0.71, c.dx - w * 0.27, h * 0.5)
      ..close();
    canvas.drawPath(inner, _velvet(Rect.fromLTWH(0, 0, w, h), pal));
    canvas.drawPath(
      inner,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.light.withValues(alpha: 0.75),
    );
    // Laurel sides inside the shield.
    _laurel(canvas, Offset(c.dx, h * 0.52), w * 0.27, pal, t);
    // Crown / star crest + label + big digits.
    if (item.id.startsWith('star')) {
      _sparkle(canvas, Offset(c.dx, h * 0.26), 11, pal.primary);
      _gem(canvas, Offset(c.dx, h * 0.26), 5, pal.accent, 0);
    } else {
      _crown(canvas, Offset(c.dx, h * 0.31), 30, pal, t);
    }
    final label = item.name.split(' ').first.toUpperCase();
    _text(canvas, label, Offset(c.dx, h * 0.42), 10, pal.light, spacing: 2.4);
    final digits = RegExp(r'\d+').firstMatch(item.id)?.group(0) ?? 'ID';
    _text(
      canvas,
      digits,
      Offset(c.dx, h * 0.58),
      21,
      Colors.white,
      weight: FontWeight.w900,
      spacing: 2,
    );
    _text(
      canvas,
      'UNIQUE ID',
      Offset(c.dx, h * 0.72),
      7.5,
      pal.light.withValues(alpha: 0.85),
      spacing: 2,
    );
    _shineSweep(canvas, shield, Rect.fromLTWH(0, 0, w, h), t);
    for (final side in [-1.0, 1.0]) {
      _gem(canvas, Offset(c.dx + side * w * 0.3, h * 0.2), 4, pal.accent, 0);
    }
  }

  @override
  bool shouldRepaint(_PreviewPainter old) =>
      old.t != t ||
      old.item.id != item.id ||
      old.item.category != item.category;
}
