import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Premium room-entry effects: cinematic animated scenes shown full-screen
/// to everyone in the room when a user with an equipped Entry item joins.
/// Tap anywhere (or Skip) to dismiss early.
///
/// The scenes are painted with layered depth (hazed silhouettes, subject,
/// foreground bokeh), light bloom, wet-ground reflections, a vignette and
/// subtle film grain so they read as a polished platform moment rather
/// than flat clip-art.
class EntryEffectOverlay extends StatefulWidget {
  final String effectId;
  final String name;
  final String avatarUrl;
  final VoidCallback onDone;

  const EntryEffectOverlay({
    super.key,
    required this.effectId,
    required this.name,
    required this.avatarUrl,
    required this.onDone,
  });

  static const duration = Duration(milliseconds: 6500);

  @override
  State<EntryEffectOverlay> createState() => _EntryEffectOverlayState();
}

class _EntryEffectOverlayState extends State<EntryEffectOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: EntryEffectOverlay.duration,
    )..forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) _finish();
    });
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final fadeIn = Curves.easeOut.transform((t / 0.07).clamp(0.0, 1.0));
          final fadeOut = Curves.easeIn.transform(
            ((1 - t) / 0.09).clamp(0.0, 1.0),
          );
          final opacity = math.min(fadeIn, fadeOut);
          // The name plate rises and settles like a broadcast lower-third:
          // a soft ease-out, no elastic bounce.
          final plateIn = Curves.easeOutCubic.transform(
            ((t - 0.20) / 0.24).clamp(0.0, 1.0),
          );
          return Opacity(
            opacity: opacity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: EntryEffectPainter(effectId: widget.effectId, t: t),
                ),
                Align(
                  alignment: const Alignment(0, 0.46),
                  child: Transform.translate(
                    offset: Offset(0, (1 - plateIn) * 30),
                    child: Transform.scale(
                      scale: 0.93 + 0.07 * plateIn,
                      child: Opacity(
                        opacity: plateIn.clamp(0.0, 1.0),
                        child: _namePlate(t),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 14,
                  child: SafeArea(child: _skipButton()),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _namePlate(double t) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Avatar in a slowly turning gold ring over a soft halo.
        Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                const Color(0xFFFFD54F).withValues(alpha: 0.38),
                const Color(0xFFFFD54F).withValues(alpha: 0),
              ],
            ),
          ),
          child: Center(
            child: Container(
              width: 92,
              height: 92,
              padding: const EdgeInsets.all(2.6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  transform: GradientRotation(t * math.pi * 1.2),
                  colors: const [
                    Color(0xFF8A5A00),
                    Color(0xFFFFF3C4),
                    Color(0xFFD4AF37),
                    Color(0xFF6D4300),
                    Color(0xFFFFE082),
                    Color(0xFF8A5A00),
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFC107).withValues(alpha: 0.45),
                    blurRadius: 34,
                    spreadRadius: 2,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.55),
                    blurRadius: 22,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(2.4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF12081F),
                ),
                child: CircleAvatar(
                  backgroundColor: const Color(0xFF2A0652),
                  backgroundImage: widget.avatarUrl.isEmpty
                      ? null
                      : NetworkImage(widget.avatarUrl),
                  child: widget.avatarUrl.isEmpty
                      ? Text(
                          widget.name.isEmpty
                              ? 'Z'
                              : widget.name.characters.first.toUpperCase(),
                          style: AppTheme.display(
                            34,
                          ).copyWith(color: Colors.white),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        // Frosted dark-glass plate with a gold hairline and top sheen.
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 330),
              padding: const EdgeInsets.fromLTRB(28, 11, 28, 13),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    const Color(0xFF140A24).withValues(alpha: 0.62),
                    const Color(0xFF0A0516).withValues(alpha: 0.58),
                  ],
                  stops: const [0, 0.35, 1],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFFFD54F).withValues(alpha: 0.55),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.5),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _plateRule(),
                      const SizedBox(width: 10),
                      Text(
                        'ROYAL ENTRY',
                        style: AppTheme.body(
                          10,
                          weight: FontWeight.w800,
                          color: const Color(0xFFFFD98A),
                        ).copyWith(letterSpacing: 3.4),
                      ),
                      const SizedBox(width: 10),
                      _plateRule(),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${widget.name} entered the room',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style:
                        AppTheme.body(
                          17,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ).copyWith(
                          shadows: const [
                            Shadow(
                              color: Color(0xAA000000),
                              blurRadius: 10,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _plateRule() {
    return Container(
      width: 30,
      height: 1,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFFFD54F).withValues(alpha: 0),
            const Color(0xFFFFD54F).withValues(alpha: 0.85),
            const Color(0xFFFFD54F).withValues(alpha: 0),
          ],
        ),
      ),
    );
  }

  Widget _skipButton() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Material(
          color: Colors.black.withValues(alpha: 0.34),
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: _finish,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: Text(
                'Skip',
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Looping miniature of an entry scene for Store / My Dress cards.
class EntryEffectPreview extends StatefulWidget {
  final String effectId;
  const EntryEffectPreview({super.key, required this.effectId});

  @override
  State<EntryEffectPreview> createState() => _EntryEffectPreviewState();
}

class _EntryEffectPreviewState extends State<EntryEffectPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => CustomPaint(
        painter: EntryEffectPainter(
          effectId: widget.effectId,
          t: _controller.value,
        ),
        size: const Size(120, 92),
      ),
    );
  }
}

/// Cinematic palette for one scene: a deep multi-stop sky, the subject
/// colour, a pale accent for highlights, a near-black shade, the colour
/// its lights bloom in, and the haze colour for depth layers.
class _Theme {
  final List<Color> sky;
  final Color main;
  final Color accent;
  final Color deep;
  final Color glow;
  final Color haze;
  const _Theme(
    this.sky,
    this.main,
    this.accent,
    this.deep,
    this.glow,
    this.haze,
  );
}

_Theme _themeFor(String id) => switch (id) {
  'entry-pink-crystal-castle' => const _Theme(
    [
      Color(0xFF14061F),
      Color(0xFF31104A),
      Color(0xFF6E2566),
      Color(0xFFB8548C),
    ],
    Color(0xFFFF7EB6),
    Color(0xFFFFE3F1),
    Color(0xFF2A0A33),
    Color(0xFFFF9CCB),
    Color(0xFFE8A7CE),
  ),
  'entry-red-palace-racer' => const _Theme(
    [
      Color(0xFF0C0516),
      Color(0xFF2A0E24),
      Color(0xFF57182B),
      Color(0xFF8A4A1F),
    ],
    Color(0xFFE53935),
    Color(0xFFFFD98A),
    Color(0xFF1C060F),
    Color(0xFFFF8A50),
    Color(0xFFD98A6A),
  ),
  'entry-golden-dragon-clouds' => const _Theme(
    [
      Color(0xFF040A24),
      Color(0xFF0F2560),
      Color(0xFF2C4E8F),
      Color(0xFF7FA8D9),
    ],
    Color(0xFFFFB300),
    Color(0xFFFFF3C4),
    Color(0xFF6D4300),
    Color(0xFFFFCA28),
    Color(0xFFA9C6EA),
  ),
  'entry-red-dragon-throne' => const _Theme(
    [
      Color(0xFF0A0206),
      Color(0xFF2B0710),
      Color(0xFF4A0E14),
      Color(0xFF6E2410),
    ],
    Color(0xFFD32F2F),
    Color(0xFFFFCA6A),
    Color(0xFF1A0308),
    Color(0xFFFF7043),
    Color(0xFFB06A52),
  ),
  'entry-royal-gold-vault' => const _Theme(
    [
      Color(0xFF060410),
      Color(0xFF17102E),
      Color(0xFF33240C),
      Color(0xFF5C430F),
    ],
    Color(0xFFFFC107),
    Color(0xFFFFF6D8),
    Color(0xFF2E1F00),
    Color(0xFFFFD54F),
    Color(0xFFC9A86A),
  ),
  'entry-purple-crystal-moon-racer' => const _Theme(
    [
      Color(0xFF06021D),
      Color(0xFF1B0B4A),
      Color(0xFF38217E),
      Color(0xFF5E3FA8),
    ],
    Color(0xFF9B5CFF),
    Color(0xFFE9DEFF),
    Color(0xFF150838),
    Color(0xFFB388FF),
    Color(0xFFA68BD8),
  ),
  _ => const _Theme(
    [
      Color(0xFF0C0603),
      Color(0xFF2A1A05),
      Color(0xFF4A3208),
      Color(0xFF7A5510),
    ],
    Color(0xFFFFB300),
    Color(0xFFFFECB3),
    Color(0xFF2E1C00),
    Color(0xFFFFCA28),
    Color(0xFFD8B878),
  ),
};

class EntryEffectPainter extends CustomPainter {
  final String effectId;
  final double t;
  const EntryEffectPainter({required this.effectId, required this.t});

  // ---------------------------------------------------------------------
  // Small numeric / colour helpers
  // ---------------------------------------------------------------------

  double _c01(double v) => v.clamp(0.0, 1.0);

  /// Eased progress of the segment [start]..[end] of the timeline.
  double _seg(double start, double end, [Curve curve = Curves.easeOutCubic]) =>
      curve.transform(_c01((t - start) / (end - start)));

  /// Deterministic pseudo-random in [0, 1) so frames are stable.
  double _rand(int seed) {
    final x = math.sin(seed * 127.1 + 311.7) * 43758.5453;
    return x - x.floorToDouble();
  }

  Color _mix(Color a, Color b, double f) => Color.lerp(a, b, f)!;
  Color _dark(Color c, double f) => _mix(c, Colors.black, f);
  Color _light(Color c, double f) => _mix(c, Colors.white, f);

  bool _small(Size size) => size.width < 230;

  Paint _grad(
    Rect rect,
    List<Color> colors, {
    Alignment begin = Alignment.topCenter,
    Alignment end = Alignment.bottomCenter,
    List<double>? stops,
  }) => Paint()
    ..shader = LinearGradient(
      begin: begin,
      end: end,
      colors: colors,
      stops: stops,
    ).createShader(rect);

  /// Soft radial light bloom.
  void _bloom(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
    double alpha,
  ) {
    if (radius <= 0 || alpha <= 0) return;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: alpha),
            color.withValues(alpha: alpha * 0.35),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  Path _poly(List<Offset> points) {
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  void _line(
    Canvas canvas,
    Offset a,
    Offset b,
    Color color,
    double width, {
    double alpha = 1,
    double blur = 0,
  }) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..maskFilter = blur > 0
            ? MaskFilter.blur(BlurStyle.normal, blur)
            : null,
    );
  }

  /// Draws [draw] mirrored below [groundY], squashed and faded, like a
  /// reflection in wet stone / still water.
  void _reflect(
    Canvas canvas,
    Size size,
    double groundY,
    double alpha,
    void Function() draw,
  ) {
    const squash = 0.55;
    final rect = Rect.fromLTRB(0, groundY, size.width, size.height);
    canvas.save();
    canvas.clipRect(rect);
    canvas.saveLayer(
      rect,
      Paint()..color = Colors.white.withValues(alpha: alpha),
    );
    canvas.translate(0, groundY * (1 + squash));
    canvas.scale(1, -squash);
    draw();
    canvas.restore();
    canvas.restore();
  }

  // ---------------------------------------------------------------------
  // Frame composition
  // ---------------------------------------------------------------------

  @override
  void paint(Canvas canvas, Size size) {
    final theme = _themeFor(effectId);
    final indoor =
        effectId == 'entry-red-dragon-throne' ||
        effectId == 'entry-royal-gold-vault';
    _atmosphere(canvas, size, theme, silhouette: !indoor);
    _dust(canvas, size, theme);
    switch (effectId) {
      case 'entry-pink-crystal-castle':
        _castleScene(canvas, size, theme);
      case 'entry-red-palace-racer':
        _palaceScene(canvas, size, theme);
      case 'entry-golden-dragon-clouds':
        _cloudSea(canvas, size, theme, size.height * 0.74, 1.0, 0.75, 40);
        _dragon(canvas, size, theme, cyFactor: 0.40);
        _cloudSea(canvas, size, theme, size.height * 0.90, 1.35, 0.88, 90);
      case 'entry-red-dragon-throne':
        _throneScene(canvas, size, theme);
      case 'entry-royal-gold-vault':
        _vaultScene(canvas, size, theme);
      case 'entry-purple-crystal-moon-racer':
        _moonScene(canvas, size, theme);
      default:
        _coinRain(canvas, size, theme, front: false);
        _dragon(canvas, size, theme, cyFactor: 0.42);
        _coinRain(canvas, size, theme, front: true);
        _coinStacks(canvas, size, theme);
    }
    _bokeh(canvas, size, theme);
    _glints(canvas, size, theme);
    _vignette(canvas, size);
    _grain(canvas, size);
  }

  /// Sky, nebula washes, stars, god-rays, hazed mountain silhouettes and
  /// the horizon glow: the depth the subject sits in.
  void _atmosphere(
    Canvas canvas,
    Size size,
    _Theme theme, {
    required bool silhouette,
  }) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      _grad(rect, theme.sky, stops: const [0, 0.38, 0.68, 1]),
    );
    // Slow-drifting nebula / ambient light washes.
    for (var i = 0; i < 5; i++) {
      final drift = math.sin(t * math.pi * 2 * 0.25 + i * 1.7) * 0.03;
      final center = Offset(
        size.width * (0.14 + _rand(i + 11) * 0.72 + drift),
        size.height * (0.10 + _rand(i + 21) * 0.42),
      );
      _bloom(
        canvas,
        center,
        size.width * (0.34 + _rand(i + 31) * 0.30),
        i.isEven ? theme.main : theme.haze,
        0.10 + _rand(i + 41) * 0.08,
      );
    }
    // Stars with individual twinkle.
    final starCount = _small(size) ? 42 : 96;
    for (var i = 0; i < starCount; i++) {
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 9 + i * 2.3));
      final p = Offset(
        _rand(i + 101) * size.width,
        math.pow(_rand(i + 201), 1.4) * size.height * 0.72,
      );
      canvas.drawCircle(
        p,
        0.6 + _rand(i + 301) * 1.1,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (0.18 + 0.55 * _rand(i + 401)) * twinkle,
          ),
      );
    }
    // Very soft volumetric rays from the focal point behind the subject.
    final focal = Offset(size.width / 2, size.height * 0.42);
    final rayPaint = Paint()
      ..color = theme.accent.withValues(alpha: 0.030)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    for (var i = 0; i < 7; i++) {
      final angle = -math.pi / 2 + (i - 3) * 0.34 + math.sin(t * 1.4) * 0.03;
      final len = size.height * 0.85;
      final spread = 0.055 + _rand(i + 501) * 0.05;
      canvas.drawPath(
        _poly([
          focal,
          focal +
              Offset(math.cos(angle - spread), math.sin(angle - spread)) * len,
          focal +
              Offset(math.cos(angle + spread), math.sin(angle + spread)) * len,
        ]),
        rayPaint,
      );
    }
    _bloom(canvas, focal, size.width * 0.62, theme.glow, 0.16);
    if (silhouette) {
      _ridge(canvas, size, theme, 0.70, 0.10, theme.deep, 0.38, 7);
      _hazeBand(canvas, size, theme, 0.66, 0.20, 0.16);
      _ridge(
        canvas,
        size,
        theme,
        0.80,
        0.13,
        _dark(theme.deep, 0.35),
        0.62,
        23,
      );
      _hazeBand(canvas, size, theme, 0.78, 0.16, 0.10);
    }
    // Horizon glow the subject stands in.
    final horizon = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.845),
      width: size.width * 1.15,
      height: size.height * 0.30,
    );
    canvas.drawOval(
      horizon,
      Paint()
        ..shader = RadialGradient(
          colors: [
            theme.glow.withValues(alpha: 0.34),
            theme.glow.withValues(alpha: 0),
          ],
        ).createShader(horizon),
    );
  }

  void _ridge(
    Canvas canvas,
    Size size,
    _Theme theme,
    double baseFactor,
    double ampFactor,
    Color color,
    double alpha,
    int seed,
  ) {
    final path = Path()..moveTo(0, size.height);
    const steps = 26;
    for (var i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final peak =
          math.pow(_rand(seed + i * 3), 1.6) * ampFactor +
          math.sin(i * 1.35 + seed) * ampFactor * 0.18;
      path.lineTo(x, size.height * (baseFactor - peak));
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
  }

  void _hazeBand(
    Canvas canvas,
    Size size,
    _Theme theme,
    double topFactor,
    double heightFactor,
    double alpha,
  ) {
    final rect = Rect.fromLTWH(
      0,
      size.height * topFactor,
      size.width,
      size.height * heightFactor,
    );
    canvas.drawRect(
      rect,
      _grad(
        rect,
        [
          theme.haze.withValues(alpha: 0),
          theme.haze.withValues(alpha: alpha),
          theme.haze.withValues(alpha: 0),
        ],
        stops: const [0, 0.5, 1],
      ),
    );
  }

  /// Reflective ground plane: dark stone falling to black, a lit horizon
  /// edge, perspective sheen streaks and (after the subject) a fading
  /// sheen that melts the reflection into the floor.
  void _groundBase(Canvas canvas, Size size, _Theme theme, double groundY) {
    final rect = Rect.fromLTRB(0, groundY, size.width, size.height);
    canvas.drawRect(
      rect,
      _grad(
        rect,
        [
          _mix(theme.deep, theme.glow, 0.30),
          _dark(theme.deep, 0.45),
          const Color(0xFF030208),
        ],
        stops: const [0, 0.35, 1],
      ),
    );
    _line(
      canvas,
      Offset(0, groundY),
      Offset(size.width, groundY),
      theme.accent,
      1.1,
      alpha: 0.35,
      blur: 2,
    );
    // Perspective streaks running toward the viewer.
    final cx = size.width / 2;
    for (var i = -6; i <= 6; i++) {
      if (i == 0) continue;
      _line(
        canvas,
        Offset(cx + i * size.width * 0.045, groundY),
        Offset(cx + i * size.width * 0.16, size.height),
        theme.haze,
        1,
        alpha: 0.05,
      );
    }
  }

  void _groundSheen(Canvas canvas, Size size, _Theme theme, double groundY) {
    final rect = Rect.fromLTRB(0, groundY, size.width, size.height);
    canvas.drawRect(
      rect,
      _grad(
        rect,
        [
          theme.glow.withValues(alpha: 0.10),
          Colors.black.withValues(alpha: 0),
          Colors.black.withValues(alpha: 0.55),
        ],
        stops: const [0, 0.30, 1],
      ),
    );
    // Ripple highlights dancing on the reflection.
    for (var i = 0; i < 22; i++) {
      final y =
          groundY + math.pow(_rand(i + 601), 1.5) * (size.height - groundY);
      final w = size.width * (0.03 + _rand(i + 701) * 0.10);
      final x =
          size.width / 2 +
          (_rand(i + 801) - 0.5) * size.width * 0.9 +
          math.sin(t * 6 + i * 1.9) * 6;
      _line(
        canvas,
        Offset(x - w / 2, y),
        Offset(x + w / 2, y),
        theme.accent,
        1,
        alpha: 0.05 + 0.10 * _rand(i + 901),
      );
    }
  }

  /// Fine dust motes drifting up through the light.
  void _dust(Canvas canvas, Size size, _Theme theme) {
    final count = _small(size) ? 26 : 54;
    for (var i = 0; i < count; i++) {
      final speed = 0.10 + _rand(i + 1001) * 0.22;
      final y = (1 - ((_rand(i + 1101) + t * speed) % 1.0)) * size.height;
      final x = _rand(i + 1201) * size.width + math.sin(t * 5 + i * 2.1) * 7;
      final r = 0.7 + _rand(i + 1301) * 1.8;
      _bloom(canvas, Offset(x, y), r * 3.2, theme.accent, 0.16);
      canvas.drawCircle(
        Offset(x, y),
        r * 0.55,
        Paint()
          ..color = theme.accent.withValues(
            alpha: 0.30 + 0.45 * _rand(i + 1401),
          ),
      );
    }
  }

  /// Out-of-focus foreground orbs: the cheapest way to fake a real lens.
  void _bokeh(Canvas canvas, Size size, _Theme theme) {
    final count = _small(size) ? 7 : 13;
    for (var i = 0; i < count; i++) {
      final speed = 0.05 + _rand(i + 1501) * 0.10;
      final y = (1 - ((_rand(i + 1601) + t * speed) % 1.15)) * size.height;
      final x = _rand(i + 1701) * size.width + math.sin(t * 3 + i) * 10;
      final r = size.width * (0.025 + _rand(i + 1801) * 0.055);
      final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              theme.accent.withValues(alpha: 0.02),
              theme.glow.withValues(alpha: 0.10),
              theme.glow.withValues(alpha: 0),
            ],
            stops: const [0, 0.78, 1],
          ).createShader(rect),
      );
      canvas.drawCircle(
        Offset(x, y),
        r * 0.86,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = theme.accent.withValues(alpha: 0.10)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
  }

  /// Small four-point lens glints, kept sparse and faint.
  void _glints(Canvas canvas, Size size, _Theme theme) {
    for (var i = 0; i < 7; i++) {
      final phase = (t * 1.6 + _rand(i + 1901)) % 1.0;
      final scale = math.sin(phase * math.pi);
      if (scale <= 0.08) continue;
      final c = Offset(
        _rand(i + 2001) * size.width,
        _rand(i + 2101) * size.height * 0.78,
      );
      final r = (4 + _rand(i + 2201) * 7) * scale;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: 0.34 * scale)
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8);
      canvas.drawLine(c + Offset(-r, 0), c + Offset(r, 0), paint);
      canvas.drawLine(c + Offset(0, -r * 0.7), c + Offset(0, r * 0.7), paint);
      _bloom(canvas, c, r * 1.5, theme.accent, 0.18 * scale);
    }
  }

  void _vignette(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.08),
          radius: 1.05,
          colors: [
            Color(0x00000000),
            Color(0x00000000),
            Color(0x2E000000),
            Color(0x8C000000),
          ],
          stops: [0, 0.52, 0.82, 1],
        ).createShader(rect),
    );
    // Gentle letterbox falloff top and bottom.
    final top = Rect.fromLTWH(0, 0, size.width, size.height * 0.16);
    canvas.drawRect(
      top,
      _grad(top, [
        Colors.black.withValues(alpha: 0.42),
        Colors.black.withValues(alpha: 0),
      ]),
    );
    final bottom = Rect.fromLTWH(
      0,
      size.height * 0.84,
      size.width,
      size.height * 0.16,
    );
    canvas.drawRect(
      bottom,
      _grad(bottom, [
        Colors.black.withValues(alpha: 0),
        Colors.black.withValues(alpha: 0.50),
      ]),
    );
  }

  /// Subtle animated film grain (quantised to ~24fps like real film).
  void _grain(Canvas canvas, Size size) {
    final frame = (t * 24).floor() % 24;
    final count = _small(size) ? 130 : 300;
    final light = <Offset>[];
    final dark = <Offset>[];
    for (var i = 0; i < count; i++) {
      final p = Offset(
        _rand(i * 7 + frame * 131) * size.width,
        _rand(i * 13 + frame * 197 + 5000) * size.height,
      );
      (i.isEven ? light : dark).add(p);
    }
    canvas.drawPoints(
      ui.PointMode.points,
      light,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.045)
        ..strokeWidth = 1,
    );
    canvas.drawPoints(
      ui.PointMode.points,
      dark,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.06)
        ..strokeWidth = 1,
    );
  }

  /// Arched window with a warm lit core, bloom and dark mullions.
  void _archedWindow(
    Canvas canvas,
    Offset center,
    double w,
    double h,
    Color light,
  ) {
    _bloom(canvas, center, w * 2.1, light, 0.30);
    final rect = Rect.fromCenter(center: center, width: w, height: h);
    final path = Path()
      ..moveTo(rect.left, rect.bottom)
      ..lineTo(rect.left, rect.top + w / 2)
      ..arcToPoint(
        Offset(rect.right, rect.top + w / 2),
        radius: Radius.circular(w / 2),
      )
      ..lineTo(rect.right, rect.bottom)
      ..close();
    canvas.drawPath(
      path,
      _grad(
        rect,
        [_light(light, 0.75), light, _dark(light, 0.38)],
        stops: const [0, 0.55, 1],
      ),
    );
    final mullion = Paint()
      ..color = Colors.black.withValues(alpha: 0.42)
      ..strokeWidth = math.max(0.7, w * 0.09);
    canvas.drawLine(
      Offset(center.dx, rect.top + w * 0.18),
      Offset(center.dx, rect.bottom),
      mullion,
    );
    canvas.drawLine(
      Offset(rect.left, center.dy + h * 0.08),
      Offset(rect.right, center.dy + h * 0.08),
      mullion,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, w * 0.10)
        ..color = Colors.white.withValues(alpha: 0.35),
    );
  }

  // ---------------------------------------------------------------------
  // Crystal castle
  // ---------------------------------------------------------------------

  void _castleScene(Canvas canvas, Size size, _Theme theme) {
    final groundY = size.height * 0.80;
    _groundBase(canvas, size, theme, groundY);
    _castleBody(canvas, size, theme, groundY);
    _reflect(
      canvas,
      size,
      groundY,
      0.42,
      () => _castleBody(canvas, size, theme, groundY),
    );
    _groundSheen(canvas, size, theme, groundY);
  }

  void _castleBody(Canvas canvas, Size size, _Theme theme, double baseY) {
    final rise = _seg(0, 0.42, Curves.easeOutExpo);
    final cx = size.width / 2;
    final u = size.width / 100;
    final drop = (1 - rise) * size.height * 0.05;
    canvas.save();
    canvas.translate(0, drop);
    _bloom(
      canvas,
      Offset(cx, baseY - 34 * u),
      52 * u,
      theme.glow,
      0.22 + 0.10 * rise,
    );
    // Ghost spires far behind, hazed into the sky.
    for (final spec in [(-42.0, 12.0, 46.0), (42.0, 12.0, 46.0)]) {
      _crystalTower(
        canvas,
        Offset(cx + spec.$1 * u, baseY),
        spec.$2 * u,
        spec.$3 * u * rise,
        theme,
        shade: 0.55,
        windows: false,
      );
    }
    // Main towers, back to front.
    for (final spec in [
      (-29.0, 13.0, 40.0, 0.30),
      (29.0, 13.0, 40.0, 0.30),
      (-17.0, 16.0, 56.0, 0.16),
      (17.0, 16.0, 56.0, 0.16),
      (0.0, 21.0, 74.0, 0.0),
    ]) {
      _crystalTower(
        canvas,
        Offset(cx + spec.$1 * u, baseY),
        spec.$2 * u,
        spec.$3 * u * rise,
        theme,
        shade: spec.$4,
        windows: true,
      );
    }
    // Front keep facade with buttresses and a light-filled gate.
    final keep = _poly([
      Offset(cx - 19 * u, baseY),
      Offset(cx - 15.5 * u, baseY - 27 * u * rise),
      Offset(cx + 15.5 * u, baseY - 27 * u * rise),
      Offset(cx + 19 * u, baseY),
    ]);
    canvas.drawPath(
      keep,
      _grad(
        Rect.fromLTWH(cx - 19 * u, baseY - 27 * u, 38 * u, 27 * u),
        [
          _mix(theme.main, theme.deep, 0.30),
          _mix(theme.main, theme.deep, 0.58),
          _dark(theme.deep, 0.30),
        ],
        stops: const [0, 0.55, 1],
      ),
    );
    for (final side in [-1.0, 1.0]) {
      final buttress = _poly([
        Offset(cx + side * 19 * u, baseY),
        Offset(cx + side * 15.5 * u, baseY - 24 * u * rise),
        Offset(cx + side * 12.5 * u, baseY - 24 * u * rise),
        Offset(cx + side * 14.5 * u, baseY),
      ]);
      canvas.drawPath(
        buttress,
        Paint()..color = _dark(theme.deep, 0.18).withValues(alpha: 0.85),
      );
      _archedWindow(
        canvas,
        Offset(cx + side * 10.5 * u, baseY - 17 * u * rise),
        3.4 * u,
        7.5 * u,
        const Color(0xFFFFC46B),
      );
    }
    _archedWindow(
      canvas,
      Offset(cx, baseY - 21.5 * u * rise),
      4.2 * u,
      8.5 * u,
      const Color(0xFFFFD98A),
    );
    // Gate: gold trim, bright interior, light spilling toward the viewer.
    final gateW = 11 * u;
    final gateH = 17 * u * rise;
    final gateRect = Rect.fromLTWH(cx - gateW / 2, baseY - gateH, gateW, gateH);
    final spill = _poly([
      Offset(cx - gateW * 0.42, baseY),
      Offset(cx + gateW * 0.42, baseY),
      Offset(cx + gateW * 1.15, baseY + 15 * u),
      Offset(cx - gateW * 1.15, baseY + 15 * u),
    ]);
    canvas.drawPath(
      spill,
      _grad(Rect.fromLTWH(cx - gateW, baseY, gateW * 2, 15 * u), [
        const Color(0xFFFFD98A).withValues(alpha: 0.34 * rise),
        const Color(0xFFFFD98A).withValues(alpha: 0),
      ]),
    );
    final gate = Path()
      ..moveTo(gateRect.left, gateRect.bottom)
      ..lineTo(gateRect.left, gateRect.top + gateW / 2)
      ..arcToPoint(
        Offset(gateRect.right, gateRect.top + gateW / 2),
        radius: Radius.circular(gateW / 2),
      )
      ..lineTo(gateRect.right, gateRect.bottom)
      ..close();
    canvas.drawPath(
      gate,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.55),
          colors: const [
            Color(0xFFFFF6D8),
            Color(0xFFFFC46B),
            Color(0xFF8A4A1F),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(gateRect),
    );
    _line(
      canvas,
      Offset(cx, gateRect.top + gateW * 0.22),
      Offset(cx, baseY),
      const Color(0xFF5C2E0E),
      1.2 * u,
      alpha: 0.55,
    );
    canvas.drawPath(
      gate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * u
        ..color = const Color(0xFFFFD98A).withValues(alpha: 0.9),
    );
    _bloom(canvas, Offset(cx, baseY - gateH * 0.4), 17 * u, theme.glow, 0.35);
    // Crowning gem on the central spire with a lens flare.
    final gem = Offset(cx, baseY - 76 * u * rise);
    _bloom(canvas, gem, 13 * u, theme.accent, 0.5);
    canvas.drawPath(
      _poly([
        gem + Offset(0, -3.4 * u),
        gem + Offset(2.2 * u, 0),
        gem + Offset(0, 3.4 * u),
        gem + Offset(-2.2 * u, 0),
      ]),
      _grad(Rect.fromCircle(center: gem, radius: 3.4 * u), [
        Colors.white,
        theme.accent,
        theme.main,
      ]),
    );
    _line(
      canvas,
      gem + Offset(-11 * u, 0),
      gem + Offset(11 * u, 0),
      Colors.white,
      1,
      alpha: 0.5,
      blur: 1.5,
    );
    // Floating crystal shards orbiting slowly.
    for (var i = 0; i < 7; i++) {
      final angle = i / 7 * math.pi * 2 + t * 0.55;
      final orbit = Offset(
        cx + math.cos(angle) * 38 * u,
        baseY - 42 * u + math.sin(angle) * 15 * u,
      );
      final bob = math.sin(t * math.pi * 4 + i * 1.6) * 1.6 * u;
      _crystalShard(
        canvas,
        orbit + Offset(0, bob),
        (2.6 + _rand(i + 2301) * 2.2) * u,
        (6 + _rand(i + 2401) * 5) * u,
        theme,
        tilt: math.sin(angle) * 0.35,
      );
    }
    // Crystal clusters at the waterline.
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 4; i++) {
        _crystalShard(
          canvas,
          Offset(cx + side * (30 + i * 5.5) * u, baseY + 1.5 * u),
          (3.4 - i * 0.5) * u,
          (11 - i * 2.2) * u * rise,
          theme,
          tilt: side * (0.10 + i * 0.09),
        );
      }
    }
    canvas.restore();
  }

  /// One faceted crystal tower: lit left facet, shaded right facet,
  /// horizontal growth bands and glowing arched windows.
  void _crystalTower(
    Canvas canvas,
    Offset base,
    double w,
    double h,
    _Theme theme, {
    required double shade,
    required bool windows,
  }) {
    if (h <= 1) return;
    final apex = Offset(base.dx, base.dy - h);
    final shoulderY = base.dy - h * 0.70;
    final leftBase = Offset(base.dx - w / 2, base.dy);
    final rightBase = Offset(base.dx + w / 2, base.dy);
    final leftShoulder = Offset(base.dx - w * 0.34, shoulderY);
    final rightShoulder = Offset(base.dx + w * 0.34, shoulderY);
    final spineBase = Offset(base.dx, base.dy);
    final rect = Rect.fromLTWH(base.dx - w / 2, base.dy - h, w, h);
    final lit = _mix(theme.accent, theme.deep, shade * 0.7);
    final mid = _mix(theme.main, theme.deep, shade);
    final dark = _mix(theme.deep, Colors.black, 0.25 + shade * 0.4);
    canvas.drawPath(
      _poly([leftBase, leftShoulder, apex, spineBase]),
      _grad(
        rect,
        [_light(lit, 0.25), mid, _dark(mid, 0.35)],
        stops: const [0, 0.45, 1],
      ),
    );
    canvas.drawPath(
      _poly([spineBase, apex, rightShoulder, rightBase]),
      _grad(rect, [mid, dark, _dark(dark, 0.4)], stops: const [0, 0.5, 1]),
    );
    // Inner glow near the tip, clipped to the silhouette.
    canvas.save();
    canvas.clipPath(
      _poly([leftBase, leftShoulder, apex, rightShoulder, rightBase]),
    );
    _bloom(canvas, apex + Offset(0, h * 0.16), w * 0.85, theme.accent, 0.35);
    // Facet growth bands.
    for (var i = 1; i < 6; i++) {
      final f = i / 6;
      final y = base.dy - h * f;
      final halfW = w / 2 * (1 - f * 0.55);
      _line(
        canvas,
        Offset(base.dx - halfW, y),
        Offset(base.dx + halfW, y - h * 0.012),
        Colors.white,
        0.8,
        alpha: 0.14,
      );
    }
    // A travelling sheen down the lit facet.
    final sheenY = base.dy - h * ((t * 0.35 + base.dx / 997) % 1.0);
    _line(
      canvas,
      Offset(base.dx - w * 0.42, sheenY),
      Offset(base.dx - w * 0.05, sheenY - h * 0.05),
      Colors.white,
      w * 0.10,
      alpha: 0.16,
      blur: 3,
    );
    canvas.restore();
    _line(canvas, apex, spineBase, Colors.white, 1, alpha: 0.55);
    _line(canvas, leftShoulder, apex, theme.accent, 0.9, alpha: 0.6);
    if (windows) {
      final rows = h > 60 ? 3 : 2;
      for (var i = 0; i < rows; i++) {
        final f = 0.30 + i * 0.22;
        _archedWindow(
          canvas,
          Offset(base.dx, base.dy - h * f),
          w * 0.20,
          h * 0.11,
          const Color(0xFFFFC46B),
        );
      }
    }
  }

  /// A single faceted crystal shard with a lit and shaded face.
  void _crystalShard(
    Canvas canvas,
    Offset base,
    double w,
    double h,
    _Theme theme, {
    double tilt = 0,
  }) {
    if (h <= 1) return;
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(tilt);
    _bloom(canvas, Offset(0, -h * 0.5), w * 2.0, theme.glow, 0.20);
    final rect = Rect.fromLTWH(-w / 2, -h, w, h);
    canvas.drawPath(
      _poly([
        Offset(-w / 2, 0),
        Offset(-w * 0.28, -h * 0.72),
        Offset(0, -h),
        Offset.zero,
      ]),
      _grad(
        rect,
        [_light(theme.accent, 0.3), theme.main, theme.deep],
        stops: const [0, 0.5, 1],
      ),
    );
    canvas.drawPath(
      _poly([
        Offset.zero,
        Offset(0, -h),
        Offset(w * 0.28, -h * 0.72),
        Offset(w / 2, 0),
      ]),
      _grad(rect, [theme.main, _dark(theme.deep, 0.25)], stops: const [0, 1]),
    );
    _line(canvas, Offset(0, -h), Offset.zero, Colors.white, 0.9, alpha: 0.6);
    canvas.restore();
  }

  // ---------------------------------------------------------------------
  // Palace + racer
  // ---------------------------------------------------------------------

  void _palaceScene(Canvas canvas, Size size, _Theme theme) {
    final groundY = size.height * 0.845;
    _palaceBody(canvas, size, theme, size.height * 0.80);
    _groundBase(canvas, size, theme, groundY);
    _car(canvas, size, theme, const Color(0xFFC62828), groundY);
    _groundSheen(canvas, size, theme, groundY);
  }

  void _palaceBody(Canvas canvas, Size size, _Theme theme, double baseY) {
    final reveal = _seg(0, 0.45, Curves.easeOutExpo);
    final cx = size.width / 2;
    final u = size.width / 100;
    canvas.save();
    canvas.translate(0, (1 - reveal) * size.height * 0.03);
    _bloom(canvas, Offset(cx, baseY - 46 * u), 58 * u, theme.glow, 0.20);
    // Side wings.
    for (final side in [-1.0, 1.0]) {
      _palaceWing(canvas, cx + side * 36 * u, baseY, 30 * u, 30 * u, theme);
    }
    // Main hall walls.
    final hall = Rect.fromLTWH(cx - 34 * u, baseY - 38 * u, 68 * u, 38 * u);
    canvas.drawRect(
      hall,
      _grad(
        hall,
        [
          const Color(0xFF4A1420),
          const Color(0xFF33101C),
          const Color(0xFF1C0812),
        ],
        stops: const [0, 0.6, 1],
      ),
    );
    // Glowing doorways between columns.
    for (var i = -3; i <= 3; i++) {
      if (i == 0) continue;
      _archedWindow(
        canvas,
        Offset(cx + i * 9.4 * u, baseY - 15 * u),
        5.6 * u,
        24 * u,
        const Color(0xFFFFB74D),
      );
    }
    _archedWindow(
      canvas,
      Offset(cx, baseY - 16 * u),
      8.4 * u,
      30 * u,
      const Color(0xFFFFD98A),
    );
    // Columns with cylindrical shading and gold capitals.
    for (var i = -3; i <= 3; i++) {
      final x = cx + (i * 9.4 + 4.7) * u;
      final col = Rect.fromLTWH(x - 1.7 * u, baseY - 36 * u, 3.4 * u, 36 * u);
      canvas.drawRect(
        col,
        _grad(
          col,
          [
            const Color(0xFF5C0E14),
            const Color(0xFFB03A2E),
            const Color(0xFF3D0A10),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0, 0.42, 1],
        ),
      );
      canvas.drawRect(
        Rect.fromLTWH(x - 2.3 * u, baseY - 38 * u, 4.6 * u, 2.4 * u),
        Paint()..color = const Color(0xFFD4AF37),
      );
      canvas.drawRect(
        Rect.fromLTWH(x - 2.3 * u, baseY - 2.2 * u, 4.6 * u, 2.2 * u),
        Paint()..color = const Color(0xFF8A6A1F),
      );
    }
    // Tiered curved roofs.
    _palaceRoof(canvas, cx, baseY - 38 * u, 84 * u, 13 * u, theme);
    _palaceRoof(canvas, cx, baseY - 52 * u, 58 * u, 11 * u, theme);
    _palaceRoof(canvas, cx, baseY - 64 * u, 34 * u, 9 * u, theme);
    // Ridge finial.
    _bloom(canvas, Offset(cx, baseY - 76 * u), 9 * u, theme.accent, 0.4);
    canvas.drawCircle(
      Offset(cx, baseY - 74.5 * u),
      2.2 * u,
      _grad(
        Rect.fromCircle(center: Offset(cx, baseY - 74.5 * u), radius: 2.2 * u),
        [
          const Color(0xFFFFF3C4),
          const Color(0xFFD4AF37),
          const Color(0xFF8A5A00),
        ],
      ),
    );
    _line(
      canvas,
      Offset(cx, baseY - 76.5 * u),
      Offset(cx, baseY - 80 * u),
      const Color(0xFFFFD98A),
      1.1 * u,
    );
    // Hanging lanterns under the main eaves.
    for (var i = -4; i <= 4; i++) {
      if (i == 0) continue;
      final sway = math.sin(t * math.pi * 2 + i * 1.3) * 0.8 * u;
      final top = Offset(cx + i * 9.5 * u, baseY - 40 * u);
      final lamp = top + Offset(sway, 6.5 * u);
      _line(
        canvas,
        top,
        lamp + Offset(0, -2.6 * u),
        Colors.black,
        0.8,
        alpha: 0.6,
      );
      _bloom(canvas, lamp, 7.5 * u, const Color(0xFFFF7043), 0.4);
      final lampRect = Rect.fromCenter(
        center: lamp,
        width: 5.4 * u,
        height: 6.4 * u,
      );
      canvas.drawOval(
        lampRect,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.3, -0.3),
            colors: const [
              Color(0xFFFFE0B2),
              Color(0xFFFF7043),
              Color(0xFFBF360C),
            ],
            stops: const [0, 0.55, 1],
          ).createShader(lampRect),
      );
      for (var rib = -1; rib <= 1; rib++) {
        canvas.drawArc(
          Rect.fromCenter(
            center: lamp,
            width: (5.4 - rib.abs() * 2.2) * u,
            height: 6.4 * u,
          ),
          -math.pi / 2,
          math.pi,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.7
            ..color = const Color(0xFF7A1F08).withValues(alpha: 0.55),
        );
      }
      _line(
        canvas,
        lamp + Offset(0, 3.2 * u),
        lamp + Offset(sway * 0.4, 6.4 * u),
        const Color(0xFFFFD54F),
        0.9 * u,
        alpha: 0.85,
      );
    }
    // Stone platform and steps.
    final platform = Rect.fromLTWH(cx - 46 * u, baseY, 92 * u, 3.4 * u);
    canvas.drawRect(
      platform,
      _grad(platform, [const Color(0xFF6A5A52), const Color(0xFF2E2422)]),
    );
    for (var i = 0; i < 3; i++) {
      final step = Rect.fromCenter(
        center: Offset(cx, baseY + (4.6 + i * 2.2) * u),
        width: (44 + i * 12) * u,
        height: 2.1 * u,
      );
      canvas.drawRect(
        step,
        _grad(step, [const Color(0xFF7A6A60), const Color(0xFF332A28)]),
      );
    }
    canvas.restore();
    _hazeBand(canvas, size, theme, (baseY / size.height) - 0.10, 0.16, 0.13);
  }

  void _palaceWing(
    Canvas canvas,
    double cx,
    double baseY,
    double w,
    double h,
    _Theme theme,
  ) {
    final u = w / 30;
    final wall = Rect.fromLTWH(cx - w / 2, baseY - h, w, h);
    canvas.drawRect(
      wall,
      _grad(wall, [const Color(0xFF3A1018), const Color(0xFF1C0812)]),
    );
    for (var i = -1; i <= 1; i++) {
      _archedWindow(
        canvas,
        Offset(cx + i * 9 * u, baseY - h * 0.42),
        4.6 * u,
        15 * u,
        const Color(0xFFFFB74D),
      );
    }
    _palaceRoof(canvas, cx, baseY - h, w * 1.28, 9 * u, theme);
  }

  /// Curved tiled roof with upturned eaves, tile ribs and a gold ridge.
  void _palaceRoof(
    Canvas canvas,
    double cx,
    double eaveY,
    double w,
    double h,
    _Theme theme,
  ) {
    final ridgeY = eaveY - h;
    final roof = Path()
      ..moveTo(cx - w / 2, eaveY - h * 0.30)
      ..quadraticBezierTo(
        cx - w * 0.30,
        eaveY - h * 0.06,
        cx - w * 0.20,
        ridgeY,
      )
      ..lineTo(cx + w * 0.20, ridgeY)
      ..quadraticBezierTo(
        cx + w * 0.30,
        eaveY - h * 0.06,
        cx + w / 2,
        eaveY - h * 0.30,
      )
      ..quadraticBezierTo(cx + w * 0.28, eaveY + h * 0.16, cx, eaveY + h * 0.10)
      ..quadraticBezierTo(
        cx - w * 0.28,
        eaveY + h * 0.16,
        cx - w / 2,
        eaveY - h * 0.30,
      )
      ..close();
    final rect = Rect.fromLTWH(cx - w / 2, ridgeY, w, h * 1.3);
    canvas.drawPath(
      roof,
      _grad(
        rect,
        [
          const Color(0xFF6E1F2A),
          const Color(0xFF3D101C),
          const Color(0xFF18060E),
        ],
        stops: const [0, 0.55, 1],
      ),
    );
    canvas.save();
    canvas.clipPath(roof);
    for (var i = -10; i <= 10; i++) {
      final x = cx + i * w / 22;
      _line(
        canvas,
        Offset(x, ridgeY + h * 0.1),
        Offset(cx + i * w / 17, eaveY + h * 0.12),
        Colors.black,
        1,
        alpha: 0.28,
      );
      _line(
        canvas,
        Offset(x + 1.2, ridgeY + h * 0.1),
        Offset(cx + i * w / 17 + 1.2, eaveY + h * 0.12),
        const Color(0xFFFF9E80),
        0.7,
        alpha: 0.12,
      );
    }
    canvas.restore();
    // Gold ridge beam and eave trim.
    _line(
      canvas,
      Offset(cx - w * 0.21, ridgeY),
      Offset(cx + w * 0.21, ridgeY),
      const Color(0xFFD4AF37),
      h * 0.13,
    );
    for (final side in [-1.0, 1.0]) {
      canvas.drawCircle(
        Offset(cx + side * w * 0.21, ridgeY - h * 0.08),
        h * 0.13,
        Paint()..color = const Color(0xFFD4AF37),
      );
    }
    canvas.drawPath(
      roof,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFFFD98A).withValues(alpha: 0.35),
    );
  }

  // ---------------------------------------------------------------------
  // Dragon throne hall
  // ---------------------------------------------------------------------

  void _throneScene(Canvas canvas, Size size, _Theme theme) {
    final groundY = size.height * 0.82;
    _throneHall(canvas, size, theme, groundY);
    _groundBase(canvas, size, theme, groundY);
    _throneBody(canvas, size, theme, groundY);
    _reflect(
      canvas,
      size,
      groundY,
      0.32,
      () => _throneBody(canvas, size, theme, groundY),
    );
    _groundSheen(canvas, size, theme, groundY);
    _dragon(canvas, size, theme, small: true, cyFactor: 0.235);
  }

  void _throneHall(Canvas canvas, Size size, _Theme theme, double groundY) {
    final cx = size.width / 2;
    final u = size.width / 100;
    // Great arch backdrop with a warm radial glow.
    final archRect = Rect.fromLTWH(
      cx - 38 * u,
      size.height * 0.10,
      76 * u,
      groundY - size.height * 0.10,
    );
    final arch = Path()
      ..moveTo(archRect.left, archRect.bottom)
      ..lineTo(archRect.left, archRect.top + 38 * u)
      ..arcToPoint(
        Offset(archRect.right, archRect.top + 38 * u),
        radius: Radius.circular(38 * u),
      )
      ..lineTo(archRect.right, archRect.bottom)
      ..close();
    canvas.drawPath(
      arch,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, 0.25),
          radius: 0.95,
          colors: const [
            Color(0xFF7A1F14),
            Color(0xFF3D0A10),
            Color(0xFF14040A),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(archRect),
    );
    for (final inset in [0.0, 2.6]) {
      canvas.drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = inset == 0 ? 2.2 * u : 0.8 * u
          ..color = const Color(
            0xFFD4AF37,
          ).withValues(alpha: inset == 0 ? 0.75 : 0.4),
      );
      if (inset == 0) {
        canvas.save();
        canvas.translate(cx, archRect.center.dy);
        canvas.scale(0.93, 0.965);
        canvas.translate(-cx, -archRect.center.dy);
      }
    }
    canvas.restore();
    // Velvet curtains with folded shading.
    for (final side in [-1.0, 1.0]) {
      final x0 = cx + side * 47 * u;
      final curtain = Path()
        ..moveTo(x0, size.height * 0.06)
        ..quadraticBezierTo(
          cx + side * 33 * u,
          size.height * 0.30,
          cx + side * 40 * u,
          groundY,
        )
        ..lineTo(cx + side * 50 * u, groundY)
        ..lineTo(cx + side * 50 * u, size.height * 0.06)
        ..close();
      final rect = Rect.fromLTRB(
        math.min(x0, cx + side * 50 * u),
        size.height * 0.06,
        math.max(x0, cx + side * 50 * u),
        groundY,
      );
      canvas.drawPath(
        curtain,
        _grad(
          rect,
          [
            const Color(0xFF2B050C),
            const Color(0xFF7A1424),
            const Color(0xFF2B050C),
            const Color(0xFF5C0E1C),
            const Color(0xFF1A0308),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0, 0.3, 0.55, 0.8, 1],
        ),
      );
      canvas.save();
      canvas.clipPath(curtain);
      for (var i = 0; i < 6; i++) {
        final fx = cx + side * (36 + i * 2.6) * u;
        _line(
          canvas,
          Offset(fx, size.height * 0.06),
          Offset(fx + side * 3 * u, groundY),
          Colors.black,
          1.4 * u,
          alpha: 0.30,
          blur: 1.5,
        );
      }
      canvas.restore();
      // Gold tie-back.
      _bloom(
        canvas,
        Offset(cx + side * 41 * u, size.height * 0.52),
        5 * u,
        theme.accent,
        0.35,
      );
      canvas.drawCircle(
        Offset(cx + side * 41 * u, size.height * 0.52),
        1.8 * u,
        Paint()..color = const Color(0xFFD4AF37),
      );
    }
    // Stone pillars framing the hall.
    for (final side in [-1.0, 1.0]) {
      final x = cx + side * 46.5 * u;
      final col = Rect.fromLTWH(x - 3.4 * u, 0, 6.8 * u, groundY);
      canvas.drawRect(
        col,
        _grad(
          col,
          [
            const Color(0xFF12060C),
            const Color(0xFF4A2E36),
            const Color(0xFF1C0A12),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0, 0.45, 1],
        ),
      );
      for (final fy in [0.16, 0.78]) {
        canvas.drawRect(
          Rect.fromLTWH(x - 4.2 * u, size.height * fy, 8.4 * u, 2.6 * u),
          _grad(
            Rect.fromLTWH(x - 4.2 * u, size.height * fy, 8.4 * u, 2.6 * u),
            [const Color(0xFFFFE082), const Color(0xFF8A5A00)],
          ),
        );
      }
    }
  }

  void _throneBody(Canvas canvas, Size size, _Theme theme, double baseY) {
    final rise = _seg(0.02, 0.42, Curves.easeOutExpo);
    final cx = size.width / 2;
    final u = size.width / 100;
    canvas.save();
    canvas.translate(0, (1 - rise) * size.height * 0.035);
    _bloom(canvas, Offset(cx, baseY - 38 * u), 46 * u, theme.glow, 0.22);
    // Steps and carpet.
    for (var i = 0; i < 3; i++) {
      final step = Rect.fromCenter(
        center: Offset(cx, baseY - (2 + i * 3.1) * u),
        width: (76 - i * 13) * u,
        height: 3.2 * u,
      );
      canvas.drawRect(
        step,
        _grad(step, [const Color(0xFF5A4448), const Color(0xFF211216)]),
      );
      _line(
        canvas,
        step.topLeft,
        step.topRight,
        const Color(0xFFFFD98A),
        0.8,
        alpha: 0.35,
      );
    }
    final carpet = _poly([
      Offset(cx - 11 * u, baseY - 11 * u),
      Offset(cx + 11 * u, baseY - 11 * u),
      Offset(cx + 17 * u, baseY + 6 * u),
      Offset(cx - 17 * u, baseY + 6 * u),
    ]);
    canvas.drawPath(
      carpet,
      _grad(Rect.fromLTWH(cx - 17 * u, baseY - 11 * u, 34 * u, 17 * u), [
        const Color(0xFF8E1414),
        const Color(0xFF4A0A10),
      ]),
    );
    canvas.drawPath(
      carpet,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9 * u
        ..color = const Color(0xFFD4AF37).withValues(alpha: 0.7),
    );
    // Throne back: gilded pointed-arch frame, tufted crimson velvet.
    final backRect = Rect.fromLTWH(cx - 20 * u, baseY - 72 * u, 40 * u, 60 * u);
    Path backPath(double inset) {
      final r = backRect.deflate(inset);
      return Path()
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.left, r.top + 20 * u)
        ..quadraticBezierTo(r.left + 2 * u, r.top + 4 * u, cx, r.top)
        ..quadraticBezierTo(
          r.right - 2 * u,
          r.top + 4 * u,
          r.right,
          r.top + 20 * u,
        )
        ..lineTo(r.right, r.bottom)
        ..close();
    }

    canvas.drawPath(
      backPath(0),
      _grad(
        backRect,
        [
          const Color(0xFFFFE082),
          const Color(0xFFD4AF37),
          const Color(0xFF8A5A00),
          const Color(0xFF5C3A00),
        ],
        stops: const [0, 0.35, 0.75, 1],
      ),
    );
    canvas.drawPath(
      backPath(3.2 * u),
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 1.0,
          colors: const [
            Color(0xFFB71C2E),
            Color(0xFF7A1020),
            Color(0xFF38060F),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(backRect),
    );
    // Tufting: diamond stitch lines and button highlights.
    canvas.save();
    canvas.clipPath(backPath(3.2 * u));
    for (var i = -6; i <= 6; i++) {
      _line(
        canvas,
        Offset(cx + i * 6 * u, baseY - 72 * u),
        Offset(cx + (i + 5) * 6 * u, baseY - 12 * u),
        Colors.black,
        0.8,
        alpha: 0.22,
      );
      _line(
        canvas,
        Offset(cx + i * 6 * u, baseY - 72 * u),
        Offset(cx + (i - 5) * 6 * u, baseY - 12 * u),
        Colors.black,
        0.8,
        alpha: 0.22,
      );
    }
    for (var row = 0; row < 6; row++) {
      for (var colI = -2; colI <= 2; colI++) {
        final p = Offset(
          cx + (colI * 7 + (row.isOdd ? 3.5 : 0)) * u,
          baseY - (62 - row * 8.5) * u,
        );
        canvas.drawCircle(
          p,
          0.85 * u,
          Paint()..color = Colors.black.withValues(alpha: 0.45),
        );
        canvas.drawCircle(
          p + Offset(-0.3 * u, -0.3 * u),
          0.35 * u,
          Paint()..color = const Color(0xFFFFCDD2).withValues(alpha: 0.7),
        );
      }
    }
    // Velvet sheen sweeping slowly.
    final sheenX = cx + math.sin(t * math.pi * 2 * 0.5) * 12 * u;
    _line(
      canvas,
      Offset(sheenX - 8 * u, baseY - 70 * u),
      Offset(sheenX + 8 * u, baseY - 14 * u),
      Colors.white,
      7 * u,
      alpha: 0.07,
      blur: 6,
    );
    canvas.restore();
    // Crest: crown spikes and a glowing ruby.
    for (var i = -2; i <= 2; i++) {
      final spikeH = (7 - i.abs() * 1.6) * u;
      canvas.drawPath(
        _poly([
          Offset(cx + (i * 5.4 - 2.2) * u, baseY - 70 * u),
          Offset(cx + i * 5.4 * u, baseY - 70 * u - spikeH),
          Offset(cx + (i * 5.4 + 2.2) * u, baseY - 70 * u),
        ]),
        _grad(Rect.fromLTWH(cx - 14 * u, baseY - 78 * u, 28 * u, 9 * u), [
          const Color(0xFFFFF3C4),
          const Color(0xFFB8860B),
        ]),
      );
      canvas.drawCircle(
        Offset(cx + i * 5.4 * u, baseY - 70 * u - spikeH - 0.8 * u),
        1.1 * u,
        Paint()..color = const Color(0xFFFFE082),
      );
    }
    final ruby = Offset(cx, baseY - 66 * u);
    _bloom(canvas, ruby, 8 * u, const Color(0xFFFF1744), 0.55);
    canvas.drawPath(
      _poly([
        ruby + Offset(0, -3 * u),
        ruby + Offset(2.3 * u, 0),
        ruby + Offset(0, 3.6 * u),
        ruby + Offset(-2.3 * u, 0),
      ]),
      _grad(Rect.fromCircle(center: ruby, radius: 3.4 * u), [
        const Color(0xFFFF8A80),
        const Color(0xFFD50000),
        const Color(0xFF5C0000),
      ]),
    );
    // Armrests with scroll ends and carved supports.
    for (final side in [-1.0, 1.0]) {
      final armY = baseY - 30 * u;
      final arm = Path()
        ..moveTo(cx + side * 17 * u, armY + 4 * u)
        ..quadraticBezierTo(
          cx + side * 27 * u,
          armY - 3 * u,
          cx + side * 29 * u,
          armY + 3 * u,
        )
        ..quadraticBezierTo(
          cx + side * 30 * u,
          armY + 9 * u,
          cx + side * 24 * u,
          armY + 8 * u,
        );
      canvas.drawPath(
        arm,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.6 * u
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFB8860B),
      );
      canvas.drawPath(
        arm,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * u
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFFFE082).withValues(alpha: 0.8),
      );
      canvas.drawCircle(
        Offset(cx + side * 26.5 * u, armY + 5.5 * u),
        2.6 * u,
        Paint()..color = const Color(0xFFD4AF37),
      );
      final support = Rect.fromLTWH(
        cx + side * 24 * u - 2.6 * u,
        armY + 7 * u,
        5.2 * u,
        15 * u,
      );
      canvas.drawRect(
        support,
        _grad(
          support,
          [
            const Color(0xFF8A5A00),
            const Color(0xFFFFD54F),
            const Color(0xFF6D4300),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: const [0, 0.45, 1],
        ),
      );
    }
    // Seat cushion and gilded front panel.
    final seat = _poly([
      Offset(cx - 19 * u, baseY - 24 * u),
      Offset(cx + 19 * u, baseY - 24 * u),
      Offset(cx + 22 * u, baseY - 16 * u),
      Offset(cx - 22 * u, baseY - 16 * u),
    ]);
    canvas.drawPath(
      seat,
      _grad(Rect.fromLTWH(cx - 22 * u, baseY - 24 * u, 44 * u, 8 * u), [
        const Color(0xFFC62828),
        const Color(0xFF6E0E18),
      ]),
    );
    final panel = Rect.fromLTWH(cx - 22 * u, baseY - 16 * u, 44 * u, 6 * u);
    canvas.drawRect(
      panel,
      _grad(
        panel,
        [
          const Color(0xFFFFE082),
          const Color(0xFFB8860B),
          const Color(0xFF5C3A00),
        ],
        stops: const [0, 0.5, 1],
      ),
    );
    for (var i = -3; i <= 3; i++) {
      canvas.drawCircle(
        Offset(cx + i * 6 * u, baseY - 13 * u),
        1.7 * u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8 * u
          ..color = const Color(0xFF5C3A00).withValues(alpha: 0.75),
      );
    }
    // Braziers with flickering flames.
    for (final side in [-1.0, 1.0]) {
      final bx = cx + side * 34 * u;
      final by = baseY - 12 * u;
      _line(
        canvas,
        Offset(bx, by + 2 * u),
        Offset(bx, baseY - 2 * u),
        const Color(0xFF8A5A00),
        1.8 * u,
      );
      _line(
        canvas,
        Offset(bx - 3.4 * u, baseY - 2 * u),
        Offset(bx + 3.4 * u, baseY - 2 * u),
        const Color(0xFF8A5A00),
        1.4 * u,
      );
      final bowl = Path()
        ..moveTo(bx - 5.4 * u, by)
        ..quadraticBezierTo(bx, by + 5.4 * u, bx + 5.4 * u, by)
        ..close();
      canvas.drawPath(
        bowl,
        _grad(Rect.fromLTWH(bx - 5.4 * u, by, 10.8 * u, 5.4 * u), [
          const Color(0xFFFFD54F),
          const Color(0xFF6D4300),
        ]),
      );
      final flicker = 1 + math.sin(t * 23 + side * 4) * 0.14;
      _bloom(
        canvas,
        Offset(bx, by - 4 * u),
        13 * u,
        const Color(0xFFFF7043),
        0.42,
      );
      for (final layer in [
        (4.4, const Color(0xFFFF6D00)),
        (3.1, const Color(0xFFFFA726)),
        (1.8, const Color(0xFFFFF3C4)),
      ]) {
        final fw = layer.$1 * u;
        final fh = layer.$1 * 2.5 * u * flicker;
        final flame = Path()
          ..moveTo(bx - fw, by)
          ..quadraticBezierTo(bx - fw * 0.7, by - fh * 0.55, bx, by - fh)
          ..quadraticBezierTo(bx + fw * 0.7, by - fh * 0.55, bx + fw, by)
          ..quadraticBezierTo(bx, by + fh * 0.14, bx - fw, by)
          ..close();
        canvas.drawPath(
          flame,
          Paint()..color = layer.$2.withValues(alpha: 0.88),
        );
      }
      // Rising embers.
      for (var i = 0; i < 6; i++) {
        final p = (t * 0.7 + _rand(i + (side > 0 ? 2601 : 2501))) % 1.0;
        canvas.drawCircle(
          Offset(bx + math.sin(p * 9 + i) * 3.4 * u, by - 6 * u - p * 20 * u),
          (1 - p) * 0.9 * u + 0.3,
          Paint()
            ..color = const Color(0xFFFFB74D).withValues(alpha: (1 - p) * 0.8),
        );
      }
    }
    canvas.restore();
  }

  // ---------------------------------------------------------------------
  // Crystal moon + racer
  // ---------------------------------------------------------------------

  void _moonScene(Canvas canvas, Size size, _Theme theme) {
    final groundY = size.height * 0.845;
    _moon(canvas, size, theme);
    // Crystal shards rising from the ridge.
    final u = size.width / 100;
    for (var i = 0; i < 6; i++) {
      final x = size.width * (0.05 + i * 0.075);
      _crystalShard(
        canvas,
        Offset(x, groundY + 2 * u),
        (3.6 - i * 0.3) * u,
        (13 + _rand(i + 2701) * 13) * u,
        theme,
        tilt: -0.14 + _rand(i + 2801) * 0.28,
      );
    }
    for (var i = 0; i < 3; i++) {
      _crystalShard(
        canvas,
        Offset(size.width * (0.86 + i * 0.055), groundY + 2 * u),
        3.2 * u,
        (10 + i * 5) * u,
        theme,
        tilt: 0.12 - i * 0.1,
      );
    }
    _groundBase(canvas, size, theme, groundY);
    _car(canvas, size, theme, const Color(0xFF6A3DF0), groundY);
    _groundSheen(canvas, size, theme, groundY);
  }

  void _moon(Canvas canvas, Size size, _Theme theme) {
    final reveal = _seg(0, 0.5, Curves.easeOutExpo);
    final center = Offset(
      size.width * 0.70,
      size.height * (0.30 - 0.05 * reveal),
    );
    final r = size.width * 0.195;
    _bloom(canvas, center, r * 2.6, theme.glow, 0.30);
    _bloom(canvas, center, r * 1.5, theme.accent, 0.28);
    final disc = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.42),
          radius: 1.25,
          colors: const [
            Color(0xFFF4F0FF),
            Color(0xFFDCD2F2),
            Color(0xFFA794D6),
            Color(0xFF6E5AA8),
          ],
          stops: const [0, 0.45, 0.78, 1],
        ).createShader(disc),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(disc));
    // Maria: broad soft darker plains.
    for (var i = 0; i < 7; i++) {
      final p =
          center +
          Offset(
            (_rand(i + 2901) - 0.55) * r * 1.15,
            (_rand(i + 3001) - 0.5) * r * 1.15,
          );
      _bloom(
        canvas,
        p,
        r * (0.22 + _rand(i + 3101) * 0.30),
        const Color(0xFF8E7CC4),
        0.30,
      );
    }
    // Craters: shadowed bowl with a lit rim.
    for (var i = 0; i < 11; i++) {
      final angle = _rand(i + 3201) * math.pi * 2;
      final dist = math.sqrt(_rand(i + 3301)) * r * 0.82;
      final p = center + Offset(math.cos(angle), math.sin(angle)) * dist;
      final cr = r * (0.045 + _rand(i + 3401) * 0.11);
      canvas.drawCircle(
        p,
        cr,
        Paint()..color = const Color(0xFF6E5AA8).withValues(alpha: 0.18),
      );
      canvas.drawArc(
        Rect.fromCircle(center: p, radius: cr),
        math.pi * 0.75,
        math.pi * 0.95,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, cr * 0.20)
          ..color = Colors.white.withValues(alpha: 0.55),
      );
      canvas.drawArc(
        Rect.fromCircle(center: p, radius: cr * 0.92),
        -math.pi * 0.25,
        math.pi * 0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.7, cr * 0.16)
          ..color = const Color(0xFF4A3A7A).withValues(alpha: 0.45),
      );
    }
    // Terminator shadow sweeping the lower-right limb.
    _bloom(
      canvas,
      center + Offset(r * 0.78, r * 0.55),
      r * 1.05,
      const Color(0xFF2A1A5E),
      0.42,
    );
    canvas.restore();
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.65),
    );
    // Thin orbital ring with a travelling bead of light.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.32);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 3.1, height: r * 0.86),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = theme.accent.withValues(alpha: 0.4),
    );
    final beadAngle = t * math.pi * 2 * 0.7;
    final bead = Offset(
      math.cos(beadAngle) * r * 1.55,
      math.sin(beadAngle) * r * 0.43,
    );
    _bloom(canvas, bead, r * 0.22, theme.accent, 0.7);
    canvas.drawCircle(bead, r * 0.045, Paint()..color = Colors.white);
    canvas.restore();
  }

  // ---------------------------------------------------------------------
  // Royal gold vault
  // ---------------------------------------------------------------------

  void _vaultScene(Canvas canvas, Size size, _Theme theme) {
    final groundY = size.height * 0.84;
    final center = Offset(size.width / 2, size.height * 0.415);
    final r = size.width * 0.335;
    // Riveted steel wall panels behind the door.
    final wall = Rect.fromLTWH(
      size.width * 0.04,
      size.height * 0.07,
      size.width * 0.92,
      groundY - size.height * 0.07,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(wall, Radius.circular(size.width * 0.04)),
      _grad(
        wall,
        [
          const Color(0xFF2A2438),
          const Color(0xFF171224),
          const Color(0xFF0B0818),
        ],
        stops: const [0, 0.55, 1],
      ),
    );
    for (var i = 1; i < 4; i++) {
      final x = wall.left + wall.width * i / 4;
      _line(
        canvas,
        Offset(x, wall.top),
        Offset(x, wall.bottom),
        Colors.black,
        1.4,
        alpha: 0.5,
      );
      _line(
        canvas,
        Offset(x + 1.4, wall.top),
        Offset(x + 1.4, wall.bottom),
        Colors.white,
        0.8,
        alpha: 0.08,
      );
    }
    for (var i = 0; i < 28; i++) {
      final edge = i % 4;
      final f = (i ~/ 4) / 6;
      final p = switch (edge) {
        0 => Offset(wall.left + 10 + f * (wall.width - 20), wall.top + 10),
        1 => Offset(wall.left + 10 + f * (wall.width - 20), wall.bottom - 10),
        2 => Offset(wall.left + 10, wall.top + 10 + f * (wall.height - 20)),
        _ => Offset(wall.right - 10, wall.top + 10 + f * (wall.height - 20)),
      };
      canvas.drawCircle(
        p,
        2.6,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: const [Color(0xFFFFE082), Color(0xFF8A5A00)],
          ).createShader(Rect.fromCircle(center: p, radius: 2.6)),
      );
    }
    _vaultDoor(canvas, size, theme, center, r);
    _groundBase(canvas, size, theme, groundY);
    // Light spilling from the vault across the floor.
    final spill = _poly([
      Offset(center.dx - r * 0.55, groundY),
      Offset(center.dx + r * 0.55, groundY),
      Offset(center.dx + r * 1.05, size.height),
      Offset(center.dx - r * 1.05, size.height),
    ]);
    canvas.drawPath(
      spill,
      _grad(Rect.fromLTRB(0, groundY, size.width, size.height), [
        theme.glow.withValues(alpha: 0.30),
        theme.glow.withValues(alpha: 0),
      ]),
    );
    _goldBars(canvas, size, theme, groundY);
    _coinRain(canvas, size, theme, front: true);
    _groundSheen(canvas, size, theme, groundY);
  }

  void _vaultDoor(
    Canvas canvas,
    Size size,
    _Theme theme,
    Offset center,
    double r,
  ) {
    final open = _seg(0.10, 0.52, Curves.easeOutExpo);
    _bloom(canvas, center, r * 1.9, theme.glow, 0.20 + 0.22 * open);
    // Outer frame ring: brushed metal sweep.
    final frameRect = Rect.fromCircle(center: center, radius: r * 1.10);
    canvas.drawCircle(
      center,
      r * 1.10,
      Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(t * 0.22),
          colors: const [
            Color(0xFF4A3200),
            Color(0xFFD4AF37),
            Color(0xFF6D4C00),
            Color(0xFFFFF3C4),
            Color(0xFF8A5A00),
            Color(0xFF4A3200),
          ],
        ).createShader(frameRect),
    );
    canvas.drawCircle(
      center,
      r * 1.005,
      Paint()..color = const Color(0xFF241A08),
    );
    // Frame bolts.
    for (var i = 0; i < 16; i++) {
      final angle = i / 16 * math.pi * 2;
      final p = center + Offset(math.cos(angle), math.sin(angle)) * r * 1.055;
      final br = r * 0.032;
      canvas.drawCircle(
        p,
        br,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.4, -0.4),
            colors: const [
              Color(0xFFFFF3C4),
              Color(0xFFD4AF37),
              Color(0xFF6D4300),
            ],
          ).createShader(Rect.fromCircle(center: p, radius: br)),
      );
      _line(
        canvas,
        p + Offset(math.cos(angle + 0.7), math.sin(angle + 0.7)) * br * 0.7,
        p - Offset(math.cos(angle + 0.7), math.sin(angle + 0.7)) * br * 0.7,
        const Color(0xFF4A3200),
        br * 0.34,
        alpha: 0.8,
      );
    }
    // Door disc with concentric grooves and brushed arcs.
    final doorRect = Rect.fromCircle(center: center, radius: r);
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(-t * 0.14 + 0.6),
          colors: const [
            Color(0xFF8A5A00),
            Color(0xFFFFD54F),
            Color(0xFFB8860B),
            Color(0xFFFFF3C4),
            Color(0xFF7A4E00),
            Color(0xFF8A5A00),
          ],
        ).createShader(doorRect),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(doorRect));
    _bloom(
      canvas,
      center + Offset(-r * 0.4, -r * 0.45),
      r * 0.9,
      Colors.white,
      0.20,
    );
    _bloom(
      canvas,
      center + Offset(r * 0.55, r * 0.6),
      r * 0.95,
      const Color(0xFF3A2400),
      0.34,
    );
    for (var i = 0; i < 42; i++) {
      final rr = r * (0.18 + _rand(i + 3501) * 0.80);
      final start = _rand(i + 3601) * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: rr),
        start,
        0.5 + _rand(i + 3701) * 1.4,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = (i.isEven ? Colors.white : Colors.black).withValues(
            alpha: 0.07,
          ),
      );
    }
    canvas.restore();
    for (final f in [0.97, 0.86, 0.66]) {
      canvas.drawCircle(
        center,
        r * f,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.016
          ..color = const Color(0xFF5C3A00).withValues(alpha: 0.65),
      );
      canvas.drawCircle(
        center,
        r * f - r * 0.014,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.008
          ..color = Colors.white.withValues(alpha: 0.35),
      );
    }
    // Locking bolts sliding out of the rim as it opens.
    for (var i = 0; i < 8; i++) {
      final angle = i / 8 * math.pi * 2 + 0.2;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final inner = center + dir * r * (0.80 + open * 0.05);
      final outer = center + dir * r * (0.965 + open * 0.02);
      _line(canvas, inner, outer, const Color(0xFF3A2400), r * 0.055);
      _line(
        canvas,
        inner + Offset(-dir.dy, dir.dx) * r * 0.014,
        outer + Offset(-dir.dy, dir.dx) * r * 0.014,
        const Color(0xFFFFE082),
        r * 0.018,
        alpha: 0.8,
      );
    }
    // The opening: a blazing core with rays, growing as the door unlocks.
    final coreR = r * (0.10 + 0.30 * open);
    for (var i = 0; i < 10; i++) {
      final angle = i / 10 * math.pi * 2 + t * 0.5;
      final len = r * (0.55 + 0.35 * open) * (0.7 + _rand(i + 3801) * 0.5);
      canvas.drawPath(
        _poly([
          center +
              Offset(math.cos(angle - 0.05), math.sin(angle - 0.05)) * coreR,
          center + Offset(math.cos(angle), math.sin(angle)) * len,
          center +
              Offset(math.cos(angle + 0.05), math.sin(angle + 0.05)) * coreR,
        ]),
        Paint()
          ..color = const Color(0xFFFFECB3).withValues(alpha: 0.16 * open)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    _bloom(canvas, center, coreR * 2.6, const Color(0xFFFFD54F), 0.55 * open);
    canvas.drawCircle(
      center,
      coreR,
      Paint()
        ..shader = RadialGradient(
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFFFF3C4),
            Color(0xFFFFB300),
          ],
          stops: const [0, 0.5, 1],
        ).createShader(Rect.fromCircle(center: center, radius: coreR)),
    );
    // Spoked wheel in front, turning as the vault unlocks.
    final wheelR = r * 0.52;
    final turn = open * 2.4 + t * 0.25;
    for (var i = 0; i < 6; i++) {
      final angle = turn + i * math.pi / 3;
      final dir = Offset(math.cos(angle), math.sin(angle));
      final perp = Offset(-dir.dy, dir.dx);
      canvas.drawPath(
        _poly([
          center + dir * r * 0.10 + perp * r * 0.030,
          center + dir * wheelR + perp * r * 0.016,
          center + dir * wheelR - perp * r * 0.016,
          center + dir * r * 0.10 - perp * r * 0.030,
        ]),
        _grad(doorRect, [const Color(0xFFFFE082), const Color(0xFF8A5A00)]),
      );
      canvas.drawCircle(
        center + dir * wheelR,
        r * 0.026,
        Paint()..color = const Color(0xFFD4AF37),
      );
    }
    canvas.drawCircle(
      center,
      wheelR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.045
        ..shader = SweepGradient(
          transform: GradientRotation(turn),
          colors: const [
            Color(0xFF8A5A00),
            Color(0xFFFFF3C4),
            Color(0xFFB8860B),
            Color(0xFF8A5A00),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: wheelR)),
    );
    canvas.drawCircle(
      center,
      r * 0.115,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [
            Color(0xFFFFF3C4),
            Color(0xFFD4AF37),
            Color(0xFF6D4300),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.115)),
    );
    canvas.drawCircle(
      center,
      r * 0.045,
      Paint()..color = const Color(0xFF3A2400),
    );
  }

  /// Stacked gold ingots with bevelled faces in the foreground.
  void _goldBars(Canvas canvas, Size size, _Theme theme, double groundY) {
    final u = size.width / 100;
    void bar(Offset center, double w) {
      final h = w * 0.34;
      final depth = w * 0.20;
      // Top face.
      canvas.drawPath(
        _poly([
          center + Offset(-w / 2 + depth * 0.6, -h / 2),
          center + Offset(w / 2 - depth * 0.6, -h / 2),
          center + Offset(w / 2, -h / 2 + depth * 0.55),
          center + Offset(-w / 2, -h / 2 + depth * 0.55),
        ]),
        _grad(Rect.fromCenter(center: center, width: w, height: h), [
          const Color(0xFFFFF6C9),
          const Color(0xFFFFD54F),
        ]),
      );
      // Front face.
      final front = _poly([
        center + Offset(-w / 2, -h / 2 + depth * 0.55),
        center + Offset(w / 2, -h / 2 + depth * 0.55),
        center + Offset(w / 2 - depth * 0.6, h / 2),
        center + Offset(-w / 2 + depth * 0.6, h / 2),
      ]);
      canvas.drawPath(
        front,
        _grad(
          Rect.fromCenter(center: center, width: w, height: h),
          [
            const Color(0xFFFFC107),
            const Color(0xFFB8860B),
            const Color(0xFF7A5510),
          ],
          stops: const [0, 0.6, 1],
        ),
      );
      // Stamp line and edge highlight.
      _line(
        canvas,
        center + Offset(-w * 0.28, h * 0.08),
        center + Offset(w * 0.28, h * 0.08),
        const Color(0xFF8A5A00),
        1.1,
        alpha: 0.7,
      );
      _line(
        canvas,
        center + Offset(-w / 2, -h / 2 + depth * 0.55),
        center + Offset(w / 2, -h / 2 + depth * 0.55),
        Colors.white,
        1,
        alpha: 0.65,
      );
    }

    final stacks = [(0.16, 3), (0.30, 2), (0.70, 2), (0.84, 3), (0.50, 1)];
    for (final stack in stacks) {
      final cx = size.width * stack.$1;
      for (var level = 0; level < stack.$2; level++) {
        final w = (17 - level * 2.4) * u;
        bar(Offset(cx, groundY + 7.5 * u - level * 4.6 * u), w);
      }
      _bloom(canvas, Offset(cx, groundY + 4 * u), 13 * u, theme.glow, 0.16);
    }
  }

  // ---------------------------------------------------------------------
  // Coins and clouds
  // ---------------------------------------------------------------------

  void _coin(
    Canvas canvas,
    Offset center,
    double r,
    double squish, {
    double alpha = 1,
    double blur = 0,
  }) {
    final rect = Rect.fromCenter(
      center: center,
      width: r * 2 * squish,
      height: r * 2,
    );
    canvas.save();
    if (alpha < 1) {
      canvas.saveLayer(
        rect.inflate(r),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF6C9),
            Color(0xFFFFD54F),
            Color(0xFFB8860B),
            Color(0xFFFFECB3),
            Color(0xFF8A5A00),
          ],
          stops: [0, 0.35, 0.62, 0.85, 1],
        ).createShader(rect)
        ..maskFilter = blur > 0
            ? MaskFilter.blur(BlurStyle.normal, blur)
            : null,
    );
    canvas.drawOval(
      rect.deflate(r * 0.16),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.09)
        ..color = const Color(0xFF8A5A00).withValues(alpha: 0.75),
    );
    // Embossed star, lit from the top-left.
    if (squish > 0.45 && r > 5) {
      Path star(Offset c, double radius) {
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final angle = -math.pi / 2 + i * math.pi / 5;
          final rad = i.isEven ? radius : radius * 0.45;
          final p =
              c + Offset(math.cos(angle) * rad * squish, math.sin(angle) * rad);
          if (i == 0) {
            path.moveTo(p.dx, p.dy);
          } else {
            path.lineTo(p.dx, p.dy);
          }
        }
        return path..close();
      }

      canvas.drawPath(
        star(center + Offset(0, r * 0.05), r * 0.52),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      canvas.drawPath(
        star(center, r * 0.52),
        Paint()..color = const Color(0xFFB8860B).withValues(alpha: 0.85),
      );
    }
    canvas.drawArc(
      rect.deflate(r * 0.07),
      math.pi * 0.95,
      math.pi * 0.75,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.10)
        ..color = Colors.white.withValues(alpha: 0.75),
    );
    if (alpha < 1) canvas.restore();
    canvas.restore();
  }

  void _coinRain(
    Canvas canvas,
    Size size,
    _Theme theme, {
    required bool front,
  }) {
    final count = front ? 20 : 28;
    for (var i = 0; i < count; i++) {
      final seed = i + (front ? 3901 : 0);
      final x = _rand(seed) * size.width + math.sin(t * 4 + i * 1.7) * 8;
      final speed = 0.30 + _rand(seed + 50) * 0.45;
      final y = ((_rand(seed + 60) + t * speed) % 1.08) * size.height;
      final r = (front ? 8.0 : 5.0) + _rand(seed + 70) * (front ? 9 : 6);
      final squish = 0.30 + 0.70 * math.sin(t * 7 + i * 1.3).abs();
      final foregroundBlur = front && i % 5 == 0;
      _coin(
        canvas,
        Offset(x, y),
        r,
        squish,
        alpha: front ? 0.96 : 0.75,
        blur: foregroundBlur ? 2.2 : 0,
      );
      if (front && i % 4 == 0) {
        _bloom(canvas, Offset(x, y), r * 2.4, theme.glow, 0.14);
      }
    }
  }

  void _coinStacks(Canvas canvas, Size size, _Theme theme) {
    final u = size.width / 100;
    final baseY = size.height * 0.925;
    for (var i = 0; i < 8; i++) {
      final cx = size.width * (0.07 + i * 0.123);
      final levels = 2 + (_rand(i + 4101) * 3).round();
      final w = 12.5 * u;
      for (var level = 0; level < levels; level++) {
        final y = baseY - level * 2.5 * u;
        final body = Rect.fromLTWH(cx - w / 2, y - 1.6 * u, w, 2.6 * u);
        canvas.drawRect(
          body,
          _grad(
            body,
            [
              const Color(0xFF8A5A00),
              const Color(0xFFFFD54F),
              const Color(0xFFB8860B),
              const Color(0xFF6D4300),
            ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            stops: const [0, 0.35, 0.7, 1],
          ),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, y - 1.6 * u),
            width: w,
            height: 3.4 * u,
          ),
          _grad(
            Rect.fromCenter(
              center: Offset(cx, y - 1.6 * u),
              width: w,
              height: 3.4 * u,
            ),
            [const Color(0xFFFFF3C4), const Color(0xFFFFC107)],
          ),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(cx, y - 1.6 * u),
            width: w * 0.72,
            height: 2.2 * u,
          ),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0xFF8A5A00).withValues(alpha: 0.6),
        );
      }
      _bloom(
        canvas,
        Offset(cx, baseY - levels * 2.5 * u),
        10 * u,
        theme.glow,
        0.13,
      );
    }
  }

  /// Layered cloud sea: shaded puffs with lit tops and blue-grey bellies.
  void _cloudSea(
    Canvas canvas,
    Size size,
    _Theme theme,
    double baseY,
    double scale,
    double alpha,
    int seed,
  ) {
    for (var row = 0; row < 3; row++) {
      final rowY = baseY + row * size.height * 0.045 * scale;
      final rowAlpha = alpha * (0.55 + row * 0.22);
      for (var i = 0; i < 9; i++) {
        final drift =
            ((_rand(seed + i * 3 + row) + t * (0.012 + row * 0.008)) % 1.25) -
            0.12;
        final cx = drift * size.width;
        final cy = rowY + math.sin(t * 3 + i * 1.8 + row) * 3;
        final w = size.width * (0.20 + _rand(seed + i + 50) * 0.16) * scale;
        final h = w * 0.36;
        for (final puff in [
          (0.0, 0.0, 1.0),
          (-0.30, -0.16, 0.62),
          (0.28, -0.13, 0.68),
          (0.02, -0.30, 0.55),
        ]) {
          final center = Offset(cx + puff.$1 * w, cy + puff.$2 * h);
          final rect = Rect.fromCenter(
            center: center,
            width: w * puff.$3,
            height: h * (0.75 + puff.$3 * 0.45),
          );
          canvas.drawOval(
            rect,
            Paint()
              ..shader = RadialGradient(
                center: const Alignment(-0.25, -0.55),
                radius: 1.05,
                colors: [
                  Colors.white.withValues(alpha: rowAlpha),
                  const Color(0xFFD7E6F7).withValues(alpha: rowAlpha * 0.92),
                  const Color(0xFF7E97BE).withValues(alpha: rowAlpha * 0.75),
                  const Color(0xFF42557A).withValues(alpha: 0),
                ],
                stops: const [0, 0.45, 0.8, 1],
              ).createShader(rect)
              ..maskFilter = MaskFilter.blur(
                BlurStyle.normal,
                (row == 0 ? 5 : 3) * scale,
              ),
          );
        }
        // Warm rim where the dragon's light catches the cloud tops.
        _line(
          canvas,
          Offset(cx - w * 0.32, cy - h * 0.42),
          Offset(cx + w * 0.30, cy - h * 0.46),
          theme.accent,
          2.2,
          alpha: 0.20 * rowAlpha,
          blur: 3,
        );
      }
    }
  }

  // ---------------------------------------------------------------------
  // Dragon: scaled sinuous body, membrane wings, glowing eye
  // ---------------------------------------------------------------------

  void _dragon(
    Canvas canvas,
    Size size,
    _Theme theme, {
    bool small = false,
    required double cyFactor,
  }) {
    final enter = _seg(0, 0.40, Curves.easeOutExpo);
    final scale = small ? 0.58 : 0.82;
    final u = size.width / 100 * scale;
    final cx = size.width * (0.465 + (1 - enter) * 0.62);
    final cy = size.height * cyFactor + math.sin(t * math.pi * 2.4) * 1.6 * u;

    // Spine from head (p=0) to tail (p=1), undulating as it flies.
    const segments = 48;
    final spine = <Offset>[];
    final widths = <double>[];
    for (var i = 0; i <= segments; i++) {
      final p = i / segments;
      final x = cx + (35 - p * 73) * u;
      final y =
          cy +
          math.sin(p * 5.4 - t * 7.5) * (2.5 + 7.5 * p) * u +
          p * p * 11 * u -
          math.pow(1 - p, 3) * 3.5 * u;
      spine.add(Offset(x, y));
      final taper = math.pow(math.sin(math.pi * math.min(p * 1.12, 1.0)), 0.65);
      widths.add((0.7 + 4.9 * taper) * (1 - p * 0.45) * u);
    }
    Offset normalAt(int i) {
      final a = spine[math.max(0, i - 1)];
      final b = spine[math.min(segments, i + 1)];
      final d = b - a;
      final len = d.distance == 0 ? 1.0 : d.distance;
      return Offset(-d.dy / len, d.dx / len);
    }

    // Body silhouette as a tapered ribbon.
    final body = Path();
    for (var i = 0; i <= segments; i++) {
      final p = spine[i] + normalAt(i) * widths[i];
      if (i == 0) {
        body.moveTo(p.dx, p.dy);
      } else {
        body.lineTo(p.dx, p.dy);
      }
    }
    for (var i = segments; i >= 0; i--) {
      final p = spine[i] - normalAt(i) * widths[i];
      body.lineTo(p.dx, p.dy);
    }
    body.close();

    // Halo of light around the whole creature.
    canvas.drawPath(
      body,
      Paint()
        ..color = theme.glow.withValues(alpha: 0.30)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 13 * scale),
    );
    // Far wing, darker and behind the body.
    _dragonWing(
      canvas,
      spine[13] + Offset(-2 * u, -2 * u),
      u * 0.82,
      theme,
      flap: math.sin(t * math.pi * 2.8 + 0.9) * 0.20 - 0.10,
      shade: 0.45,
    );
    // Far legs.
    _dragonLeg(canvas, spine[15] + Offset(0, widths[15] * 0.5), u, theme, 0.4);
    _dragonLeg(canvas, spine[34] + Offset(0, widths[34] * 0.5), u, theme, 0.4);

    // Body fill with a light-to-shadow sweep across its length.
    final bodyRect = Rect.fromLTWH(cx - 40 * u, cy - 16 * u, 80 * u, 34 * u);
    canvas.drawPath(
      body,
      _grad(
        bodyRect,
        [
          _light(theme.main, 0.26),
          _mix(theme.main, theme.deep, 0.16),
          _mix(theme.main, theme.deep, 0.55),
          theme.deep,
        ],
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: const [0, 0.38, 0.72, 1],
      ),
    );
    // Scale texture, belly shading and ridge light, clipped to the body.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(bodyRect.left, cy + 2 * u, bodyRect.width, bodyRect.height),
      _grad(Rect.fromLTWH(bodyRect.left, cy + 2 * u, bodyRect.width, 18 * u), [
        Colors.black.withValues(alpha: 0),
        Colors.black.withValues(alpha: 0.38),
      ]),
    );
    // Pale belly plates along the underside.
    for (var i = 4; i < segments - 2; i += 3) {
      final n = normalAt(i);
      final bellySide = n.dy > 0 ? 1.0 : -1.0;
      final a = spine[i] + n * widths[i] * 0.15 * bellySide;
      final b = spine[i] + n * widths[i] * 0.92 * bellySide;
      _line(canvas, a, b, theme.accent, 1.5 * u, alpha: 0.11);
    }
    // Overlapping scale arcs.
    for (var i = 2; i < segments - 1; i += 2) {
      final n = normalAt(i);
      final top = spine[i] + n * widths[i];
      final bottom = spine[i] - n * widths[i];
      final mid = spine[i] + Offset(2.6 * u, 0);
      final arc = Path()
        ..moveTo(top.dx, top.dy)
        ..quadraticBezierTo(mid.dx, mid.dy, bottom.dx, bottom.dy);
      canvas.drawPath(
        arc,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55 * u
          ..color = Colors.black.withValues(alpha: 0.14),
      );
      canvas.drawPath(
        arc.shift(Offset(0.8 * u, -0.5 * u)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55 * u
          ..color = Colors.white.withValues(alpha: 0.16),
      );
    }
    // Ridge highlight running along the back.
    final ridge = Path();
    for (var i = 0; i <= segments; i += 2) {
      final n = normalAt(i);
      final backSide = n.dy > 0 ? -1.0 : 1.0;
      final p = spine[i] + n * widths[i] * 0.55 * backSide;
      if (i == 0) {
        ridge.moveTo(p.dx, p.dy);
      } else {
        ridge.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      ridge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7 * u
        ..strokeCap = StrokeCap.round
        ..color = theme.accent.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.restore();

    // Dorsal spines: curved fins shrinking toward the tail.
    for (var i = 3; i < segments - 3; i += 3) {
      final p = i / segments;
      final n = normalAt(i);
      final backSide = n.dy > 0 ? -1.0 : 1.0;
      final base = spine[i] + n * widths[i] * 0.82 * backSide;
      final finH = (4.3 * (1 - p * 0.65)) * u;
      final tip = base + Offset(-2.6 * u, -finH);
      final fin = Path()
        ..moveTo(base.dx - 2.4 * u, base.dy + 1.2 * u)
        ..quadraticBezierTo(
          base.dx - 0.6 * u,
          base.dy - finH * 0.7,
          tip.dx,
          tip.dy,
        )
        ..quadraticBezierTo(
          base.dx + 2.8 * u,
          base.dy - finH * 0.35,
          base.dx + 3.0 * u,
          base.dy + 1.4 * u,
        )
        ..close();
      canvas.drawPath(
        fin,
        _grad(
          Rect.fromLTWH(base.dx - 3 * u, base.dy - finH, 6 * u, finH + 2 * u),
          [_light(theme.accent, 0.2), theme.main, theme.deep],
          stops: const [0, 0.55, 1],
        ),
      );
    }
    // Tail fin fan.
    final tail = spine.last;
    for (var lobe = -1; lobe <= 1; lobe++) {
      final fin = Path()
        ..moveTo(tail.dx + 2 * u, tail.dy)
        ..quadraticBezierTo(
          tail.dx - 7 * u,
          tail.dy + lobe * 7 * u - 3 * u,
          tail.dx - 11 * u,
          tail.dy + lobe * 9.5 * u,
        )
        ..quadraticBezierTo(
          tail.dx - 5 * u,
          tail.dy + lobe * 3.5 * u,
          tail.dx + 2 * u,
          tail.dy + 2.4 * u,
        )
        ..close();
      canvas.drawPath(
        fin,
        Paint()
          ..color = _mix(theme.main, theme.deep, 0.35).withValues(alpha: 0.60),
      );
      _line(
        canvas,
        tail,
        tail + Offset(-10.5 * u, lobe * 9 * u),
        theme.accent,
        0.8 * u,
        alpha: 0.6,
      );
    }
    // Near legs over the body.
    _dragonLeg(
      canvas,
      spine[13] + Offset(1 * u, widths[13] * 0.55),
      u,
      theme,
      0,
    );
    _dragonLeg(
      canvas,
      spine[32] + Offset(1 * u, widths[32] * 0.55),
      u,
      theme,
      0,
    );
    // Near wing, large and translucent.
    _dragonWing(
      canvas,
      spine[11] + Offset(0, -widths[11] * 0.4),
      u,
      theme,
      flap: math.sin(t * math.pi * 2.8) * 0.22 - 0.04,
      shade: 0,
    );
    _dragonHead(canvas, spine[0] + Offset(3.5 * u, -0.5 * u), u, theme);
    // Ember trail shed from the body.
    for (var i = 0; i < 22; i++) {
      final p = (t * 0.55 + _rand(i + 4201)) % 1.0;
      final idx = (p * segments).round().clamp(0, segments);
      final pos =
          spine[idx] +
          Offset(-p * 16 * u, (6 + p * 14) * u + math.sin(t * 8 + i) * 2 * u);
      canvas.drawCircle(
        pos,
        (1 - p) * 1.5 * u + 0.4,
        Paint()..color = theme.glow.withValues(alpha: (1 - p) * 0.55),
      );
    }
  }

  /// Membrane wing: arm along the leading edge, finger bones radiating
  /// to a scalloped trailing edge, translucent veined membrane.
  void _dragonWing(
    Canvas canvas,
    Offset shoulder,
    double u,
    _Theme theme, {
    required double flap,
    required double shade,
  }) {
    canvas.save();
    canvas.translate(shoulder.dx, shoulder.dy);
    canvas.rotate(flap);
    final wrist = Offset(-15 * u, -21 * u);
    final tips = [
      Offset(-33 * u, -25 * u),
      Offset(-36 * u, -10 * u),
      Offset(-29 * u, 3 * u),
      Offset(-18 * u, 9 * u),
      Offset(-6 * u, 10 * u),
    ];
    final membrane = Path()
      ..moveTo(3 * u, 3 * u)
      ..quadraticBezierTo(-6 * u, -14 * u, wrist.dx, wrist.dy)
      ..quadraticBezierTo(-25 * u, -27 * u, tips[0].dx, tips[0].dy);
    for (var i = 1; i < tips.length; i++) {
      final prev = tips[i - 1];
      final tip = tips[i];
      final mid = Offset(
        (prev.dx + tip.dx) / 2 + 3.2 * u,
        (prev.dy + tip.dy) / 2 - 1.5 * u,
      );
      membrane.quadraticBezierTo(mid.dx, mid.dy, tip.dx, tip.dy);
    }
    membrane
      ..quadraticBezierTo(-1 * u, 8 * u, 3 * u, 3 * u)
      ..close();
    final rect = Rect.fromLTWH(-37 * u, -28 * u, 41 * u, 39 * u);
    canvas.drawPath(
      membrane,
      _grad(
        rect,
        [
          _mix(theme.main, theme.deep, shade + 0.30).withValues(alpha: 0.42),
          _mix(theme.deep, Colors.black, shade * 0.6).withValues(alpha: 0.78),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
    canvas.save();
    canvas.clipPath(membrane);
    // Membrane sheen and vein shading between the fingers.
    _bloom(canvas, Offset(-18 * u, -14 * u), 17 * u, theme.accent, 0.20);
    for (var i = 0; i < tips.length - 1; i++) {
      final mid = Offset(
        (tips[i].dx + tips[i + 1].dx) / 2,
        (tips[i].dy + tips[i + 1].dy) / 2,
      );
      _line(canvas, wrist, mid, Colors.black, 2.6 * u, alpha: 0.16, blur: 2);
    }
    canvas.restore();
    // Finger bones.
    for (final tip in tips) {
      final bone = Path()
        ..moveTo(wrist.dx, wrist.dy)
        ..quadraticBezierTo(
          (wrist.dx + tip.dx) / 2,
          (wrist.dy + tip.dy) / 2 - 2.2 * u,
          tip.dx,
          tip.dy,
        );
      canvas.drawPath(
        bone,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8 * u
          ..strokeCap = StrokeCap.round
          ..color = _mix(
            theme.main,
            theme.deep,
            shade + 0.48,
          ).withValues(alpha: 0.95),
      );
      canvas.drawPath(
        bone.shift(Offset(0, -0.55 * u)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.5 * u
          ..color = theme.accent.withValues(alpha: 0.32),
      );
    }
    // Arm along the leading edge, tapering to a wrist claw.
    final arm = Path()
      ..moveTo(4.5 * u, 4.5 * u)
      ..quadraticBezierTo(-5 * u, -13 * u, wrist.dx, wrist.dy)
      ..quadraticBezierTo(-24 * u, -26 * u, tips[0].dx, tips[0].dy)
      ..quadraticBezierTo(
        -23 * u,
        -19.5 * u,
        wrist.dx + 1.5 * u,
        wrist.dy + 2.6 * u,
      )
      ..quadraticBezierTo(-4 * u, -9 * u, 5.5 * u, 1.5 * u)
      ..close();
    canvas.drawPath(
      arm,
      _grad(
        rect,
        [_light(theme.main, 0.30), _mix(theme.main, theme.deep, shade + 0.2)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
    final claw = Path()
      ..moveTo(wrist.dx, wrist.dy)
      ..quadraticBezierTo(
        wrist.dx - 1 * u,
        wrist.dy - 5 * u,
        wrist.dx + 2.6 * u,
        wrist.dy - 6.4 * u,
      )
      ..quadraticBezierTo(
        wrist.dx + 1.4 * u,
        wrist.dy - 3 * u,
        wrist.dx + 2.2 * u,
        wrist.dy - 0.6 * u,
      )
      ..close();
    canvas.drawPath(claw, Paint()..color = theme.accent);
    canvas.restore();
  }

  void _dragonLeg(
    Canvas canvas,
    Offset hip,
    double u,
    _Theme theme,
    double shade,
  ) {
    final knee = hip + Offset(-4.5 * u, 7.5 * u);
    final foot = knee + Offset(2.5 * u, 7 * u);
    final color = _mix(theme.main, theme.deep, shade + 0.18);
    canvas.drawPath(
      _poly([
        hip + Offset(-3.2 * u, -1 * u),
        hip + Offset(3.4 * u, -0.5 * u),
        knee + Offset(1.8 * u, 1 * u),
        knee + Offset(-2.0 * u, 1.4 * u),
      ]),
      _grad(
        Rect.fromLTWH(hip.dx - 4 * u, hip.dy - 2 * u, 9 * u, 11 * u),
        [_light(color, 0.22), color, _dark(color, 0.3)],
        stops: const [0, 0.5, 1],
      ),
    );
    _line(canvas, knee, foot, color, 3.0 * u);
    _line(
      canvas,
      knee + Offset(-0.8 * u, 0),
      foot + Offset(-0.8 * u, 0),
      theme.accent,
      0.9 * u,
      alpha: 0.5,
    );
    for (var claw = 0; claw < 3; claw++) {
      final toe = Path()
        ..moveTo(foot.dx - 1 * u, foot.dy)
        ..quadraticBezierTo(
          foot.dx + (1.5 + claw * 2.2) * u,
          foot.dy + 2.2 * u,
          foot.dx + (3.6 + claw * 2.4) * u,
          foot.dy + 3.4 * u,
        );
      canvas.drawPath(
        toe,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1 * u
          ..strokeCap = StrokeCap.round
          ..color = _mix(theme.main, theme.deep, 0.30),
      );
    }
  }

  void _dragonHead(Canvas canvas, Offset head, double u, _Theme theme) {
    canvas.save();
    canvas.translate(head.dx, head.dy);
    canvas.rotate(math.sin(t * math.pi * 2.4 + 0.6) * 0.05);
    // Mane spikes behind the skull.
    for (var i = 0; i < 5; i++) {
      final y = (-5.5 + i * 2.8) * u;
      final spike = Path()
        ..moveTo(-5.5 * u, y)
        ..quadraticBezierTo(-11 * u, y - 2.4 * u, -14.5 * u, y - 0.6 * u)
        ..quadraticBezierTo(-10.5 * u, y + 1.6 * u, -5.5 * u, y + 2.6 * u)
        ..close();
      canvas.drawPath(
        spike,
        _grad(
          Rect.fromLTWH(-15 * u, -8 * u, 11 * u, 16 * u),
          [theme.main, theme.deep],
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
        ),
      );
    }
    // Horns sweeping back.
    for (final spec in [(-3.4, 1.0), (-0.6, 0.78)]) {
      final horn = Path()
        ..moveTo(-2.5 * u, spec.$1 * u)
        ..quadraticBezierTo(
          -10 * u * spec.$2,
          (spec.$1 - 5.5) * u,
          -15.5 * u * spec.$2,
          (spec.$1 - 3.2) * u,
        )
        ..quadraticBezierTo(
          -9 * u * spec.$2,
          (spec.$1 - 0.8) * u,
          -2.5 * u,
          (spec.$1 + 2.4) * u,
        )
        ..close();
      canvas.drawPath(
        horn,
        _grad(
          Rect.fromLTWH(-16 * u, -10 * u, 15 * u, 12 * u),
          [theme.accent, _mix(theme.accent, theme.deep, 0.45), theme.deep],
          stops: const [0, 0.55, 1],
        ),
      );
    }
    // Skull and snout.
    final skull = Path()
      ..moveTo(-8 * u, -2.5 * u)
      ..quadraticBezierTo(-4 * u, -6.4 * u, 1.5 * u, -6 * u)
      ..quadraticBezierTo(6 * u, -5.4 * u, 9.5 * u, -3.2 * u)
      ..quadraticBezierTo(13.5 * u, -1.4 * u, 13.8 * u, 0.6 * u)
      ..quadraticBezierTo(13.4 * u, 2.2 * u, 10.5 * u, 2.6 * u)
      ..lineTo(3 * u, 3.2 * u)
      ..quadraticBezierTo(-4 * u, 4.6 * u, -7.5 * u, 3 * u)
      ..close();
    final skullRect = Rect.fromLTWH(-8 * u, -7 * u, 22 * u, 12 * u);
    canvas.drawPath(
      skull,
      _grad(
        skullRect,
        [
          _light(theme.main, 0.42),
          theme.main,
          _mix(theme.main, theme.deep, 0.6),
        ],
        stops: const [0, 0.5, 1],
      ),
    );
    canvas.save();
    canvas.clipPath(skull);
    for (var i = 0; i < 5; i++) {
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset((1 + i * 2.6) * u, -3.4 * u),
          radius: 2.1 * u,
        ),
        0.2,
        math.pi * 0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6 * u
          ..color = Colors.black.withValues(alpha: 0.25),
      );
    }
    _bloom(canvas, Offset(8 * u, -4 * u), 6 * u, Colors.white, 0.22);
    canvas.restore();
    // Lower jaw, slightly open, with teeth.
    final jaw = Path()
      ..moveTo(-4 * u, 3.6 * u)
      ..quadraticBezierTo(4 * u, 5.4 * u, 11.5 * u, 4.6 * u)
      ..quadraticBezierTo(12.6 * u, 6.2 * u, 9 * u, 7.2 * u)
      ..quadraticBezierTo(2 * u, 8.2 * u, -4.5 * u, 6.4 * u)
      ..close();
    canvas.drawPath(
      jaw,
      _grad(Rect.fromLTWH(-5 * u, 3 * u, 18 * u, 6 * u), [
        _mix(theme.main, theme.deep, 0.35),
        theme.deep,
      ]),
    );
    for (var i = 0; i < 4; i++) {
      final tx = (5.2 + i * 2.1) * u;
      canvas.drawPath(
        _poly([
          Offset(tx, 2.7 * u),
          Offset(tx + 0.85 * u, 5.1 * u),
          Offset(tx + 1.7 * u, 2.7 * u),
        ]),
        Paint()..color = const Color(0xFFE8DCC0),
      );
      canvas.drawPath(
        _poly([
          Offset(tx + 0.8 * u, 5.2 * u),
          Offset(tx + 1.5 * u, 3.6 * u),
          Offset(tx + 2.2 * u, 5.2 * u),
        ]),
        Paint()..color = const Color(0xFFF5E9C9),
      );
    }
    // Brow ridge and glowing eye.
    _line(
      canvas,
      Offset(-0.5 * u, -4.4 * u),
      Offset(5.4 * u, -3.6 * u),
      theme.deep,
      1.5 * u,
      alpha: 0.75,
    );
    final eye = Offset(2.8 * u, -2.2 * u);
    _bloom(canvas, eye, 4.6 * u, theme.accent, 0.75);
    canvas.drawOval(
      Rect.fromCenter(center: eye, width: 3.0 * u, height: 1.9 * u),
      _grad(Rect.fromCenter(center: eye, width: 3.0 * u, height: 1.9 * u), [
        _light(theme.glow, 0.30),
        _dark(theme.glow, 0.30),
      ]),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: eye + Offset(0.4 * u, 0),
        width: 0.9 * u,
        height: 2.0 * u,
      ),
      Paint()..color = const Color(0xFF140A02),
    );
    canvas.drawCircle(
      eye + Offset(-0.7 * u, -0.55 * u),
      0.42 * u,
      Paint()..color = Colors.white,
    );
    // Nostril, smoke wisp and whiskers.
    canvas.drawCircle(
      Offset(11.6 * u, -0.6 * u),
      0.85 * u,
      Paint()..color = theme.deep.withValues(alpha: 0.85),
    );
    final smoke = Path()
      ..moveTo(13.4 * u, -0.8 * u)
      ..quadraticBezierTo(17 * u, -2.6 * u, 19.5 * u, -0.8 * u)
      ..quadraticBezierTo(21.5 * u, 0.8 * u, 24 * u, -0.4 * u);
    canvas.drawPath(
      smoke,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * u
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.20)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4),
    );
    for (final spec in [(1.6, -3.4), (3.4, 4.6)]) {
      final whisker = Path()
        ..moveTo(12.2 * u, spec.$1 * u)
        ..quadraticBezierTo(
          17 * u,
          (spec.$1 + spec.$2) * u,
          19.5 * u,
          (spec.$1 + spec.$2 * 1.7) * u,
        );
      canvas.drawPath(
        whisker,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.55 * u
          ..strokeCap = StrokeCap.round
          ..color = theme.accent.withValues(alpha: 0.5),
      );
    }
    // Breath embers.
    for (var i = 0; i < 8; i++) {
      final p = (t * 0.9 + _rand(i + 4301)) % 1.0;
      canvas.drawCircle(
        Offset(
          (14 + p * 17) * u,
          (1.5 + p * 5 + math.sin(p * 8 + i) * 1.6) * u,
        ),
        (1 - p) * 1.1 * u + 0.3,
        Paint()..color = theme.glow.withValues(alpha: (1 - p) * 0.75),
      );
    }
    canvas.restore();
  }

  // ---------------------------------------------------------------------
  // Supercar: sculpted body, glass canopy, detailed wheels, reflection
  // ---------------------------------------------------------------------

  void _car(
    Canvas canvas,
    Size size,
    _Theme theme,
    Color bodyColor,
    double groundY,
  ) {
    final enter = _seg(0.04, 0.44, Curves.easeOutExpo);
    final u = size.width / 100;
    final cx = size.width * (-0.38 + enter * 0.88);
    // Suspension settle as it arrives, then a barely-there idle tremor.
    final settle =
        math.sin(enter * math.pi) * -1.1 * u +
        math.sin(t * 46) * 0.10 * u * enter;
    // Speed light-trails while it is still moving.
    if (enter < 0.985) {
      for (var i = 0; i < 11; i++) {
        final y = groundY - (3 + _rand(i + 4401) * 19) * u;
        final len = (14 + _rand(i + 4501) * 26) * u * (1 - enter * 0.55);
        final x = cx - 42 * u - _rand(i + 4601) * 20 * u;
        _line(
          canvas,
          Offset(x - len, y),
          Offset(x, y),
          i.isEven ? theme.accent : theme.glow,
          1.5 * u,
          alpha: 0.5 * (1 - enter),
          blur: 2,
        );
      }
    }
    // Contact shadow and underglow.
    final shadowRect = Rect.fromCenter(
      center: Offset(cx, groundY + 1.6 * u),
      width: 86 * u,
      height: 7.5 * u,
    );
    canvas.drawOval(
      shadowRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.62)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    _bloom(canvas, Offset(cx, groundY + 1 * u), 40 * u, bodyColor, 0.20);
    _carBody(canvas, cx, groundY + settle, u, theme, bodyColor, enter);
    _reflect(canvas, size, groundY, 0.38, () {
      _carBody(canvas, cx, groundY + settle, u, theme, bodyColor, enter);
    });
  }

  void _carBody(
    Canvas canvas,
    double cx,
    double groundY,
    double u,
    _Theme theme,
    Color bodyColor,
    double enter,
  ) {
    Offset pt(double x, double y) => Offset(cx + x * u, groundY + y * u);
    final light = _light(bodyColor, 0.55);
    final dark = _dark(bodyColor, 0.52);

    // Rear wing on carbon struts, behind the deck.
    for (final sx in [-33.0, -27.0]) {
      canvas.drawPath(
        _poly([
          pt(sx, -15),
          pt(sx + 1.8, -15),
          pt(sx - 2.4, -21.4),
          pt(sx - 4.2, -21.4),
        ]),
        Paint()..color = const Color(0xFF101318),
      );
    }
    final wing = Path()
      ..moveTo(pt(-44, -20.6).dx, pt(-44, -20.6).dy)
      ..quadraticBezierTo(
        pt(-36, -23.2).dx,
        pt(-36, -23.2).dy,
        pt(-27, -22.4).dx,
        pt(-27, -22.4).dy,
      )
      ..lineTo(pt(-27.6, -20.9).dx, pt(-27.6, -20.9).dy)
      ..quadraticBezierTo(
        pt(-36, -21.6).dx,
        pt(-36, -21.6).dy,
        pt(-43.4, -19.3).dx,
        pt(-43.4, -19.3).dy,
      )
      ..close();
    canvas.drawPath(
      wing,
      _grad(Rect.fromLTWH(cx - 44 * u, groundY - 24 * u, 18 * u, 5 * u), [
        const Color(0xFF3A414D),
        const Color(0xFF0B0E13),
      ]),
    );
    _line(
      canvas,
      pt(-44, -20.6),
      pt(-27, -22.4),
      theme.accent,
      0.8 * u,
      alpha: 0.65,
    );
    canvas.drawPath(
      _poly([
        pt(-44.6, -23.4),
        pt(-42.4, -23.6),
        pt(-42.8, -18.6),
        pt(-44.8, -18.4),
      ]),
      Paint()..color = const Color(0xFF141922),
    );

    // Main sculpted body with wheel-arch cut-outs.
    final body = Path()
      ..moveTo(pt(-38.5, -3.2).dx, pt(-38.5, -3.2).dy)
      ..quadraticBezierTo(
        pt(-40, -8).dx,
        pt(-40, -8).dy,
        pt(-38.6, -12.6).dx,
        pt(-38.6, -12.6).dy,
      )
      ..quadraticBezierTo(
        pt(-33, -15.2).dx,
        pt(-33, -15.2).dy,
        pt(-25, -16).dx,
        pt(-25, -16).dy,
      )
      ..quadraticBezierTo(
        pt(-17, -22.6).dx,
        pt(-17, -22.6).dy,
        pt(-6, -24.4).dx,
        pt(-6, -24.4).dy,
      )
      ..quadraticBezierTo(
        pt(4, -25).dx,
        pt(4, -25).dy,
        pt(12, -20.6).dx,
        pt(12, -20.6).dy,
      )
      ..quadraticBezierTo(
        pt(20, -16.4).dx,
        pt(20, -16.4).dy,
        pt(30, -14.6).dx,
        pt(30, -14.6).dy,
      )
      ..quadraticBezierTo(
        pt(38.5, -12.8).dx,
        pt(38.5, -12.8).dy,
        pt(40.2, -8.6).dx,
        pt(40.2, -8.6).dy,
      )
      ..quadraticBezierTo(
        pt(40.8, -4.6).dx,
        pt(40.8, -4.6).dy,
        pt(38.6, -2.8).dx,
        pt(38.6, -2.8).dy,
      )
      ..lineTo(pt(31.6, -2.6).dx, pt(31.6, -2.6).dy)
      ..quadraticBezierTo(
        pt(23, -15.6).dx,
        pt(23, -15.6).dy,
        pt(14.4, -2.6).dx,
        pt(14.4, -2.6).dy,
      )
      ..lineTo(pt(-14.4, -2.6).dx, pt(-14.4, -2.6).dy)
      ..quadraticBezierTo(
        pt(-23, -15.6).dx,
        pt(-23, -15.6).dy,
        pt(-31.6, -2.6).dx,
        pt(-31.6, -2.6).dy,
      )
      ..close();
    final bodyRect = Rect.fromLTWH(
      cx - 41 * u,
      groundY - 25.5 * u,
      82 * u,
      23.5 * u,
    );
    canvas.drawPath(
      body,
      _grad(
        bodyRect,
        [
          light,
          bodyColor,
          _mix(bodyColor, dark, 0.45),
          dark,
          const Color(0xFF0A0A10),
        ],
        stops: const [0, 0.34, 0.62, 0.85, 1],
      ),
    );
    // Paint reflections clipped to the body: sky band, travelling sheen,
    // ground bounce along the lower flank.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawRect(
      Rect.fromLTWH(bodyRect.left, groundY - 25.5 * u, bodyRect.width, 6.5 * u),
      _grad(
        Rect.fromLTWH(
          bodyRect.left,
          groundY - 25.5 * u,
          bodyRect.width,
          6.5 * u,
        ),
        [
          Colors.white.withValues(alpha: 0.34),
          Colors.white.withValues(alpha: 0),
        ],
      ),
    );
    final sheenX = cx + (-34 + _seg(0.30, 0.78) * 68) * u;
    final sheen = _poly([
      Offset(sheenX - 7 * u, groundY - 26 * u),
      Offset(sheenX + 2 * u, groundY - 26 * u),
      Offset(sheenX - 6 * u, groundY),
      Offset(sheenX - 15 * u, groundY),
    ]);
    canvas.drawPath(
      sheen,
      _grad(
        Rect.fromLTWH(sheenX - 15 * u, groundY - 26 * u, 17 * u, 26 * u),
        [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.26),
          Colors.white.withValues(alpha: 0),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        stops: const [0, 0.5, 1],
      ),
    );
    canvas.drawRect(
      Rect.fromLTWH(bodyRect.left, groundY - 6.5 * u, bodyRect.width, 4.5 * u),
      _grad(
        Rect.fromLTWH(
          bodyRect.left,
          groundY - 6.5 * u,
          bodyRect.width,
          4.5 * u,
        ),
        [
          theme.glow.withValues(alpha: 0),
          theme.glow.withValues(alpha: 0.20),
          Colors.black.withValues(alpha: 0.35),
        ],
        stops: const [0, 0.55, 1],
      ),
    );
    // Rear haunch shading.
    _bloom(canvas, pt(-27, -13), 13 * u, Colors.white, 0.16);
    _bloom(canvas, pt(30, -11), 10 * u, Colors.white, 0.12);
    canvas.restore();

    // Side intake scoop behind the door.
    final intake = Path()
      ..moveTo(pt(-15.5, -15.6).dx, pt(-15.5, -15.6).dy)
      ..quadraticBezierTo(
        pt(-5, -14.6).dx,
        pt(-5, -14.6).dy,
        pt(-2.5, -12.8).dx,
        pt(-2.5, -12.8).dy,
      )
      ..quadraticBezierTo(
        pt(-4.5, -8.2).dx,
        pt(-4.5, -8.2).dy,
        pt(-13.5, -6.8).dx,
        pt(-13.5, -6.8).dy,
      )
      ..quadraticBezierTo(
        pt(-16.5, -10.5).dx,
        pt(-16.5, -10.5).dy,
        pt(-15.5, -15.6).dx,
        pt(-15.5, -15.6).dy,
      )
      ..close();
    canvas.drawPath(
      intake,
      _grad(
        Rect.fromLTWH(cx - 17 * u, groundY - 16 * u, 15 * u, 10 * u),
        [
          const Color(0xFF05070C),
          const Color(0xFF1B2230),
          const Color(0xFF05070C),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
    );
    canvas.drawPath(
      intake,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * u
        ..color = light.withValues(alpha: 0.55),
    );
    // Door cut line, handle and character crease.
    final doorLine = Path()
      ..moveTo(pt(11, -15.4).dx, pt(11, -15.4).dy)
      ..quadraticBezierTo(
        pt(12.6, -9).dx,
        pt(12.6, -9).dy,
        pt(10.6, -3.4).dx,
        pt(10.6, -3.4).dy,
      );
    canvas.drawPath(
      doorLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7 * u
        ..color = Colors.black.withValues(alpha: 0.42),
    );
    _line(
      canvas,
      pt(6.4, -13.6),
      pt(10.2, -13.9),
      Colors.black,
      0.9 * u,
      alpha: 0.5,
    );
    final crease = Path()
      ..moveTo(pt(-36, -11.6).dx, pt(-36, -11.6).dy)
      ..quadraticBezierTo(
        pt(-12, -14.8).dx,
        pt(-12, -14.8).dy,
        pt(14, -13.4).dx,
        pt(14, -13.4).dy,
      )
      ..quadraticBezierTo(
        pt(28, -12.6).dx,
        pt(28, -12.6).dy,
        pt(38, -10.4).dx,
        pt(38, -10.4).dy,
      );
    canvas.drawPath(
      crease,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * u
        ..color = Colors.white.withValues(alpha: 0.34)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );
    canvas.drawPath(
      crease.shift(Offset(0, 0.9 * u)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7 * u
        ..color = Colors.black.withValues(alpha: 0.30),
    );
    // Carbon rocker skirt with weave ticks.
    final skirt = _poly([
      pt(-14.2, -4.6),
      pt(14.2, -4.6),
      pt(13.4, -2.5),
      pt(-13.4, -2.5),
    ]);
    canvas.drawPath(
      skirt,
      _grad(Rect.fromLTWH(cx - 15 * u, groundY - 5 * u, 30 * u, 3 * u), [
        const Color(0xFF2A3038),
        const Color(0xFF0A0D12),
      ]),
    );
    for (var i = 0; i < 16; i++) {
      final x = -13.4 + i * 1.75;
      _line(
        canvas,
        pt(x, -4.4),
        pt(x + 0.9, -2.7),
        Colors.white,
        0.55,
        alpha: 0.13,
      );
    }
    _line(
      canvas,
      pt(-14.2, -4.6),
      pt(14.2, -4.6),
      theme.accent,
      0.7 * u,
      alpha: 0.55,
    );

    // Glass canopy with sky reflections and chrome surround.
    final glass = Path()
      ..moveTo(pt(-15.5, -16.2).dx, pt(-15.5, -16.2).dy)
      ..quadraticBezierTo(
        pt(-11, -22.2).dx,
        pt(-11, -22.2).dy,
        pt(-4, -23.6).dx,
        pt(-4, -23.6).dy,
      )
      ..quadraticBezierTo(
        pt(4.5, -24).dx,
        pt(4.5, -24).dy,
        pt(10.5, -20.4).dx,
        pt(10.5, -20.4).dy,
      )
      ..quadraticBezierTo(
        pt(15, -17.8).dx,
        pt(15, -17.8).dy,
        pt(17.5, -15.8).dx,
        pt(17.5, -15.8).dy,
      )
      ..lineTo(pt(-12, -15.6).dx, pt(-12, -15.6).dy)
      ..close();
    canvas.drawPath(
      glass,
      _grad(
        Rect.fromLTWH(cx - 16 * u, groundY - 24.5 * u, 34 * u, 9.5 * u),
        [
          const Color(0xFF4A6E94),
          const Color(0xFF1E3A56),
          const Color(0xFF0A1626),
          const Color(0xFF1C3350),
        ],
        stops: const [0, 0.34, 0.72, 1],
      ),
    );
    canvas.save();
    canvas.clipPath(glass);
    for (final spec in [
      (-9.0, 3.4, 0.16),
      (1.0, 2.0, 0.10),
      (8.0, 1.4, 0.07),
    ]) {
      canvas.drawPath(
        _poly([
          pt(spec.$1, -24.5),
          pt(spec.$1 + spec.$2, -24.5),
          pt(spec.$1 + spec.$2 - 5.5, -15),
          pt(spec.$1 - 5.5, -15),
        ]),
        Paint()..color = Colors.white.withValues(alpha: spec.$3),
      );
    }
    _bloom(canvas, pt(-3, -22.5), 9 * u, theme.accent, 0.25);
    canvas.restore();
    canvas.drawPath(
      glass,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.85 * u
        ..color = const Color(0xFFE8EEF4).withValues(alpha: 0.75),
    );
    // B-pillar and mirror.
    _line(
      canvas,
      pt(1.6, -23.7),
      pt(2.4, -15.7),
      const Color(0xFF0A0E14),
      1.7 * u,
    );
    _line(canvas, pt(13.4, -17.6), pt(16.6, -18.8), dark, 1.1 * u);
    final mirrorRect = Rect.fromCenter(
      center: pt(18.2, -19.2),
      width: 4.6 * u,
      height: 2.8 * u,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(mirrorRect, Radius.circular(1.6 * u)),
      _grad(mirrorRect, [light, bodyColor, dark], stops: const [0, 0.5, 1]),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        mirrorRect.deflate(0.8 * u),
        Radius.circular(1.2 * u),
      ),
      Paint()..color = const Color(0xFF5E7E9E).withValues(alpha: 0.9),
    );

    // Front intake, splitter and canard.
    canvas.drawPath(
      _poly([pt(31, -8.6), pt(40, -7.6), pt(40.2, -4.2), pt(32.5, -4.6)]),
      _grad(
        Rect.fromLTWH(cx + 30 * u, groundY - 9 * u, 11 * u, 5 * u),
        [const Color(0xFF05070C), const Color(0xFF232B38)],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
    );
    for (var i = 0; i < 3; i++) {
      _line(
        canvas,
        pt(32.5, -7.6 + i * 1.3),
        pt(39.6, -7 + i * 1.3),
        Colors.white,
        0.6,
        alpha: 0.18,
      );
    }
    canvas.drawPath(
      _poly([pt(30, -3.2), pt(42.5, -2.9), pt(42.5, -1.6), pt(31, -1.9)]),
      Paint()..color = const Color(0xFF0B0E13),
    );
    canvas.drawPath(
      _poly([pt(36.5, -9.8), pt(41.5, -9.2), pt(41.2, -8.2), pt(36.8, -8.6)]),
      Paint()..color = const Color(0xFF141922),
    );
    // Rear diffuser and exhausts.
    canvas.drawPath(
      _poly([pt(-39, -5.4), pt(-32, -5), pt(-32.4, -2), pt(-38.6, -2.2)]),
      Paint()..color = const Color(0xFF0B0E13),
    );
    for (var i = 0; i < 4; i++) {
      _line(
        canvas,
        pt(-38.2 + i * 1.7, -5.2),
        pt(-38 + i * 1.7, -2.2),
        Colors.white,
        0.6,
        alpha: 0.16,
      );
    }
    for (final ex in [-36.4, -33.8]) {
      final rect = Rect.fromCenter(
        center: pt(ex, -6.6),
        width: 2.6 * u,
        height: 1.9 * u,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(0.8 * u)),
        _grad(
          rect,
          [
            const Color(0xFFE8EEF4),
            const Color(0xFF6A7482),
            const Color(0xFF14181F),
          ],
          stops: const [0, 0.5, 1],
        ),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(0.55 * u),
          Radius.circular(0.5 * u),
        ),
        Paint()..color = const Color(0xFF05070A),
      );
    }
    // Headlight: angular housing, LED blade, beam and flare.
    final beam = _poly([
      pt(39.5, -11.6),
      pt(66, -6.5),
      pt(66, 0.5),
      pt(39.5, -8.8),
    ]);
    canvas.drawPath(
      beam,
      _grad(
        Rect.fromLTWH(cx + 39 * u, groundY - 12 * u, 28 * u, 13 * u),
        [
          const Color(0xFFFFF3C4).withValues(alpha: 0.30),
          const Color(0xFFFFF3C4).withValues(alpha: 0),
        ],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      ),
    );
    final headlamp = _poly([
      pt(29.5, -13.9),
      pt(38.8, -12.2),
      pt(39.6, -10.2),
      pt(31, -10.9),
    ]);
    canvas.drawPath(
      headlamp,
      _grad(Rect.fromLTWH(cx + 29 * u, groundY - 14.5 * u, 11 * u, 4.5 * u), [
        const Color(0xFF2A3646),
        const Color(0xFF0A1018),
      ]),
    );
    _bloom(canvas, pt(37.5, -11.4), 6.5 * u, const Color(0xFFFFF3C4), 0.65);
    _line(
      canvas,
      pt(30.6, -12.9),
      pt(38.9, -11.5),
      const Color(0xFFFFFFFF),
      1.15 * u,
    );
    _line(
      canvas,
      pt(30.6, -12.9),
      pt(38.9, -11.5),
      const Color(0xFFFFF3C4),
      2.6 * u,
      alpha: 0.45,
      blur: 2.5,
    );
    canvas.drawCircle(
      pt(36.8, -11.7),
      1.15 * u,
      Paint()..color = const Color(0xFFFFFBEB),
    );
    _line(
      canvas,
      pt(29, -11.7),
      pt(46, -11.7),
      Colors.white,
      0.8,
      alpha: 0.4,
      blur: 1.5,
    );
    // Full-width tail light bar.
    _bloom(canvas, pt(-37.5, -13.4), 6 * u, const Color(0xFFFF1744), 0.5);
    _line(
      canvas,
      pt(-39.2, -13.1),
      pt(-32.5, -14.2),
      const Color(0xFFFF1744),
      1.5 * u,
    );
    _line(
      canvas,
      pt(-39.2, -13.1),
      pt(-32.5, -14.2),
      const Color(0xFFFF8A80),
      0.65 * u,
    );

    // Wheels last, sitting in their arches.
    _wheel(canvas, pt(-23, -7), 7.1 * u, enter * 10.5, theme, bodyColor);
    _wheel(canvas, pt(23, -7), 7.1 * u, enter * 10.5, theme, bodyColor);
    // Fender lips catching the light.
    for (final wx in [-23.0, 23.0]) {
      canvas.drawArc(
        Rect.fromCircle(center: pt(wx, -7), radius: 8.15 * u),
        math.pi * 1.04,
        math.pi * 0.92,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.95 * u
          ..color = light.withValues(alpha: 0.8),
      );
    }
  }

  void _wheel(
    Canvas canvas,
    Offset center,
    double r,
    double rotation,
    _Theme theme,
    Color bodyColor,
  ) {
    // Dark arch cavity.
    canvas.drawCircle(
      center,
      r * 1.16,
      Paint()..color = const Color(0xFF04060A),
    );
    // Tyre with radial shading and a lit shoulder.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 1.15,
          colors: const [
            Color(0xFF3D434E),
            Color(0xFF161A20),
            Color(0xFF05070A),
          ],
          stops: const [0, 0.62, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.97),
      math.pi * 1.05,
      math.pi * 0.8,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.07
        ..color = Colors.white.withValues(alpha: 0.28),
    );
    // Tread ticks.
    for (var i = 0; i < 24; i++) {
      final angle = rotation + i / 24 * math.pi * 2;
      final dir = Offset(math.cos(angle), math.sin(angle));
      _line(
        canvas,
        center + dir * r * 0.90,
        center + dir * r * 0.99,
        Colors.white,
        r * 0.035,
        alpha: 0.10,
      );
    }
    // Brake disc and caliper behind the spokes.
    canvas.drawCircle(
      center,
      r * 0.60,
      Paint()
        ..shader = SweepGradient(
          colors: const [
            Color(0xFF9AA4B2),
            Color(0xFF4A525E),
            Color(0xFFC7D0DB),
            Color(0xFF565F6B),
            Color(0xFF9AA4B2),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.60)),
    );
    for (var i = 0; i < 12; i++) {
      final angle = i / 12 * math.pi * 2;
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * r * 0.48,
        r * 0.035,
        Paint()..color = const Color(0xFF22282F),
      );
    }
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: r * 0.50),
      -0.7,
      1.15,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.17
        ..color = bodyColor,
    );
    // Rim barrel and five twin spokes.
    canvas.drawCircle(
      center,
      r * 0.68,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.10
        ..shader = SweepGradient(
          transform: GradientRotation(rotation),
          colors: const [
            Color(0xFF6A7482),
            Color(0xFFF2F6FA),
            Color(0xFF8A94A2),
            Color(0xFF39414C),
            Color(0xFF6A7482),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.68)),
    );
    for (var i = 0; i < 5; i++) {
      for (final twin in [-0.085, 0.085]) {
        final angle = rotation + i / 5 * math.pi * 2 + twin;
        final dir = Offset(math.cos(angle), math.sin(angle));
        final perp = Offset(-dir.dy, dir.dx);
        canvas.drawPath(
          _poly([
            center + dir * r * 0.14 + perp * r * 0.075,
            center + dir * r * 0.66 + perp * r * 0.038,
            center + dir * r * 0.66 - perp * r * 0.038,
            center + dir * r * 0.14 - perp * r * 0.075,
          ]),
          _grad(
            Rect.fromCircle(center: center, radius: r * 0.7),
            [
              const Color(0xFFF2F6FA),
              const Color(0xFF7A8494),
              const Color(0xFF2E353F),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.55, 1],
          ),
        );
      }
    }
    canvas.drawCircle(
      center,
      r * 0.17,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.4, -0.4),
          colors: const [
            Color(0xFFFFFFFF),
            Color(0xFFD4AF37),
            Color(0xFF8A5A00),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r * 0.17)),
    );
    canvas.drawCircle(
      center,
      r * 0.055,
      Paint()..color = const Color(0xFF241A08),
    );
  }

  @override
  bool shouldRepaint(EntryEffectPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.effectId != effectId;
}
