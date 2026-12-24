import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Blink/glow for tags + ID badges (profile, Me, chat): opacity
/// breathing, tiny scale pulse and a soft golden halo behind the
/// artwork. Seed staggers neighbours so a row of tags shimmers
/// instead of blinking in lockstep. [intensity] makes premium
/// tags (SVIP) blink clearly stronger than ordinary tags, [drift]
/// gives the family pill a gentle professional side-to-side move,
/// and [shine] sweeps a light band across the artwork.
class TagGlow extends StatefulWidget {
  final Widget child;
  final int seed;
  final double intensity;
  final double drift;
  final bool shine;
  final bool wings;
  const TagGlow({
    super.key,
    required this.child,
    this.seed = 0,
    this.intensity = 1,
    this.drift = 0,
    this.shine = true,
    this.wings = true,
  });

  @override
  State<TagGlow> createState() => _TagGlowState();
}

class _TagGlowState extends State<TagGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.intensity > 1.3 ? 1150 : 1700),
    value: (widget.seed.abs() % 7) / 7,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced) {
      _c.stop();
      _c.value = 0.85;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.intensity.clamp(0.5, 2.0);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) {
          final t = Curves.easeInOut.transform(_c.value);
          final shineX = -1.4 + 2.8 * t;
          return Transform.translate(
            offset: Offset(widget.drift * (t - 0.5) * 2, 0),
            child: Opacity(
              opacity: (1 - 0.16 * k * (1 - t)).clamp(0.55, 1.0),
              child: Transform.scale(
                scale: 1 + 0.035 * k * t,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFC107).withValues(
                          alpha: (0.10 + 0.34 * t) * k > 0.85
                              ? 0.85
                              : (0.10 + 0.34 * t) * k,
                        ),
                        blurRadius: 6 + 10 * k * t,
                        spreadRadius: 0.8 * k * t,
                      ),
                    ],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (widget.wings)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _TagWingPainter(t: t, intensity: k),
                            ),
                          ),
                        ),
                      widget.shine
                      ? Stack(
                          clipBehavior: Clip.none,
                          children: [
                            child!,
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment(shineX - 0.55, -0.4),
                                        end: Alignment(shineX + 0.55, 0.4),
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withValues(
                                            alpha: 0.38 * math.sin(t * math.pi),
                                          ),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.25, 0.5, 0.75],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : child!,
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Professional profile-frame motion: the WHOLE framed avatar
/// (DP + frame together, so the face never leaves the frame hole)
/// floats gently and breathes. Profile/Me only — mic seats keep
/// their settled fit and are never wrapped in this.
class ProfileFrameMotion extends StatefulWidget {
  final Widget child;
  const ProfileFrameMotion({super.key, required this.child});

  @override
  State<ProfileFrameMotion> createState() => _ProfileFrameMotionState();
}

class _ProfileFrameMotionState extends State<ProfileFrameMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced) {
      _c.stop();
      _c.value = 0.5;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) {
          final t = Curves.easeInOut.transform(_c.value);
          return Transform.translate(
            offset: Offset(0, -2.6 * t),
            child: Transform.scale(
              scale: 1 + 0.014 * t,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _ProfileWingGlowPainter(t: t),
                      ),
                    ),
                  ),
                  child!,
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}


/// Animated premium wing glow drawn BEHIND supplied frame art.
/// The artwork itself is never redrawn, scaled or covered: three
/// feather layers flap gently on each side of the avatar circle
/// with a gold/jewel glow, so every frame (store, official, VIP,
/// SVIP) reads premium and alive while the DP stays clear.
class PremiumWingGlowPainter extends CustomPainter {
  final Offset center;
  final double radius;
  final Color color;
  final double t;
  final double intensity;
  const PremiumWingGlowPainter({
    required this.center,
    required this.radius,
    required this.color,
    required this.t,
    this.intensity = 1,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (radius <= 4) return;
    final flap = math.sin(t * math.pi * 2);
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final len = radius * (1.02 - i * 0.18) * (1 + 0.045 * flap);
        final base = Offset(
          center.dx + side * radius * 0.70,
          center.dy + radius * (0.18 - i * 0.20),
        );
        final tip = Offset(
          base.dx + side * len,
          base.dy - radius * (0.42 - i * 0.10) - flap * radius * 0.05,
        );
        final path = Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(
            base.dx + side * len * 0.55,
            base.dy - radius * (0.34 - i * 0.06),
            tip.dx,
            tip.dy,
          )
          ..quadraticBezierTo(
            base.dx + side * len * 0.52,
            base.dy + radius * 0.10,
            base.dx,
            base.dy + radius * 0.16,
          )
          ..close();
        final bounds = path.getBounds();
        canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              begin: side < 0 ? Alignment.centerRight : Alignment.centerLeft,
              end: side < 0 ? Alignment.centerLeft : Alignment.centerRight,
              colors: [
                color.withValues(alpha: 0.34 * intensity),
                const Color(0xFFFFD54F).withValues(alpha: 0.20 * intensity),
                Colors.transparent,
              ],
            ).createShader(bounds)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.045),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.7, radius * 0.018)
            ..color = const Color(0xFFFFE082)
                .withValues(alpha: (0.30 + 0.22 * t) * intensity),
        );
      }
    }
    canvas.drawCircle(
      center,
      radius * (1.06 + 0.025 * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.07
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.08)
        ..color = color.withValues(alpha: (0.16 + 0.16 * t) * intensity),
    );
  }

  @override
  bool shouldRepaint(PremiumWingGlowPainter old) =>
      old.center != center ||
      old.radius != radius ||
      old.color != color ||
      old.t != t ||
      old.intensity != intensity;
}

class _ProfileWingGlowPainter extends CustomPainter {
  final double t;
  const _ProfileWingGlowPainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    PremiumWingGlowPainter(
      center: size.center(Offset.zero),
      radius: math.min(size.width, size.height) * 0.34,
      color: const Color(0xFFFFC107),
      t: t,
      intensity: 0.9,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_ProfileWingGlowPainter old) => old.t != t;
}

/// Small feathered wing glow behind every tag (LV, heart, role,
/// family, VIP/SVIP, ID): subtle, never covers the exact artwork.
class _TagWingPainter extends CustomPainter {
  final double t;
  final double intensity;
  const _TagWingPainter({required this.t, required this.intensity});

  @override
  void paint(Canvas canvas, Size size) {
    final flap = math.sin(t * math.pi * 2);
    final h = size.height;
    for (final side in const [-1.0, 1.0]) {
      for (var i = 0; i < 2; i++) {
        final baseX = side < 0 ? 2.0 : size.width - 2;
        final len = h * (0.62 - i * 0.18);
        final baseY = h * (0.62 - i * 0.22);
        final path = Path()
          ..moveTo(baseX, baseY)
          ..quadraticBezierTo(
            baseX + side * len * 0.55,
            baseY - h * 0.34 - flap * 1.2,
            baseX + side * len,
            baseY - h * 0.30 - flap * 1.6,
          )
          ..quadraticBezierTo(
            baseX + side * len * 0.5,
            baseY + h * 0.08,
            baseX,
            baseY + h * 0.16,
          )
          ..close();
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFFFFC107)
                .withValues(alpha: (0.20 + 0.14 * t) * intensity)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TagWingPainter old) =>
      old.t != t || old.intensity != intensity;
}
