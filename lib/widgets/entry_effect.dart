import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Premium room-entry effects: original drawn animated scenes shown
/// full-screen to everyone in the room when a user with an equipped
/// Entry item joins. Tap anywhere (or Skip) to dismiss early.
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
          final fadeIn = (t / 0.08).clamp(0.0, 1.0);
          final fadeOut = ((1 - t) / 0.10).clamp(0.0, 1.0);
          final opacity = math.min(fadeIn, fadeOut);
          final plateIn = Curves.elasticOut.transform(
            ((t - 0.18) / 0.30).clamp(0.0, 1.0),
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
                  alignment: const Alignment(0, 0.42),
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * plateIn,
                    child: Opacity(
                      opacity: plateIn.clamp(0.0, 1.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 92,
                            height: 92,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFFFF3C4),
                                  Color(0xFFD4AF37),
                                  Color(0xFF8A5A00),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFFC107)
                                      .withValues(alpha: 0.65),
                                  blurRadius: 28,
                                  spreadRadius: 4,
                                ),
                              ],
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
                                          : widget.name.characters.first
                                                .toUpperCase(),
                                      style: AppTheme.display(36)
                                          .copyWith(color: Colors.white),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            constraints: const BoxConstraints(maxWidth: 320),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF8A5A00),
                                  Color(0xFFFFD54F),
                                  Color(0xFFB8860B),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFFFFF8E1),
                                width: 1.4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Text(
                              '${widget.name} entered the room',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                16,
                                weight: FontWeight.w800,
                                color: const Color(0xFF2A1A05),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 14,
                  child: SafeArea(
                    child: Material(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: _finish,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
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
                ),
              ],
            ),
          );
        },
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

class _Theme {
  final List<Color> sky;
  final Color main;
  final Color accent;
  final Color deep;
  const _Theme(this.sky, this.main, this.accent, this.deep);
}

_Theme _themeFor(String id) => switch (id) {
  'entry-pink-crystal-castle' => const _Theme(
    [Color(0xFF3B0A4E), Color(0xFF8E2A7A), Color(0xFFFF8FC7)],
    Color(0xFFFF6FB5),
    Color(0xFFFFD1EC),
    Color(0xFF4A0E3F),
  ),
  'entry-red-palace-racer' => const _Theme(
    [Color(0xFF1A0533), Color(0xFF5C0E2E), Color(0xFFB8860B)],
    Color(0xFFE53935),
    Color(0xFFFFD54F),
    Color(0xFF2B0714),
  ),
  'entry-golden-dragon-clouds' => const _Theme(
    [Color(0xFF0B1440), Color(0xFF27408B), Color(0xFF7FB2E5)],
    Color(0xFFFFC107),
    Color(0xFFFFF3C4),
    Color(0xFF8A5A00),
  ),
  'entry-red-dragon-throne' => const _Theme(
    [Color(0xFF1A0208), Color(0xFF5C0E14), Color(0xFF8A2A0B)],
    Color(0xFFD32F2F),
    Color(0xFFFFB300),
    Color(0xFF2B0505),
  ),
  'entry-royal-gold-vault' => const _Theme(
    [Color(0xFF12082E), Color(0xFF3A2A08), Color(0xFF8A5A00)],
    Color(0xFFFFC107),
    Color(0xFFFFF8E1),
    Color(0xFF4A3200),
  ),
  'entry-purple-crystal-moon-racer' => const _Theme(
    [Color(0xFF12033A), Color(0xFF3B1D7A), Color(0xFF7C4DFF)],
    Color(0xFF9B5CFF),
    Color(0xFFE1D4FF),
    Color(0xFF1E0A4A),
  ),
  _ => const _Theme(
    [Color(0xFF1A0B02), Color(0xFF5C3A00), Color(0xFFB8860B)],
    Color(0xFFFFB300),
    Color(0xFFFFECB3),
    Color(0xFF4A2A00),
  ),
};

class EntryEffectPainter extends CustomPainter {
  final String effectId;
  final double t;
  const EntryEffectPainter({required this.effectId, required this.t});

  double _ease(double start, double end) =>
      Curves.easeOutCubic.transform(((t - start) / (end - start)).clamp(0, 1));

  @override
  void paint(Canvas canvas, Size size) {
    final theme = _themeFor(effectId);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: theme.sky,
        ).createShader(rect),
    );
    _rays(canvas, size, theme);
    _particles(canvas, size, theme);
    switch (effectId) {
      case 'entry-pink-crystal-castle':
        _castle(canvas, size, theme);
      case 'entry-red-palace-racer':
        _palace(canvas, size, theme);
        _car(canvas, size, theme, const Color(0xFFD32F2F));
      case 'entry-golden-dragon-clouds':
        _clouds(canvas, size, theme, 0.72);
        _dragon(canvas, size, theme);
        _clouds(canvas, size, theme, 0.88);
      case 'entry-red-dragon-throne':
        _throne(canvas, size, theme);
        _dragon(canvas, size, theme, small: true);
      case 'entry-royal-gold-vault':
        _vault(canvas, size, theme);
      case 'entry-purple-crystal-moon-racer':
        _moon(canvas, size, theme);
        _car(canvas, size, theme, const Color(0xFF7C4DFF));
      default:
        _coinRain(canvas, size, theme);
        _dragon(canvas, size, theme);
        _coinRain(canvas, size, theme, front: true);
    }
    _groundGlow(canvas, size, theme);
    _sparkles(canvas, size, theme);
  }

  void _rays(Canvas canvas, Size size, _Theme theme) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final paint = Paint()
      ..color = theme.accent.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;
    for (var i = 0; i < 12; i++) {
      final angle = i * math.pi / 6 + t * 0.25;
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(
          center.dx + math.cos(angle) * size.width,
          center.dy + math.sin(angle) * size.width,
        )
        ..lineTo(
          center.dx + math.cos(angle + 0.10) * size.width,
          center.dy + math.sin(angle + 0.10) * size.width,
        )
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  double _rand(int seed) {
    final x = math.sin(seed * 127.1 + 311.7) * 43758.5453;
    return x - x.floorToDouble();
  }

  void _particles(Canvas canvas, Size size, _Theme theme) {
    for (var i = 0; i < 46; i++) {
      final x = _rand(i) * size.width;
      final speed = 0.25 + _rand(i + 100) * 0.6;
      final y = ((_rand(i + 200) + t * speed) % 1.0) * size.height;
      final r = 1 + _rand(i + 300) * 2.6;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = theme.accent.withValues(
            alpha: 0.25 + 0.55 * _rand(i + 400),
          ),
      );
    }
  }

  void _sparkles(Canvas canvas, Size size, _Theme theme) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 16; i++) {
      final phase = (t * 2 + _rand(i + 500)) % 1.0;
      final scale = math.sin(phase * math.pi);
      if (scale <= 0.05) continue;
      final c = Offset(
        _rand(i + 600) * size.width,
        _rand(i + 700) * size.height * 0.8,
      );
      final r = 5 * scale;
      canvas.drawLine(c + Offset(-r, 0), c + Offset(r, 0), paint);
      canvas.drawLine(c + Offset(0, -r), c + Offset(0, r), paint);
    }
  }

  void _groundGlow(Canvas canvas, Size size, _Theme theme) {
    final center = Offset(size.width / 2, size.height * 0.86);
    final glowRect = Rect.fromCenter(
      center: center,
      width: size.width * 0.95,
      height: size.height * 0.22,
    );
    canvas.drawOval(
      glowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            theme.main.withValues(alpha: 0.55),
            theme.main.withValues(alpha: 0),
          ],
        ).createShader(glowRect),
    );
  }

  void _crystal(Canvas canvas, Offset base, double w, double h, _Theme theme) {
    final path = Path()
      ..moveTo(base.dx - w / 2, base.dy)
      ..lineTo(base.dx - w / 4, base.dy - h * 0.72)
      ..lineTo(base.dx, base.dy - h)
      ..lineTo(base.dx + w / 4, base.dy - h * 0.72)
      ..lineTo(base.dx + w / 2, base.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.accent, theme.main, theme.deep],
        ).createShader(Rect.fromLTWH(base.dx - w / 2, base.dy - h, w, h)),
    );
    canvas.drawLine(
      Offset(base.dx, base.dy - h),
      Offset(base.dx, base.dy),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.65)
        ..strokeWidth = 1.4,
    );
  }

  void _castle(Canvas canvas, Size size, _Theme theme) {
    final rise = _ease(0, 0.35);
    final baseY = size.height * (0.86 - 0.06 * rise);
    final cx = size.width / 2;
    final u = size.width / 100;
    for (final spec in [
      (-30.0, 10.0, 34.0),
      (30.0, 10.0, 34.0),
      (-17.0, 13.0, 48.0),
      (17.0, 13.0, 48.0),
      (0.0, 18.0, 66.0),
    ]) {
      _crystal(
        canvas,
        Offset(cx + spec.$1 * u, baseY),
        spec.$2 * u,
        spec.$3 * u * rise,
        theme,
      );
    }
    final door = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(cx, baseY - 9 * u),
        width: 13 * u,
        height: 18 * u,
      ),
      topLeft: Radius.circular(7 * u),
      topRight: Radius.circular(7 * u),
    );
    canvas.drawRRect(door, Paint()..color = theme.deep);
    canvas.drawRRect(
      door,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = theme.accent,
    );
    for (var i = 0; i < 5; i++) {
      final bob = math.sin(t * math.pi * 4 + i) * 4;
      _crystal(
        canvas,
        Offset(cx + (i - 2) * 22 * u, size.height * 0.30 + bob),
        6 * u,
        12 * u,
        theme,
      );
    }
  }

  void _palace(Canvas canvas, Size size, _Theme theme) {
    final cx = size.width / 2;
    final baseY = size.height * 0.78;
    final u = size.width / 100;
    final gold = Paint()..color = const Color(0xFFD4AF37);
    final deep = Paint()..color = theme.deep.withValues(alpha: 0.92);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, baseY - 26 * u),
        width: 76 * u,
        height: 52 * u,
      ),
      deep,
    );
    final roof = Path()
      ..moveTo(cx - 44 * u, baseY - 52 * u)
      ..lineTo(cx, baseY - 72 * u)
      ..lineTo(cx + 44 * u, baseY - 52 * u)
      ..close();
    canvas.drawPath(roof, gold);
    canvas.drawCircle(Offset(cx, baseY - 76 * u), 5 * u, gold);
    for (var i = -3; i <= 3; i++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx + i * 10.5 * u, baseY - 25 * u),
          width: 4.4 * u,
          height: 46 * u,
        ),
        gold,
      );
    }
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, baseY - 1.5 * u),
        width: 84 * u,
        height: 3 * u,
      ),
      gold,
    );
  }

  void _throne(Canvas canvas, Size size, _Theme theme) {
    final cx = size.width / 2;
    final baseY = size.height * 0.84;
    final u = size.width / 100;
    final gold = Paint()..color = const Color(0xFFD4AF37);
    final red = Paint()..color = const Color(0xFF8E1414);
    final back = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(cx, baseY - 42 * u),
        width: 40 * u,
        height: 66 * u,
      ),
      topLeft: Radius.circular(20 * u),
      topRight: Radius.circular(20 * u),
    );
    canvas.drawRRect(back, gold);
    canvas.drawRRect(back.deflate(3.4 * u), red);
    canvas.drawCircle(Offset(cx, baseY - 78 * u), 6 * u, gold);
    for (final dx in [-24.0, 24.0]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx + dx * u, baseY - 16 * u),
          width: 9 * u,
          height: 34 * u,
        ),
        gold,
      );
      canvas.drawCircle(Offset(cx + dx * u, baseY - 36 * u), 5 * u, gold);
    }
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(cx, baseY - 12 * u),
        width: 46 * u,
        height: 10 * u,
      ),
      red,
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(cx, baseY + (i * 3.4 - 4) * u),
          width: (58 + i * 14) * u,
          height: 3.2 * u,
        ),
        gold,
      );
    }
  }

  void _moon(Canvas canvas, Size size, _Theme theme) {
    final center = Offset(size.width * 0.72, size.height * 0.26);
    final r = size.width * 0.17;
    canvas.drawCircle(
      center,
      r * 1.35,
      Paint()..color = theme.accent.withValues(alpha: 0.18),
    );
    canvas.drawCircle(center, r, Paint()..color = theme.accent);
    canvas.drawCircle(
      center + Offset(r * 0.45, -r * 0.18),
      r * 0.86,
      Paint()..color = theme.sky[1],
    );
    final u = size.width / 100;
    for (var i = 0; i < 4; i++) {
      _crystal(
        canvas,
        Offset(size.width * (0.14 + i * 0.09), size.height * 0.80),
        6 * u,
        (14 + i * 5) * u,
        theme,
      );
    }
  }

  void _vault(Canvas canvas, Size size, _Theme theme) {
    final open = _ease(0.08, 0.45);
    final center = Offset(size.width / 2, size.height * 0.44);
    final r = size.width * 0.30;
    canvas.drawCircle(
      center,
      r * 1.18,
      Paint()..color = theme.main.withValues(alpha: 0.25 + 0.4 * open),
    );
    canvas.drawCircle(center, r, Paint()..color = const Color(0xFF6D4C00));
    canvas.drawCircle(
      center,
      r * 0.92,
      Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(t * 0.6),
          colors: const [
            Color(0xFF8A5A00),
            Color(0xFFFFD54F),
            Color(0xFFB8860B),
            Color(0xFFFFF3C4),
            Color(0xFF8A5A00),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
    canvas.drawCircle(
      center,
      r * (0.30 + 0.42 * open),
      Paint()..color = const Color(0xFFFFECB3),
    );
    final spoke = Paint()
      ..color = const Color(0xFF6D4C00)
      ..strokeWidth = r * 0.07
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4 + t * 0.8;
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * r * 0.36,
        center + Offset(math.cos(angle), math.sin(angle)) * r * 0.86,
        spoke,
      );
    }
    canvas.drawCircle(center, r * 0.20, Paint()..color = theme.deep);
    canvas.drawCircle(
      center,
      r * 0.20,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFFFD54F),
    );
    _coinRain(canvas, size, theme, front: true);
  }

  void _clouds(Canvas canvas, Size size, _Theme theme, double yFactor) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.82);
    for (var i = 0; i < 6; i++) {
      final drift = ((i * 0.19 + t * 0.05) % 1.2) - 0.1;
      final cx = drift * size.width;
      final cy = size.height * yFactor + math.sin(t * 6 + i) * 4;
      final w = size.width * (0.20 + _rand(i + 800) * 0.12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, cy), width: w, height: w * 0.34),
        paint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx - w * 0.22, cy - w * 0.10),
          width: w * 0.55,
          height: w * 0.34,
        ),
        paint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx + w * 0.20, cy - w * 0.08),
          width: w * 0.6,
          height: w * 0.36,
        ),
        paint,
      );
    }
  }

  void _dragon(Canvas canvas, Size size, _Theme theme, {bool small = false}) {
    final enter = _ease(0, 0.30);
    final scale = small ? 0.72 : 1.0;
    final cx = size.width * (0.5 + (1 - enter) * 0.55);
    final cy = size.height * (small ? 0.30 : 0.40);
    final u = size.width / 100 * scale;
    final wave = math.sin(t * math.pi * 4) * 3 * u;

    final body = Path();
    for (var i = 0; i <= 40; i++) {
      final p = i / 40;
      final x = cx + (34 - p * 68) * u;
      final y = cy + math.sin(p * math.pi * 2.2 + t * 5) * 9 * u + p * 10 * u;
      if (i == 0) {
        body.moveTo(x, y);
      } else {
        body.lineTo(x, y);
      }
    }
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9 * u
        ..strokeCap = StrokeCap.round
        ..color = theme.deep.withValues(alpha: 0.55),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.4 * u
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [theme.accent, theme.main, theme.deep],
        ).createShader(Rect.fromLTWH(cx - 36 * u, cy - 14 * u, 72 * u, 30 * u)),
    );
    for (var i = 1; i < 12; i++) {
      final p = i / 12;
      final x = cx + (34 - p * 68) * u;
      final y = cy + math.sin(p * math.pi * 2.2 + t * 5) * 9 * u + p * 10 * u;
      final fin = Path()
        ..moveTo(x - 2.4 * u, y - 2.6 * u)
        ..lineTo(x, y - 7.5 * u)
        ..lineTo(x + 2.4 * u, y - 2.6 * u)
        ..close();
      canvas.drawPath(fin, Paint()..color = theme.accent);
    }
    final head = Offset(cx + 37 * u, cy + wave * 0.4);
    final wing = Path()
      ..moveTo(cx + 12 * u, cy - 4 * u)
      ..quadraticBezierTo(
        cx + 2 * u,
        cy - 30 * u + wave,
        cx - 14 * u,
        cy - 20 * u + wave,
      )
      ..quadraticBezierTo(cx - 2 * u, cy - 12 * u, cx + 6 * u, cy - 2 * u)
      ..close();
    canvas.drawPath(wing, Paint()..color = theme.main.withValues(alpha: 0.75));
    final headPath = Path()
      ..moveTo(head.dx - 8 * u, head.dy - 3.4 * u)
      ..lineTo(head.dx - 1 * u, head.dy - 6 * u)
      ..lineTo(head.dx + 5 * u, head.dy - 4.6 * u)
      ..lineTo(head.dx + 11 * u, head.dy - 1.4 * u)
      ..lineTo(head.dx + 10 * u, head.dy + 1.8 * u)
      ..lineTo(head.dx + 4 * u, head.dy + 3.4 * u)
      ..lineTo(head.dx + 8.6 * u, head.dy + 5.6 * u)
      ..lineTo(head.dx + 1 * u, head.dy + 6.2 * u)
      ..lineTo(head.dx - 6 * u, head.dy + 4.4 * u)
      ..close();
    canvas.drawPath(headPath, Paint()..color = theme.main);
    canvas.drawPath(
      headPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8 * u
        ..color = theme.deep.withValues(alpha: 0.7),
    );
    for (var tooth = 0; tooth < 3; tooth++) {
      final tx = head.dx + (4.6 + tooth * 2.2) * u;
      final toothPath = Path()
        ..moveTo(tx, head.dy + 2.4 * u)
        ..lineTo(tx + 0.9 * u, head.dy + 4.6 * u)
        ..lineTo(tx + 1.8 * u, head.dy + 2.4 * u)
        ..close();
      canvas.drawPath(toothPath, Paint()..color = Colors.white);
    }
    canvas.drawLine(
      head + Offset(8.8 * u, 1.2 * u),
      head + Offset(15 * u, -1.6 * u),
      Paint()
        ..color = theme.accent
        ..strokeWidth = 0.9 * u
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      head + Offset(8.4 * u, 2.6 * u),
      head + Offset(14.4 * u, 4.6 * u),
      Paint()
        ..color = theme.accent
        ..strokeWidth = 0.9 * u
        ..strokeCap = StrokeCap.round,
    );
    for (final dy in [-4.4, -1.8]) {
      final horn = Path()
        ..moveTo(head.dx - 3 * u, head.dy + dy * u)
        ..quadraticBezierTo(
          head.dx - 10 * u,
          head.dy + (dy - 4) * u,
          head.dx - 13 * u,
          head.dy + (dy - 1) * u,
        )
        ..quadraticBezierTo(
          head.dx - 7 * u,
          head.dy + (dy + 1) * u,
          head.dx - 2 * u,
          head.dy + (dy + 2) * u,
        )
        ..close();
      canvas.drawPath(horn, Paint()..color = theme.accent);
    }
    canvas.drawCircle(
      head + Offset(2.4 * u, -1.8 * u),
      1.5 * u,
      Paint()..color = theme.deep,
    );
    canvas.drawCircle(
      head + Offset(9.2 * u, -0.4 * u),
      0.9 * u,
      Paint()..color = theme.deep,
    );
    for (final legX in [20.0, -12.0]) {
      final top = Offset(cx + legX * u, cy + 6 * u);
      canvas.drawLine(
        top,
        top + Offset(-3 * u, 11 * u),
        Paint()
          ..color = theme.main
          ..strokeWidth = 3.4 * u
          ..strokeCap = StrokeCap.round,
      );
      for (var claw = 0; claw < 3; claw++) {
        canvas.drawLine(
          top + Offset(-3 * u, 11 * u),
          top + Offset((-6 + claw * 2.4) * u, 14 * u),
          Paint()
            ..color = theme.accent
            ..strokeWidth = 1.5 * u
            ..strokeCap = StrokeCap.round,
        );
      }
    }
  }

  void _car(Canvas canvas, Size size, _Theme theme, Color bodyColor) {
    final enter = _ease(0.05, 0.40);
    final cx = size.width * (-0.25 + enter * 0.75);
    final baseY = size.height * 0.80;
    final u = size.width / 100;
    final bob = math.sin(t * math.pi * 8) * 0.7 * u;
    final y = baseY + bob;

    final shadow = Rect.fromCenter(
      center: Offset(cx, baseY + 5 * u),
      width: 72 * u,
      height: 7 * u,
    );
    canvas.drawOval(
      shadow,
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    final body = Path()
      ..moveTo(cx - 36 * u, y)
      ..quadraticBezierTo(cx - 37 * u, y - 7 * u, cx - 28 * u, y - 8.5 * u)
      ..quadraticBezierTo(cx - 18 * u, y - 10 * u, cx - 10 * u, y - 17 * u)
      ..quadraticBezierTo(cx - 2 * u, y - 21 * u, cx + 9 * u, y - 19 * u)
      ..quadraticBezierTo(cx + 20 * u, y - 16 * u, cx + 30 * u, y - 10 * u)
      ..quadraticBezierTo(cx + 38 * u, y - 7 * u, cx + 37 * u, y - 1 * u)
      ..lineTo(cx + 34 * u, y)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.alphaBlend(Colors.white.withValues(alpha: 0.45), bodyColor),
            bodyColor,
            Color.alphaBlend(Colors.black.withValues(alpha: 0.45), bodyColor),
          ],
        ).createShader(Rect.fromLTWH(cx - 38 * u, y - 22 * u, 76 * u, 23 * u)),
    );
    final glass = Path()
      ..moveTo(cx - 8 * u, y - 16.4 * u)
      ..quadraticBezierTo(cx - 1 * u, y - 19.4 * u, cx + 7 * u, y - 18 * u)
      ..quadraticBezierTo(cx + 14 * u, y - 15.6 * u, cx + 18 * u, y - 12.4 * u)
      ..lineTo(cx - 12 * u, y - 12.4 * u)
      ..close();
    canvas.drawPath(
      glass,
      Paint()..color = const Color(0xFF10243E).withValues(alpha: 0.92),
    );
    canvas.drawLine(
      Offset(cx - 34 * u, y - 5 * u),
      Offset(cx + 34 * u, y - 5 * u),
      Paint()
        ..color = theme.accent.withValues(alpha: 0.9)
        ..strokeWidth = 1.6 * u,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx + 35.4 * u, y - 6.4 * u),
        width: 5 * u,
        height: 2.6 * u,
      ),
      Paint()..color = const Color(0xFFFFF9C4),
    );
    final beam = Path()
      ..moveTo(cx + 37 * u, y - 6.4 * u)
      ..lineTo(cx + 58 * u, y - 2 * u)
      ..lineTo(cx + 58 * u, y + 3 * u)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = const Color(0xFFFFF9C4).withValues(alpha: 0.20),
    );
    for (final dx in [-23.0, 23.0]) {
      final wheel = Offset(cx + dx * u, y);
      canvas.drawCircle(wheel, 7.2 * u, Paint()..color = Colors.black);
      canvas.drawCircle(
        wheel,
        4.6 * u,
        Paint()..color = const Color(0xFFD4AF37),
      );
      for (var i = 0; i < 5; i++) {
        final angle = i * math.pi * 2 / 5 + t * 14;
        canvas.drawLine(
          wheel,
          wheel + Offset(math.cos(angle), math.sin(angle)) * 4.2 * u,
          Paint()
            ..color = theme.deep
            ..strokeWidth = 1.3 * u,
        );
      }
      canvas.drawCircle(wheel, 1.4 * u, Paint()..color = theme.deep);
    }
    for (var i = 0; i < 8; i++) {
      final p = (t * 1.6 + i / 8) % 1.0;
      canvas.drawLine(
        Offset(cx - 40 * u - p * 22 * u, y - (3 + i * 1.7) * u),
        Offset(cx - 47 * u - p * 22 * u, y - (3 + i * 1.7) * u),
        Paint()
          ..color = theme.accent.withValues(alpha: 0.55 * (1 - p))
          ..strokeWidth = 1.4 * u
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _coinRain(Canvas canvas, Size size, _Theme theme, {bool front = false}) {
    final count = front ? 26 : 34;
    for (var i = 0; i < count; i++) {
      final seed = i + (front ? 900 : 0);
      final x = _rand(seed) * size.width;
      final speed = 0.35 + _rand(seed + 50) * 0.55;
      final y = ((_rand(seed + 60) + t * speed) % 1.05) * size.height;
      final r = (front ? 7 : 5) + _rand(seed + 70) * 7;
      final squish = 0.35 + 0.65 * math.sin(t * 9 + i).abs();
      final coinRect = Rect.fromCenter(
        center: Offset(x, y),
        width: r * 2 * squish,
        height: r * 2,
      );
      canvas.drawOval(
        coinRect,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFFFF3C4), Color(0xFFFFC107), Color(0xFFB8860B)],
          ).createShader(coinRect),
      );
      canvas.drawOval(
        coinRect.deflate(r * 0.28),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xFF8A5A00).withValues(alpha: 0.8),
      );
    }
    if (front) {
      final u = size.width / 100;
      for (var i = 0; i < 9; i++) {
        final cx = size.width * (0.08 + i * 0.105);
        final stackH = (2 + _rand(i + 1200) * 4).round();
        for (var j = 0; j < stackH; j++) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(cx, size.height * 0.90 - j * 2.6 * u),
              width: 11 * u,
              height: 3.6 * u,
            ),
            Paint()
              ..color = j.isEven
                  ? const Color(0xFFFFC107)
                  : const Color(0xFFD4AF37),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(EntryEffectPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.effectId != effectId;
}
