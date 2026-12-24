import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'tag_glow.dart';
import 'vip_decor.dart';

class DecoratedName extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  const DecoratedName({
    super.key,
    required this.name,
    this.size = 21,
    this.color = const Color(0xFFFFE9A8),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_border_rounded, size: size * 0.95, color: color),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.display(size, color: color).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0x66000000),
                  offset: Offset(0, 1),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 2),
        Icon(Icons.favorite, size: size * 0.95, color: AppTheme.pink),
      ],
    );
  }
}

class FlagChip extends StatelessWidget {
  final String country;
  const FlagChip({super.key, required this.country});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 19,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: CustomPaint(painter: _FlagPainter(country.toUpperCase())),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String code;
  const _FlagPainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint p(Color c) => Paint()..color = c;
    switch (code) {
      case 'PK':
      case 'PAKISTAN':
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p(const Color(0xFF046A38)));
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.28, h), p(Colors.white));
        canvas.drawCircle(
          Offset(w * 0.62, h * 0.52),
          h * 0.30,
          p(Colors.white),
        );
        canvas.drawCircle(
          Offset(w * 0.70, h * 0.44),
          h * 0.26,
          p(const Color(0xFF046A38)),
        );
        _star(canvas, Offset(w * 0.78, h * 0.30), h * 0.13, Colors.white);
      case 'AE':
      case 'UAE':
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h / 3),
          p(const Color(0xFF00732F)),
        );
        canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), p(Colors.white));
        canvas.drawRect(Rect.fromLTWH(0, 2 * h / 3, w, h / 3), p(Colors.black));
        final path = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.34, h / 2)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(path, p(const Color(0xFFFF0000)));
      case 'SA':
      case 'SAUDI':
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p(const Color(0xFF165D31)));
        canvas.drawRect(
          Rect.fromLTWH(w * 0.18, h * 0.30, w * 0.64, h * 0.14),
          p(Colors.white),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.24, h * 0.62, w * 0.52, h * 0.08),
          p(Colors.white),
        );
      case 'AF':
      case 'AFGHANISTAN':
        canvas.drawRect(Rect.fromLTWH(0, 0, w / 3, h), p(Colors.black));
        canvas.drawRect(
          Rect.fromLTWH(w / 3, 0, w / 3, h),
          p(const Color(0xFFD32011)),
        );
        canvas.drawRect(
          Rect.fromLTWH(2 * w / 3, 0, w / 3, h),
          p(const Color(0xFF007A36)),
        );
        canvas.drawCircle(Offset(w / 2, h / 2), h * 0.20, p(Colors.white));
      default:
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p(AppTheme.linkBlue));
        canvas.drawCircle(
          Offset(w / 2, h / 2),
          h * 0.30,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawLine(
          Offset(w * 0.2, h / 2),
          Offset(w * 0.8, h / 2),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 1,
        );
    }
  }

  void _star(Canvas canvas, Offset center, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FlagPainter oldDelegate) => oldDelegate.code != code;
}

/// Dragon-wing fire motion for milestone badges. Earned badges
/// flap their wings, flicker with a fire glow and float; locked
/// badges keep only faint still wings so earned stays special.
/// The badge artwork itself is never redrawn or covered: wings
/// and flames sit behind it and spill past its sides.
class MilestoneBadgeMotion extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final int seed;
  const MilestoneBadgeMotion({
    super.key,
    required this.child,
    this.enabled = true,
    this.seed = 0,
  });

  @override
  State<MilestoneBadgeMotion> createState() => _MilestoneBadgeMotionState();
}

class _MilestoneBadgeMotionState extends State<MilestoneBadgeMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    value: (widget.seed.abs() % 5) / 5,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(MilestoneBadgeMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) _sync();
  }

  void _sync() {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (!widget.enabled || reduced) {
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
          final moving = widget.enabled && _c.isAnimating;
          return Transform.translate(
            offset: Offset(0, moving ? -3.2 * t : 0),
            child: Transform.rotate(
              angle: moving ? 0.012 * math.sin(t * math.pi * 2) : 0,
              child: Transform.scale(
                scale: moving ? 1 + 0.018 * t : 1,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _DragonWingsFirePainter(
                            t: t,
                            enabled: widget.enabled,
                            seed: widget.seed,
                          ),
                        ),
                      ),
                    ),
                    child!,
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DragonWingsFirePainter extends CustomPainter {
  final double t;
  final bool enabled;
  final int seed;
  const _DragonWingsFirePainter({
    required this.t,
    required this.enabled,
    required this.seed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 0 || h <= 0) return;
    final flap = enabled ? math.sin(t * math.pi) : 0.35;
    if (enabled) _fire(canvas, size);
    _wing(canvas, size, flap, mirror: false);
    _wing(canvas, size, flap, mirror: true);
  }

  void _fire(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final u = math.min(w, h);
    final flicker = 0.75 + 0.25 * math.sin(t * math.pi * 4 + seed);
    final glowRect = Rect.fromCenter(
      center: Offset(w / 2, h * 0.52),
      width: w * 1.6,
      height: u * 1.45,
    );
    canvas.drawOval(
      glowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF9800).withValues(alpha: 0.42 * flicker),
            const Color(0xFFFF3D00).withValues(alpha: 0.20 * flicker),
            Colors.transparent,
          ],
          stops: const [0, 0.55, 1],
        ).createShader(glowRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    for (var i = 0; i < 7; i++) {
      final fx = w * (0.02 + i * 0.16);
      final sway = math.sin(t * math.pi * 4 + i * 1.7 + seed) * w * 0.02;
      final fh =
          u * (0.34 + 0.18 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + i * 2.3)));
      final fw = w * 0.105;
      final base = h * 1.01;
      final flame = Path()
        ..moveTo(fx - fw, base)
        ..quadraticBezierTo(
          fx - fw * 0.7,
          base - fh * 0.55,
          fx + sway,
          base - fh,
        )
        ..quadraticBezierTo(fx + fw * 0.7, base - fh * 0.55, fx + fw, base)
        ..close();
      canvas.drawPath(
        flame,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xCCFF3D00), Color(0xCCFF9800), Color(0x99FFEB3B)],
          ).createShader(flame.getBounds())
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
      );
    }
    for (var i = 0; i < 10; i++) {
      final phase = (t + i / 10 + (seed % 3) / 10) % 1;
      final sx =
          w * (0.10 + (i * 37 % 80) / 100) +
          math.sin(phase * math.pi * 3 + i) * w * 0.03;
      final sy = h * 0.98 - phase * u * 1.05;
      canvas.drawCircle(
        Offset(sx, sy),
        math.max(1.1, w * 0.012) * (1 - phase * 0.5),
        Paint()
          ..color = const Color(
            0xFFFFC107,
          ).withValues(alpha: 0.85 * (1 - phase)),
      );
    }
  }

  void _wing(Canvas canvas, Size size, double flap, {required bool mirror}) {
    final w = size.width;
    final h = size.height;
    final u = math.min(w, h);
    canvas.save();
    if (mirror) {
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
    }
    final lift = flap * u * 0.13;
    final cy = h * 0.40;
    final origin = Offset(w * 0.15, cy);
    final tip = Offset(-w * 0.29, cy - u * 0.46 - lift);
    final wing = Path()
      ..moveTo(origin.dx, origin.dy)
      ..quadraticBezierTo(-w * 0.13, cy - u * 0.52 - lift, tip.dx, tip.dy)
      ..quadraticBezierTo(
        -w * 0.21,
        cy - u * 0.12 - lift * 0.6,
        -w * 0.24,
        cy - u * 0.02,
      )
      ..quadraticBezierTo(-w * 0.13, cy + u * 0.02, -w * 0.20, cy + u * 0.20)
      ..quadraticBezierTo(-w * 0.07, cy + u * 0.17, -w * 0.10, cy + u * 0.36)
      ..quadraticBezierTo(w * 0.03, cy + u * 0.27, w * 0.15, cy + u * 0.24)
      ..close();
    canvas.drawPath(
      wing,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: enabled
              ? const [Color(0xFF8E1024), Color(0xFFB4001E), Color(0xFFFF6D00)]
              : const [Color(0x664A3438), Color(0x553A3236), Color(0x442B2124)],
        ).createShader(wing.getBounds()),
    );
    canvas.drawPath(
      wing,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.2, w * 0.016)
        ..color = enabled
            ? const Color(0xFFFFD54F).withValues(alpha: 0.9)
            : const Color(0x66B8A88A),
    );
    final bone = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, w * 0.011)
      ..color = enabled
          ? const Color(0xFFFFE082).withValues(alpha: 0.75)
          : const Color(0x55B8A88A);
    for (final end in [
      tip,
      Offset(-w * 0.24, cy - u * 0.02),
      Offset(-w * 0.20, cy + u * 0.20),
      Offset(-w * 0.10, cy + u * 0.36),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(origin.dx, origin.dy)
          ..quadraticBezierTo(
            (origin.dx + end.dx) / 2,
            math.min(origin.dy, end.dy) - u * 0.06,
            end.dx,
            end.dy,
          ),
        bone,
      );
    }
    canvas.drawCircle(
      origin,
      math.max(2, w * 0.035),
      Paint()
        ..color = enabled ? const Color(0xFFFFD54F) : const Color(0x66B8A88A),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DragonWingsFirePainter old) =>
      old.t != t || old.enabled != enabled || old.seed != seed;
}

/// Exact supplied Sending/Receiving milestone badge artwork.
/// A user automatically wears the highest milestone reached:
/// level 10-19 wears LV10, 20-29 wears LV20, and so on to LV70.
/// Below level 10 no milestone badge is shown.
class MilestoneLevelBadge extends StatelessWidget {
  final bool receiving;
  final int level;
  final double size;
  final bool locked;
  final bool animated;

  /// Play the supplied moving badge video (transparent animated
  /// WebP made from the exact video, black background keyed out
  /// so no black box shows on the red profile). Grids pass false
  /// for non-current badges so only one badge decodes at a time.
  final bool playMoving;
  const MilestoneLevelBadge({
    super.key,
    required this.receiving,
    required this.level,
    this.size = 48,
    this.locked = false,
    this.animated = true,
    this.playMoving = true,
  });

  static const milestones = [10, 20, 30, 40, 50, 60, 70];

  static int milestoneForLevel(int level) =>
      level < 10 ? 0 : (level.clamp(10, 70) ~/ 10) * 10;

  static String assetFor({required bool receiving, required int milestone}) =>
      'assets/cards/${receiving ? 'receiving' : 'sending'}-milestone-lv$milestone.png';

  /// Supplied moving badge videos, verified by opening every
  /// video: Sending LV70 and Receiving LV10/20/30/40/70 only.
  /// Other milestones keep their exact static artwork until a
  /// moving video is supplied for them; a wrong level's video
  /// must never show.
  static String? movingAssetFor({
    required bool receiving,
    required int milestone,
  }) {
    final has = receiving
        ? const {10, 20, 30, 40, 70}.contains(milestone)
        : milestone == 70;
    return has
        ? 'assets/cards/${receiving ? 'receiving' : 'sending'}-milestone-lv$milestone-moving.webp'
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final milestone = locked
        ? (milestones.contains(level) ? level : milestoneForLevel(level))
        : milestoneForLevel(level);
    if (milestone == 0) return const SizedBox.shrink();
    final side = receiving ? 'Receiving' : 'Sending';
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final moving = (!locked && animated && playMoving && !reduced)
        ? movingAssetFor(receiving: receiving, milestone: milestone)
        : null;
    Widget art = Image.asset(
      moving ?? assetFor(receiving: receiving, milestone: milestone),
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
    );
    if (locked) {
      art = Opacity(
        opacity: 0.48,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            0.35,
            0.35,
            0.35,
            0,
            0,
            0.35,
            0.35,
            0.35,
            0,
            0,
            0.35,
            0.35,
            0.35,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: art,
        ),
      );
    }
    return Semantics(
      label: '$side milestone LV$milestone badge${locked ? ', locked' : ''}',
      image: true,
      child: MilestoneBadgeMotion(
        enabled: animated && !locked,
        seed: milestone + (receiving ? 3 : 0),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              art,
              if (locked)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: size * 0.30,
                    height: size * 0.30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppTheme.goldGradient,
                      border: Border.all(color: AppTheme.champagne),
                    ),
                    child: Icon(
                      Icons.lock,
                      size: size * 0.18,
                      color: AppTheme.darkText,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Exact supplied premium honors artwork, as-it-is. Used for
/// medals and badge medallions instead of drawn plain icons.
class PremiumHonorsBadge extends StatelessWidget {
  final double size;
  final bool locked;
  final IconData? icon;
  const PremiumHonorsBadge({
    super.key,
    this.size = 56,
    this.locked = false,
    this.icon,
  });
  @override
  Widget build(BuildContext context) {
    Widget art = Image.asset(
      'assets/relationship/honors_badge.png',
      width: size,
      height: size * 0.78,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) =>
          Icon(Icons.workspace_premium, size: size * 0.7, color: AppTheme.gold),
    );
    if (locked)
      art = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          0.35,
          0.35,
          0.35,
          0,
          0,
          0.35,
          0.35,
          0.35,
          0,
          0,
          0.35,
          0.35,
          0.35,
          0,
          0,
          0,
          0,
          0,
          0.72,
          0,
        ]),
        child: art,
      );
    return Semantics(
      label: locked ? 'Locked premium medal' : 'Premium medal',
      child: MilestoneBadgeMotion(
        enabled: !locked,
        seed: size.toInt(),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              if (!locked)
                Container(
                  width: size * 0.92,
                  height: size * 0.92,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFC107).withValues(alpha: 0.55),
                        blurRadius: size * 0.28,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              art,
              if (icon != null)
                Positioned(
                  bottom: size * 0.08,
                  child: Container(
                    padding: EdgeInsets.all(size * 0.07),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7A0E1E), Color(0xFFB4001E)],
                      ),
                      border: Border.all(
                        color: const Color(0xFFFFD54F),
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      locked ? Icons.lock : icon,
                      size: size * 0.24,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Exact supplied family-crown artwork, as-it-is, in a gold crest.
class PremiumFamilyCrest extends StatelessWidget {
  final double size;
  const PremiumFamilyCrest({super.key, this.size = 56});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Family crest',
    child: Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.08),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Color(0xFF7A0E1E), Color(0xFF2B0B10)],
        ),
        border: Border.all(color: const Color(0xFFFFD54F), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC107).withValues(alpha: 0.45),
            blurRadius: 12,
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/gifts/family-crown.webp',
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => Icon(
            Icons.family_restroom,
            size: size * 0.55,
            color: AppTheme.gold2,
          ),
        ),
      ),
    ),
  );
}

class BadgePill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final List<Color> colors;
  final bool compact;
  const BadgePill({
    super.key,
    this.icon,
    required this.label,
    required this.colors,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    // Premium ornate badge like the reference Admin/Host/Agency
    // tags: thick golden rim, jewel gradient centre, gold gem
    // icon medallion, italic glowing label. Never a plain pill.
    final light = Color.lerp(colors.first, Colors.white, 0.42)!;
    final deep = Color.lerp(colors.last, Colors.black, 0.35)!;
    return TagGlow(
      seed: label.hashCode,
      child: Container(
        padding: EdgeInsets.all(compact ? 1 : 1.3),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFFFF3C4),
              Color(0xFFD4AF37),
              Color(0xFF8A5A00),
              Color(0xFFFFD54F),
              Color(0xFF8A5A00),
            ],
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFC107).withValues(alpha: 0.55),
              blurRadius: 10,
              spreadRadius: 0.4,
              offset: const Offset(0, 2),
            ),
            BoxShadow(
              color: colors.first.withValues(alpha: 0.5),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Container(
          padding: EdgeInsets.fromLTRB(
            2,
            compact ? 1 : 1.8,
            compact ? 5 : 7,
            compact ? 1 : 1.8,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [light, colors.first, colors.last, deep],
              stops: const [0, 0.35, 0.75, 1],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.55),
              width: 0.7,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Container(
                  width: compact ? 10.5 : 13.5,
                  height: compact ? 10.5 : 13.5,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0xFFFFF3C4), Color(0xFFD4AF37)],
                    ),
                    boxShadow: [
                      BoxShadow(color: Color(0x66000000), blurRadius: 3),
                    ],
                  ),
                  child: Icon(
                    icon,
                    size: compact ? 7 : 9,
                    color: const Color(0xFF5C3A00),
                  ),
                ),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTheme.body(
                        compact ? 8.5 : 10,
                        weight: FontWeight.w900,
                        color: Colors.white,
                      ).copyWith(
                        letterSpacing: 0.3,
                        fontStyle: FontStyle.italic,
                        shadows: const [
                          Shadow(
                            color: Color(0x99000000),
                            offset: Offset(0, 1),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.diamond,
                size: 6.5,
                color: Color(0xFFFFE082),
                shadows: [Shadow(color: Color(0x66000000), blurRadius: 2)],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sender (wealth) level: exact supplied LV artwork, as-it-is
/// with only the white background removed. Supplied levels are
/// 1-13, 15-31, 33-55 and 57-70 (14, 32 and 56 were not sent);
/// any other level keeps the drawn pill instead of showing a
/// wrong number.
class LevelPill extends StatelessWidget {
  final int level;
  final bool compact;
  const LevelPill({super.key, required this.level, this.compact = false});

  static bool hasExactArtwork(int level) =>
      (level >= 1 && level <= 13) ||
      (level >= 15 && level <= 31) ||
      (level >= 33 && level <= 55) ||
      (level >= 57 && level <= 70);

  static String? assetFor(int level) =>
      hasExactArtwork(level) ? 'assets/tags/sender-level-$level.png' : null;

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(level);
    if (asset == null) {
      return Semantics(
        label: 'Sender level $level',
        child: ExcludeSemantics(
          child: BadgePill(
            icon: Icons.star,
            label: 'LV $level',
            compact: compact,
            colors: const [Color(0xFF18C8A8), Color(0xFF067A6B)],
          ),
        ),
      );
    }
    return TagGlow(
      seed: level,
      child: Semantics(
        label: 'Sender level $level',
        child: Image.asset(
          asset,
          height: compact ? 18 : 23,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => BadgePill(
            icon: Icons.star,
            label: 'LV $level',
            compact: compact,
            colors: const [Color(0xFF18C8A8), Color(0xFF067A6B)],
          ),
        ),
      ),
    );
  }
}

/// Receiver (charm) level: exact supplied heart artwork, as-it-is
/// with only the white background removed. Supplied levels are
/// 1-35, 39-45 and 47-70 (36, 37, 38 and 46 were not sent);
/// any other level keeps the drawn heart
/// pill instead of showing a wrong number.
class CharmPill extends StatelessWidget {
  final int value;
  final bool compact;
  const CharmPill({super.key, required this.value, this.compact = false});

  static bool hasExactArtwork(int level) =>
      (level >= 1 && level <= 35) ||
      (level >= 39 && level <= 45) ||
      (level >= 47 && level <= 70);

  static String? assetFor(int level) =>
      hasExactArtwork(level) ? 'assets/tags/receiver-level-$level.png' : null;

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(value);
    if (asset == null) {
      return Semantics(
        label: 'Receiver level $value',
        child: ExcludeSemantics(
          child: BadgePill(
            icon: Icons.favorite,
            label: '$value',
            compact: compact,
            colors: const [Color(0xFFFF9E57), Color(0xFFD95D0F)],
          ),
        ),
      );
    }
    return TagGlow(
      seed: value,
      child: Semantics(
        label: 'Receiver level $value',
        child: Image.asset(
          asset,
          height: compact ? 18 : 23,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          errorBuilder: (_, _, _) => BadgePill(
            icon: Icons.favorite,
            label: '$value',
            compact: compact,
            colors: const [Color(0xFFFF9E57), Color(0xFFD95D0F)],
          ),
        ),
      ),
    );
  }
}

class SvipPill extends StatelessWidget {
  final int vip;
  const SvipPill({super.key, required this.vip});

  @override
  Widget build(BuildContext context) {
    if (SvipDecor.isValid(vip)) {
      return Semantics(
        label: 'SVIP $vip',
        child: SvipBadge(tier: vip),
      );
    }
    return const BadgePill(
      label: 'SVIP',
      colors: [Color(0xFFB8B2C4), Color(0xFF8E87A0)],
    );
  }
}

class FamilyPill extends StatelessWidget {
  final String name;
  final bool compact;
  const FamilyPill({super.key, required this.name, this.compact = false});

  static const String sweetFamilyAsset = 'assets/tags/sweet-family-tag.jpg';

  bool get _isSweetFamily => name.trim().toLowerCase() == 'sweet family';

  @override
  Widget build(BuildContext context) => TagGlow(
    seed: name.hashCode,
    intensity: 1.25,
    drift: 2.4,
    shine: true,
    child: Container(
      padding: EdgeInsets.fromLTRB(
        2,
        compact ? 1 : 2,
        compact ? 6 : 8,
        compact ? 1 : 2,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF8E1024), Color(0xFF4A0E16), Color(0xFFB4001E)],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC107).withValues(alpha: 0.45),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_isSweetFamily)
            ClipRRect(
              borderRadius: BorderRadius.circular(compact ? 5 : 6),
              child: Image.asset(
                sweetFamilyAsset,
                width: compact ? 18 : 24,
                height: compact ? 18 : 24,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) =>
                    PremiumFamilyCrest(size: compact ? 16 : 21),
              ),
            )
          else
            PremiumFamilyCrest(size: compact ? 16 : 21),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  AppTheme.body(
                    compact ? 8.5 : 10,
                    weight: FontWeight.w900,
                    color: const Color(0xFFFFE9A8),
                  ).copyWith(
                    fontStyle: FontStyle.italic,
                    shadows: const [
                      Shadow(
                        color: Color(0x99000000),
                        offset: Offset(0, 1),
                        blurRadius: 3,
                      ),
                    ],
                  ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Exact supplied GLOBAL MANAGER VIP artwork (red/gold wings +
/// crown), as-it-is with only the black background removed.
class GlobalManagerTag extends StatelessWidget {
  final double height;
  const GlobalManagerTag({super.key, this.height = 24});
  @override
  Widget build(BuildContext context) => TagGlow(
    seed: 11,
    child: Semantics(
      label: 'Global Manager',
      child: Image.asset(
        'assets/frames/global-manager-frame.png',
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => const BadgePill(
          icon: Icons.admin_panel_settings,
          label: 'Global Manager',
          colors: [Color(0xFFB91C1C), Color(0xFF7A4D00)],
        ),
      ),
    ),
  );
}

/// Exact supplied red/gold crown role-tag artwork, as-it-is with
/// only the background removed. Never redrawn as a plain pill.
class ExactRoleTag extends StatelessWidget {
  final String label;
  final String asset;
  final double height;
  const ExactRoleTag({
    super.key,
    required this.label,
    required this.asset,
    this.height = 24,
  });

  static const Map<String, String> assets = {
    'owner': 'assets/tags/owner-tag.png',
    'super admin': 'assets/tags/super-admin-tag.png',
    'superadmin': 'assets/tags/super-admin-tag.png',
    'agency': 'assets/tags/agency-tag.png',
    'manager': 'assets/tags/manager-tag.png',
    'host': 'assets/tags/host-tag.png',
    'admin': 'assets/tags/admin-tag.png',
    'bd': 'assets/tags/bd-tag.png',
    'cs leader': 'assets/tags/cs-leader-tag.png',
    'csleader': 'assets/tags/cs-leader-tag.png',
    'cs': 'assets/tags/cs-tag.png',
    'cs host': 'assets/tags/cs-host-tag.png',
    'cshost': 'assets/tags/cs-host-tag.png',
    'co-host': 'assets/tags/co-host-tag.png',
    'co host': 'assets/tags/co-host-tag.png',
    'cohost': 'assets/tags/co-host-tag.png',
    'assistant': 'assets/tags/assistant-tag.png',
    'coin seller': 'assets/tags/coin-seller-tag.png',
    'coin seller vip': 'assets/tags/coin-seller-tag.png',
    'coinseller': 'assets/tags/coin-seller-tag.png',
    'official live voice': 'assets/tags/official-live-voice-tag.png',
  };

  @override
  Widget build(BuildContext context) => TagGlow(
    seed: label.hashCode,
    child: Semantics(
      label: label,
      child: Image.asset(
        asset,
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) => BadgePill(
          icon: Icons.workspace_premium,
          label: label,
          colors: const [Color(0xFFB91C1C), Color(0xFF7A4D00)],
        ),
      ),
    ),
  );
}

class RoleTagPill extends StatelessWidget {
  final String label;
  final double height;
  final bool compact;
  const RoleTagPill({
    super.key,
    required this.label,
    this.height = 24,
    this.compact = false,
  });
  @override
  Widget build(BuildContext context) {
    final key = label.trim().toLowerCase();
    if (key == 'global manager' || key == 'globalmanager') {
      return GlobalManagerTag(height: height);
    }
    final exactAsset = ExactRoleTag.assets[key];
    if (exactAsset != null) {
      return ExactRoleTag(
        label: label.trim(),
        asset: exactAsset,
        height: key.startsWith('coin seller') ? height * 1.9 : height,
      );
    }
    final (icon, colors) = switch (key) {
      'owner' => (
        Icons.workspace_premium,
        const [Color(0xFFFFD54F), Color(0xFFB8860B)],
      ),
      'super admin' || 'global manager' => (
        Icons.admin_panel_settings,
        const [Color(0xFFB026FF), Color(0xFF4A0072)],
      ),
      'admin' => (Icons.shield, const [Color(0xFF38BDF8), Color(0xFF1D4ED8)]),
      'room admin' => (
        Icons.verified_user,
        const [Color(0xFF26C6DA), Color(0xFF00838F)],
      ),
      'supervisor' => (
        Icons.supervisor_account,
        const [Color(0xFFAB47BC), Color(0xFF6A1B9A)],
      ),
      'cs leader' => (
        Icons.support_agent,
        const [Color(0xFF00897B), Color(0xFF004D40)],
      ),
      'cs' => (Icons.headset_mic, const [Color(0xFF26A69A), Color(0xFF00695C)]),
      'cs host' => (
        Icons.headset_mic,
        const [Color(0xFF00897B), Color(0xFF004D40)],
      ),
      'bd' => (
        Icons.business_center,
        const [Color(0xFFFFB300), Color(0xFFB45309)],
      ),
      'agent' => (
        Icons.handshake,
        const [Color(0xFF42A5F5), Color(0xFF1565C0)],
      ),
      'agency' => (
        Icons.apartment,
        const [Color(0xFF60A5FA), Color(0xFF1E40AF)],
      ),
      'host' => (Icons.mic, const [Color(0xFF34D399), Color(0xFF065F46)]),
      _ => (Icons.verified, const [Color(0xFF78909C), Color(0xFF37474F)]),
    };
    return BadgePill(
      icon: icon,
      label: label,
      colors: colors,
      compact: compact,
    );
  }
}

class ProfileTags extends StatelessWidget {
  final int level;
  final int charm;
  final int vipTier;
  final int svipTier;
  final String familyName;
  final List<String> tags;
  final String agencyId;
  final String bdId;
  final String hostAgencyId;
  final Widget? vipTag;
  final bool showTierTag;
  final bool compact;
  final bool showLevelCharm;
  final WrapAlignment alignment;
  const ProfileTags({
    super.key,
    required this.level,
    this.charm = 0,
    this.vipTier = 0,
    this.svipTier = 0,
    this.familyName = '',
    this.tags = const [],
    this.agencyId = '',
    this.bdId = '',
    this.hostAgencyId = '',
    this.vipTag,
    this.showTierTag = true,
    this.compact = false,
    this.showLevelCharm = true,
    this.alignment = WrapAlignment.center,
  });
  @override
  Widget build(BuildContext context) {
    final roles = <String>[];
    void add(String v) {
      final clean = v.trim();
      if (clean.isNotEmpty &&
          !roles.any((e) => e.toLowerCase() == clean.toLowerCase()))
        roles.add(clean);
    }

    for (final t in tags) add(t);
    if (hostAgencyId.isNotEmpty) add('Host');
    if (agencyId.isNotEmpty) add('Agency');
    if (bdId.isNotEmpty) add('BD');
    const order = [
      'owner',
      'super admin',
      'global manager',
      'admin',
      'cs leader',
      'cs',
      'cs host',
      'bd',
      'agent',
      'agency',
      'host',
      'co-host',
      'co host',
      'manager',
      'official',
      'official live voice',
      'coin seller',
      'coin seller vip',
      'assistant',
      'supervisor',
    ];
    roles.sort((a, b) {
      final ai = order.indexOf(a.toLowerCase()),
          bi = order.indexOf(b.toLowerCase());
      return (ai < 0 ? 99 : ai).compareTo(bi < 0 ? 99 : bi);
    });
    return Wrap(
      spacing: compact ? 4 : 5,
      runSpacing: compact ? 4 : 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: alignment,
      children: [
        // Screenshot order: SVIP/VIP tag first, then sender level
        // (star) and receiver/charm level (heart), then family
        // and role badges.
        if (showTierTag && SvipDecor.isValid(svipTier)) SvipTag(tier: svipTier),
        if (showTierTag && vipTier >= 1 && vipTier <= 8)
          vipTag ?? VipTag(tier: vipTier),
        if (showLevelCharm && level > 0)
          LevelPill(level: level, compact: compact),
        if (showLevelCharm && charm > 0)
          CharmPill(value: charm, compact: compact),
        // Exact milestone badges unlock automatically at LV10,
        // LV20 ... LV70 on each side and upgrade by themselves.
        if (level >= 10)
          MilestoneLevelBadge(
            receiving: false,
            level: level,
            size: compact ? 34 : 46,
          ),
        if (charm >= 10)
          MilestoneLevelBadge(
            receiving: true,
            level: charm,
            size: compact ? 34 : 46,
          ),
        if (familyName.isNotEmpty && familyName != 'No family')
          FamilyPill(name: familyName, compact: compact),
        for (final r in roles)
          RoleTagPill(label: r, height: compact ? 16 : 24, compact: compact),
      ],
    );
  }
}

/// Big golden wings + crown decoration behind a profile DP, taken
/// as-it-is from the supplied SVIP-4 frame artwork (no redraw).
/// Only the top wings/crown band is shown: the artwork's bottom
/// "SVIP 4" banner is cropped out by layout, so this decoration
/// never claims a tier the user does not have. The user's own
/// equipped/VIP/SVIP frame still sits on the DP itself, one frame
/// at a time.
class GoldenWingsBackdrop extends StatelessWidget {
  final double height;
  const GoldenWingsBackdrop({super.key, this.height = 264});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: height,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.25),
                    radius: 0.85,
                    colors: [
                      const Color(0xFFFFC107).withValues(alpha: 0.55),
                      const Color(0xFFFF9800).withValues(alpha: 0.18),
                      Colors.transparent,
                    ],
                    stops: const [0, 0.55, 1],
                  ),
                ),
              ),
            ),
            // Artwork is taller than the visible band; the banner at
            // its bottom (~74% down) stays below the clip.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: height / 0.72,
              child: Image.asset(
                'assets/svip/svip-4-frame.png',
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Orange-gold glowing profile card (reference popup / own profile).
class GlowingGoldCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double topRadius;
  final double bottomRadius;
  const GlowingGoldCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.topRadius = 26,
    this.bottomRadius = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF4A0E16), Color(0xFF2B0B10), Color(0xFF1E0509)],
          stops: [0, 0.55, 1],
        ),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(topRadius),
          bottom: Radius.circular(bottomRadius),
        ),
        border: Border.all(color: const Color(0xFFD9A514), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB4001E).withValues(alpha: 0.45),
            blurRadius: 26,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: child,
    );
  }
}
