import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/economy_catalog.dart';
import '../models/store_item.dart';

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
    final outer = size * 1.34;
    return SizedBox(
      width: outer,
      height: outer,
      child: _AnimatedDecoration(
        duration: const Duration(seconds: 7),
        animate: animate,
        builder: (_, t) => Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _FramePainter(style: style, t: t),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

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
        duration: const Duration(seconds: 5),
        animate: animate,
        builder: (_, t) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _SeatPainter(style: style, t: t, speaking: speaking),
              ),
            ),
            Padding(padding: const EdgeInsets.only(bottom: 5), child: child),
          ],
        ),
      ),
    );
  }
}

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
        duration: const Duration(milliseconds: 1400),
        animate: animate,
        builder: (_, t) => CustomPaint(
          painter: _MicWavePainter(style: style, t: t, speaking: speaking),
        ),
      ),
    );
  }
}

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
      default:
        return Icon(item.icon, size: 54, color: Colors.white);
    }
  }
}

class _FramePainter extends CustomPainter {
  final DecorationStyle style;
  final double t;
  const _FramePainter({required this.style, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide * 0.385;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final colors = style.colors;
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.075
      ..color = colors.last.withValues(alpha: 0.34)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawCircle(center, radius, glow);

    final sweep = SweepGradient(
      startAngle: t * math.pi * 2,
      endAngle: t * math.pi * 2 + math.pi * 2,
      colors: [
        colors.first,
        Colors.white,
        colors.last,
        colors.first.withValues(alpha: 0.75),
        colors.first,
      ],
      stops: const [0, 0.22, 0.5, 0.78, 1],
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.4, size.shortestSide * 0.045)
      ..shader = sweep.createShader(rect);
    canvas.drawCircle(center, radius, ring);
    final inner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = Colors.white.withValues(alpha: 0.85);
    canvas.drawCircle(center, radius - size.shortestSide * 0.035, inner);

    _richScene(canvas, size, center, radius);
    for (var i = 0; i < 16; i++) {
      final angle = i * math.pi / 8 + t * math.pi * 0.35;
      final p = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      final gem = Paint()
        ..color = i.isEven ? Colors.white : colors.first
        ..style = PaintingStyle.fill;
      canvas.drawCircle(p, i % 3 == 0 ? 2.2 : 1.35, gem);
    }
    _motif(canvas, size, center, radius);
  }

  void _richScene(Canvas canvas, Size size, Offset center, double radius) {
    final colors = style.colors;
    // Moving glow comet around the ring.
    for (var trail = 0; trail < 3; trail++) {
      final start = (t * 2 - trail * 0.07) * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius + 2),
        start,
        1.15 - trail * 0.22,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 5.5 - trail * 1.4
          ..color = (trail == 0 ? Colors.white : colors.first).withValues(
            alpha: 0.75 - trail * 0.2,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    // Orbiting sparkles.
    for (var i = 0; i < 10; i++) {
      final angle = t * math.pi * 2 + i * math.pi / 5;
      final rr = radius + 5 + math.sin(t * math.pi * 4 + i * 1.7) * 2.5;
      final pos = center + Offset(math.cos(angle), math.sin(angle)) * rr;
      final tw = 0.55 + 0.45 * math.sin(t * math.pi * 6 + i * 2.1);
      _star(
        canvas,
        pos,
        2.2 + tw * 2.4,
        (i.isEven ? Colors.white : colors.first).withValues(
          alpha: 0.45 + tw * 0.55,
        ),
      );
    }
    final floral =
        style.motif == DecorationMotif.rose ||
        style.motif == DecorationMotif.cherry;
    if (floral) {
      _fallingPetals(canvas, Offset.zero & size, t, colors);
      for (var i = 0; i < 6; i++) {
        final angle = i * math.pi / 3 + math.sin(t * math.pi * 2 + i) * 0.08;
        final pos =
            center + Offset(math.cos(angle), math.sin(angle)) * (radius + 4);
        _flower(
          canvas,
          pos,
          size.shortestSide * 0.075,
          colors,
          t * math.pi * 0.6 + i,
        );
      }
    }
    // Butterfly theme is reserved for the cherry frame so every frame
    // keeps its own identity: glow, flowers, royal, shine, moon, butterfly.
    if (style.motif != DecorationMotif.cherry) return;
    for (var b = 0; b < 2; b++) {
      final phase = (t + b * 0.5) % 1;
      final angle = phase * math.pi * 2;
      final pos =
          center +
          Offset(
            math.cos(angle) * (radius + 7),
            math.sin(angle) * (radius * 0.92 + 5) - 3,
          );
      final heading = math.atan2(
        math.cos(angle) * (radius * 0.92 + 5),
        -math.sin(angle) * (radius + 7),
      );
      _butterfly(
        canvas,
        pos,
        size.shortestSide * (b == 0 ? 0.16 : 0.12),
        colors,
        t,
        b * 0.37,
        heading + math.pi / 2,
      );
    }
  }

  void _motif(Canvas canvas, Size size, Offset center, double radius) {
    final colors = style.colors;
    final top = Offset(center.dx, center.dy - radius);
    switch (style.motif) {
      case DecorationMotif.crown:
      case DecorationMotif.wings:
        if (style.motif == DecorationMotif.wings) {
          _wings(canvas, center, radius, colors);
        }
        _crown(
          canvas,
          top + const Offset(0, -3),
          size.shortestSide * 0.24,
          colors,
        );
        break;
      case DecorationMotif.rose:
      case DecorationMotif.cherry:
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4 + math.sin(t * math.pi * 2 + i) * 0.05;
          final p =
              center + Offset(math.cos(angle), math.sin(angle)) * (radius + 3);
          _petal(canvas, p, angle, size.shortestSide * 0.085, colors);
        }
        if (style.motif == DecorationMotif.cherry) {
          _heart(
            canvas,
            Offset(center.dx, center.dy - radius - 4),
            size.shortestSide * 0.09,
            const Color(0xFFFF4D7E),
          );
          _cherries(
            canvas,
            Offset(center.dx + radius * 0.72, center.dy - radius * 0.78),
            size.shortestSide * 0.11,
          );
        }
        break;
      case DecorationMotif.star:
        for (var i = 0; i < 7; i++) {
          final angle = i * math.pi * 2 / 7 + t * math.pi * 0.5;
          final p =
              center + Offset(math.cos(angle), math.sin(angle)) * (radius + 4);
          _star(
            canvas,
            p,
            i == 0 ? 7 : 4.5,
            i.isEven ? const Color(0xFFFFD54F) : colors.first,
          );
        }
        break;
      case DecorationMotif.moon:
        _moon(canvas, top + Offset(radius * 0.55, 2), size.shortestSide * 0.13);
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4 - t * math.pi * 0.3;
          final p =
              center + Offset(math.cos(angle), math.sin(angle)) * (radius + 3);
          _star(canvas, p, 3.4, Colors.white.withValues(alpha: 0.9));
        }
        break;
      default:
        _sparkles(canvas, center, radius, colors);
    }
  }

  void _crown(Canvas canvas, Offset base, double width, List<Color> colors) {
    final h = width * 0.62;
    final path = Path()
      ..moveTo(base.dx - width / 2, base.dy)
      ..lineTo(base.dx - width / 2, base.dy - h * 0.72)
      ..lineTo(base.dx - width * 0.22, base.dy - h * 0.34)
      ..lineTo(base.dx, base.dy - h)
      ..lineTo(base.dx + width * 0.22, base.dy - h * 0.34)
      ..lineTo(base.dx + width / 2, base.dy - h * 0.72)
      ..lineTo(base.dx + width / 2, base.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: colors,
        ).createShader(Rect.fromCenter(center: base, width: width, height: h)),
    );
    canvas.drawCircle(
      Offset(base.dx, base.dy - h * 0.32),
      width * 0.09,
      Paint()..color = Colors.white,
    );
  }

  void _wings(Canvas canvas, Offset center, double radius, List<Color> colors) {
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final flap = math.sin(t * math.pi * 4) * radius * 0.07;
        final y = center.dy - radius * 0.18 + i * radius * 0.24 + flap;
        final path = Path()
          ..moveTo(center.dx + side * radius * 0.82, y)
          ..quadraticBezierTo(
            center.dx + side * radius * 1.28,
            y - radius * (0.34 - i * 0.06),
            center.dx + side * radius * 1.34,
            y + radius * 0.08,
          )
          ..quadraticBezierTo(
            center.dx + side * radius * 1.05,
            y + radius * 0.16,
            center.dx + side * radius * 0.82,
            y + radius * 0.12,
          )
          ..close();
        canvas.drawPath(
          path,
          Paint()..color = colors[i % colors.length].withValues(alpha: 0.88),
        );
      }
    }
  }

  void _petal(
    Canvas canvas,
    Offset p,
    double angle,
    double size,
    List<Color> colors,
  ) {
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(angle + math.pi / 2);
    final path = Path()
      ..moveTo(0, -size)
      ..quadraticBezierTo(size * 0.75, -size * 0.25, 0, size)
      ..quadraticBezierTo(-size * 0.75, -size * 0.25, 0, -size)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(colors: colors).createShader(
          Rect.fromCenter(center: Offset.zero, width: size, height: size * 2),
        ),
    );
    canvas.restore();
  }

  void _cherries(Canvas canvas, Offset p, double r) {
    final stem = Paint()
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      p + Offset(-r * 0.5, r * 0.5),
      p + Offset(r * 0.35, -r),
      stem,
    );
    canvas.drawLine(
      p + Offset(r * 0.65, r * 0.75),
      p + Offset(r * 0.35, -r),
      stem,
    );
    canvas.drawCircle(
      p + Offset(-r * 0.55, r * 0.65),
      r * 0.62,
      Paint()..color = const Color(0xFFD42B2B),
    );
    canvas.drawCircle(
      p + Offset(r * 0.7, r * 0.9),
      r * 0.55,
      Paint()..color = const Color(0xFFFF3355),
    );
    canvas.drawCircle(
      p + Offset(-r * 0.75, r * 0.42),
      r * 0.16,
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  void _moon(Canvas canvas, Offset p, double r) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: p, radius: r))
      ..addOval(
        Rect.fromCircle(
          center: p + Offset(r * 0.48, -r * 0.22),
          radius: r * 0.86,
        ),
      );
    canvas.drawPath(path, Paint()..color = const Color(0xFFFFE082));
  }

  void _sparkles(
    Canvas canvas,
    Offset center,
    double radius,
    List<Color> colors,
  ) {
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3 + t * math.pi;
      final p =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius + 3);
      _star(canvas, p, 4, colors.first);
    }
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.style != style;
}

class _SeatPainter extends CustomPainter {
  final DecorationStyle style;
  final double t;
  final bool speaking;
  const _SeatPainter({
    required this.style,
    required this.t,
    required this.speaking,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final colors = style.colors;
    final center = Offset(size.width / 2, size.height * 0.46);
    final pulse = speaking ? 1 + math.sin(t * math.pi * 4) * 0.035 : 1.0;
    final platform = Rect.fromCenter(
      center: Offset(center.dx, size.height * 0.88),
      width: size.width * 0.92 * pulse,
      height: size.height * 0.22,
    );
    canvas.drawOval(
      platform.inflate(3),
      Paint()
        ..color = colors.last.withValues(alpha: speaking ? 0.42 : 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawOval(
      platform,
      Paint()..shader = LinearGradient(colors: colors).createShader(platform),
    );
    canvas.drawOval(
      platform.deflate(3),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.8),
    );

    switch (style.motif) {
      case DecorationMotif.throne:
        _throneBack(canvas, size, colors);
        break;
      case DecorationMotif.ocean:
        _waves(canvas, size, colors);
        break;
      case DecorationMotif.flower:
        _flowers(canvas, size, colors);
        break;
      default:
        _rays(canvas, center, size, colors);
    }
    _seatScene(canvas, size, colors);
    for (var i = 0; i < 9; i++) {
      final phase = (t + i / 9) % 1;
      final x = size.width * (0.08 + i * 0.105);
      final y = size.height * (0.82 - phase * 0.62);
      _star(
        canvas,
        Offset(x, y),
        2.6 + phase * 1.6,
        Colors.white.withValues(alpha: (1 - phase) * 0.9),
      );
    }
  }

  void _seatScene(Canvas canvas, Size size, List<Color> colors) {
    // Moving glow arc around platform.
    final platform = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.88),
      width: size.width * 0.98,
      height: size.height * 0.26,
    );
    canvas.drawArc(
      platform,
      t * math.pi * 2,
      2.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3.4
        ..color = Colors.white.withValues(alpha: 0.85)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    if (style.motif == DecorationMotif.flower) {
      _fallingPetals(canvas, Offset.zero & size, t, colors);
    }
    // Butterflies only on the flower seat; other seats keep their theme.
    if (style.motif != DecorationMotif.flower) {
      _seatArch(canvas, size, colors);
      return;
    }
    for (var b = 0; b < 2; b++) {
      final phase = (t * 0.9 + b * 0.5) % 1;
      final angle = phase * math.pi * 2;
      final pos = Offset(
        size.width / 2 + math.cos(angle) * size.width * 0.44,
        size.height * 0.42 + math.sin(angle) * size.height * 0.34,
      );
      _butterfly(
        canvas,
        pos,
        11 - b * 2.5,
        colors,
        t,
        b * 0.41,
        angle + math.pi / 2,
      );
    }
    _seatArch(canvas, size, colors);
  }

  void _seatArch(Canvas canvas, Size size, List<Color> colors) {
    for (var i = 0; i < 7; i++) {
      final angle = math.pi * (0.08 + i * 0.14);
      final pos = Offset(
        size.width / 2 + math.cos(angle) * size.width * 0.46,
        size.height * 0.55 - math.sin(angle) * size.height * 0.48,
      );
      if (style.motif == DecorationMotif.flower ||
          style.motif == DecorationMotif.throne) {
        _flower(canvas, pos, 5.2, colors, t * math.pi + i);
      } else {
        _star(
          canvas,
          pos,
          3.4,
          (i.isEven ? Colors.white : colors.first).withValues(alpha: 0.9),
        );
      }
    }
  }

  void _rays(Canvas canvas, Offset center, Size size, List<Color> colors) {
    for (var i = 0; i < 9; i++) {
      final angle = math.pi * (0.08 + i * 0.105);
      final inner = center + Offset(math.cos(angle), -math.sin(angle)) * 20;
      final outer =
          center +
          Offset(math.cos(angle), -math.sin(angle)) *
              (25 + math.sin(t * math.pi * 2 + i) * 2);
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = colors.first.withValues(alpha: 0.75)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _throneBack(Canvas canvas, Size size, List<Color> colors) {
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.86)
      ..lineTo(size.width * 0.12, size.height * 0.28)
      ..lineTo(size.width * 0.28, size.height * 0.46)
      ..lineTo(size.width * 0.5, size.height * 0.08)
      ..lineTo(size.width * 0.72, size.height * 0.46)
      ..lineTo(size.width * 0.88, size.height * 0.28)
      ..lineTo(size.width * 0.92, size.height * 0.86)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Offset.zero & size)
        ..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height * 0.2),
      3.2,
      Paint()..color = const Color(0xFFFFD54F),
    );
  }

  void _waves(Canvas canvas, Size size, List<Color> colors) {
    for (var row = 0; row < 3; row++) {
      final path = Path();
      final baseY = size.height * (0.68 + row * 0.1);
      for (var x = 0.0; x <= size.width; x += 4) {
        final y = baseY + math.sin(x / 7 + t * math.pi * 2 + row) * 2.4;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..color = colors[row % colors.length].withValues(alpha: 0.85),
      );
    }
    for (var i = 0; i < 5; i++) {
      final phase = (t * 0.7 + i / 5) % 1;
      canvas.drawCircle(
        Offset(
          size.width * (0.18 + i * 0.16),
          size.height * (0.72 - phase * 0.45),
        ),
        1.6 + phase * 1.8,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = Colors.white.withValues(alpha: 0.75),
      );
    }
  }

  void _flowers(Canvas canvas, Size size, List<Color> colors) {
    for (var i = 0; i < 7; i++) {
      final angle = math.pi * (0.12 + i * 0.126);
      final p = Offset(
        size.width / 2 + math.cos(angle) * size.width * 0.43,
        size.height * 0.52 - math.sin(angle) * size.height * 0.42,
      );
      for (var petal = 0; petal < 5; petal++) {
        final a = petal * math.pi * 2 / 5 + t * math.pi * 0.4;
        canvas.drawCircle(
          p + Offset(math.cos(a), math.sin(a)) * 3,
          3,
          Paint()..color = colors[petal % colors.length].withValues(alpha: 0.9),
        );
      }
      canvas.drawCircle(p, 2, Paint()..color = const Color(0xFFFFE082));
    }
  }

  @override
  bool shouldRepaint(_SeatPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.style != style ||
      oldDelegate.speaking != speaking;
}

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
    const bars = 9;
    final barWidth = size.width / (bars * 1.7);
    for (var i = 0; i < bars; i++) {
      final centerFactor = 1 - (i - bars ~/ 2).abs() / bars;
      final wave = speaking
          ? 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + i * 0.85))
          : 0.28 + 0.12 * math.sin(t * math.pi * 2 + i);
      final height = math.max(3.0, size.height * centerFactor * wave);
      final x = size.width * (i + 0.5) / bars;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x, size.height / 2),
          width: barWidth,
          height: height,
        ),
        const Radius.circular(99),
      );
      final color = switch (style.motif) {
        DecorationMotif.rainbow => HSVColor.fromAHSV(
          1,
          (i * 40 + t * 120) % 360,
          0.75,
          1,
        ).toColor(),
        DecorationMotif.fire => Color.lerp(
          const Color(0xFFFFD54F),
          const Color(0xFFD42B2B),
          i / (bars - 1),
        )!,
        DecorationMotif.ice => Color.lerp(
          Colors.white,
          style.colors.last,
          i / (bars - 1),
        )!,
        _ => Color.lerp(style.colors.first, style.colors.last, i / (bars - 1))!,
      };
      canvas.drawRRect(rect, Paint()..color = color);
      if (style.motif == DecorationMotif.fire && speaking && i.isEven) {
        _flame(canvas, Offset(x, size.height / 2 - height / 2), barWidth * 1.5);
      }
      if (style.motif == DecorationMotif.ice && i % 3 == 0) {
        _star(canvas, Offset(x, 3), 3, Colors.white);
      }
      if (style.motif == DecorationMotif.goldWave && i % 4 == 0) {
        _star(canvas, Offset(x, size.height - 3), 3.2, const Color(0xFFFFE082));
      }
    }
    // Floating beauty above the equalizer.
    if (speaking) {
      for (var i = 0; i < 5; i++) {
        final phase = (t + i / 5) % 1;
        final pos = Offset(
          size.width * (0.12 + i * 0.19),
          size.height * (0.9 - phase * 0.85),
        );
        final alpha = (1 - phase) * 0.95;
        switch (style.motif) {
          case DecorationMotif.rainbow:
            if (i == 2) {
              _butterfly(canvas, pos, 10, style.colors, t, 0.2, -0.4);
            } else {
              _flower(canvas, pos, 4.2, style.colors, t * math.pi * 2 + i);
            }
            break;
          case DecorationMotif.goldWave:
            _musicNote(
              canvas,
              pos,
              5.5,
              const Color(0xFFFFD54F).withValues(alpha: alpha),
            );
            break;
          case DecorationMotif.ice:
            _star(canvas, pos, 3.6, Colors.white.withValues(alpha: alpha));
            break;
          case DecorationMotif.fire:
            _star(
              canvas,
              pos,
              3.2,
              const Color(0xFFFFB74D).withValues(alpha: alpha),
            );
            break;
          default:
            _star(
              canvas,
              pos,
              3.2,
              style.colors.first.withValues(alpha: alpha),
            );
        }
      }
    }
  }

  void _flame(Canvas canvas, Offset tip, double width) {
    final path = Path()
      ..moveTo(tip.dx, tip.dy - width * 1.4)
      ..quadraticBezierTo(
        tip.dx + width,
        tip.dy - width * 0.4,
        tip.dx,
        tip.dy + width * 0.35,
      )
      ..quadraticBezierTo(
        tip.dx - width,
        tip.dy - width * 0.4,
        tip.dx,
        tip.dy - width * 1.4,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0xFFFF8A3D));
  }

  @override
  bool shouldRepaint(_MicWavePainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.style != style ||
      oldDelegate.speaking != speaking;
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
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.shortestSide * 0.48;
    for (var i = 0; i < 3; i++) {
      final phase = speaking ? (t + i / 3) % 1 : 0.35 + i * 0.22;
      final radius = maxRadius * (0.48 + phase * 0.52);
      final color = style.motif == DecorationMotif.rainbow
          ? HSVColor.fromAHSV(1, (i * 110 + t * 180) % 360, 0.75, 1).toColor()
          : style.colors[i % style.colors.length];
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = speaking ? 2.2 : 1.2
          ..color = color.withValues(
            alpha: speaking ? (1 - phase) * 0.75 : 0.22,
          ),
      );
    }
    if (speaking) {
      for (var i = 0; i < 8; i++) {
        final angle = t * math.pi * 2 + i * math.pi / 4;
        final pos =
            center +
            Offset(math.cos(angle), math.sin(angle)) * maxRadius * 0.92;
        _star(
          canvas,
          pos,
          3,
          (i.isEven ? Colors.white : style.colors.first).withValues(alpha: 0.9),
        );
      }
      if (style.motif != DecorationMotif.rainbow) return;
      final bAngle = (t * 1.4) * math.pi * 2;
      _butterfly(
        canvas,
        center + Offset(math.cos(bAngle), math.sin(bAngle)) * maxRadius * 0.82,
        9,
        style.colors,
        t,
        0.15,
        bAngle + math.pi / 2,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.style != style ||
      oldDelegate.speaking != speaking;
}

void _butterfly(
  Canvas canvas,
  Offset center,
  double size,
  List<Color> colors,
  double t,
  double phase,
  double heading,
) {
  final flap = 0.25 + 0.75 * math.sin((t * 3 + phase) * math.pi * 2).abs();
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(heading);
  // Glow
  canvas.drawCircle(
    Offset.zero,
    size * 0.72,
    Paint()
      ..color = colors.first.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  for (final side in [-1.0, 1.0]) {
    // Upper wing
    canvas.save();
    canvas.scale(side * flap, 1);
    final upper = Path()
      ..moveTo(0, -size * 0.08)
      ..quadraticBezierTo(size * 0.95, -size * 0.95, size * 1.05, -size * 0.18)
      ..quadraticBezierTo(size * 0.62, size * 0.22, 0, size * 0.12)
      ..close();
    canvas.drawPath(
      upper,
      Paint()
        ..shader = LinearGradient(
          colors: colors,
        ).createShader(Rect.fromLTWH(0, -size, size * 1.1, size * 1.2)),
    );
    // Lower wing
    final lower = Path()
      ..moveTo(0, size * 0.1)
      ..quadraticBezierTo(size * 0.78, size * 0.18, size * 0.72, size * 0.78)
      ..quadraticBezierTo(size * 0.3, size * 0.92, 0, size * 0.42)
      ..close();
    canvas.drawPath(
      lower,
      Paint()..color = colors.last.withValues(alpha: 0.92),
    );
    canvas.drawCircle(
      Offset(size * 0.58, -size * 0.38),
      size * 0.13,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.restore();
  }
  // Body + antennae
  canvas.drawOval(
    Rect.fromCenter(
      center: Offset.zero,
      width: size * 0.22,
      height: size * 0.95,
    ),
    Paint()..color = const Color(0xFF3A2A4A),
  );
  final antenna = Paint()
    ..color = const Color(0xFF3A2A4A)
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
  canvas.drawCircle(
    Offset(-size * 0.36, -size * 0.8),
    size * 0.09,
    Paint()..color = colors.first,
  );
  canvas.drawCircle(
    Offset(size * 0.36, -size * 0.8),
    size * 0.09,
    Paint()..color = colors.first,
  );
  canvas.restore();
}

void _flower(
  Canvas canvas,
  Offset center,
  double r,
  List<Color> colors,
  double rotation,
) {
  for (var i = 0; i < 6; i++) {
    final angle = rotation + i * math.pi / 3;
    final pos = center + Offset(math.cos(angle), math.sin(angle)) * r * 0.72;
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle + math.pi / 2);
    final petal = Path()
      ..moveTo(0, -r * 0.72)
      ..quadraticBezierTo(r * 0.55, -r * 0.15, 0, r * 0.72)
      ..quadraticBezierTo(-r * 0.55, -r * 0.15, 0, -r * 0.72)
      ..close();
    canvas.drawPath(
      petal,
      Paint()
        ..shader = LinearGradient(colors: colors).createShader(
          Rect.fromCenter(center: Offset.zero, width: r, height: r * 1.5),
        ),
    );
    canvas.restore();
  }
  canvas.drawCircle(center, r * 0.34, Paint()..color = const Color(0xFFFFE082));
  canvas.drawCircle(center, r * 0.16, Paint()..color = const Color(0xFFFFB300));
}

void _fallingPetals(Canvas canvas, Rect bounds, double t, List<Color> colors) {
  for (var i = 0; i < 9; i++) {
    final phase = (t * 0.55 + i / 9) % 1;
    final x =
        bounds.left +
        bounds.width * (0.08 + (i * 0.37) % 0.84) +
        math.sin((t * 2 + i) * math.pi * 2) * 4;
    final y = bounds.top + bounds.height * phase;
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(t * math.pi * 2 + i * 1.3);
    final r = 3.2 + (i % 3);
    final petal = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(r * 0.8, 0, 0, r)
      ..quadraticBezierTo(-r * 0.8, 0, 0, -r)
      ..close();
    canvas.drawPath(
      petal,
      Paint()
        ..color = colors[i % colors.length].withValues(
          alpha: 0.35 + 0.45 * math.sin(phase * math.pi),
        ),
    );
    canvas.restore();
  }
}

void _musicNote(Canvas canvas, Offset pos, double size, Color color) {
  canvas.drawCircle(
    pos + Offset(-size * 0.3, size * 0.55),
    size * 0.42,
    Paint()..color = color,
  );
  canvas.drawRect(
    Rect.fromLTWH(
      pos.dx + size * 0.02,
      pos.dy - size * 0.85,
      size * 0.18,
      size * 1.4,
    ),
    Paint()..color = color,
  );
  final flag = Path()
    ..moveTo(pos.dx + size * 0.2, pos.dy - size * 0.85)
    ..quadraticBezierTo(
      pos.dx + size * 0.95,
      pos.dy - size * 0.55,
      pos.dx + size * 0.2,
      pos.dy - size * 0.05,
    )
    ..close();
  canvas.drawPath(flag, Paint()..color = color);
}

void _heart(Canvas canvas, Offset center, double r, Color color) {
  final path = Path()
    ..moveTo(center.dx, center.dy + r * 0.95)
    ..cubicTo(
      center.dx - r * 1.7,
      center.dy - r * 0.15,
      center.dx - r * 0.85,
      center.dy - r * 1.35,
      center.dx,
      center.dy - r * 0.45,
    )
    ..cubicTo(
      center.dx + r * 0.85,
      center.dy - r * 1.35,
      center.dx + r * 1.7,
      center.dy - r * 0.15,
      center.dx,
      center.dy + r * 0.95,
    )
    ..close();
  canvas.drawPath(
    path,
    Paint()
      ..color = color.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
  );
  canvas.drawPath(path, Paint()..color = color);
  canvas.drawCircle(
    center + Offset(-r * 0.42, -r * 0.42),
    r * 0.2,
    Paint()..color = Colors.white.withValues(alpha: 0.85),
  );
}

void _star(Canvas canvas, Offset center, double radius, Color color) {
  final path = Path();
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4 - math.pi / 2;
    final r = i.isEven ? radius : radius * 0.38;
    final p = center + Offset(math.cos(angle), math.sin(angle)) * r;
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  canvas.drawPath(path, Paint()..color = color);
}
