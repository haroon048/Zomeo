import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum _NavIcon { home, game, globe, mail, person }

class BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;
  final int unread;
  const BottomNav({
    super.key,
    required this.index,
    required this.onTap,
    required this.onCreate,
    this.unread = 0,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 2),
        child: Container(
          height: 76,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFFFE3B3), width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0x2E7A4A00),
                blurRadius: 22,
                offset: Offset(0, 8),
              ),
              BoxShadow(
                color: Color(0x14FF9E2C),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              _item(0, 'Home', _NavIcon.home),
              _item(1, 'Game', _NavIcon.game),
              _createItem(),
              _item(2, 'Message', _NavIcon.mail),
              _item(3, 'Me', _NavIcon.person),
            ],
          ),
        ),
      ),
    );
  }

  Widget _createItem() {
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Create room',
        child: InkWell(
          onTap: onCreate,
          borderRadius: BorderRadius.circular(999),
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 54,
                height: 54,
                child: Center(
                  child: _GoldenIcon(icon: _NavIcon.globe, size: 40),
                ),
              ),
              SizedBox(height: 1),
              _NavLabel('Create', selected: false),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, String label, _NavIcon icon) {
    final selected = index == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => onTap(i),
          onLongPress: i == 0 ? onCreate : null,
          borderRadius: BorderRadius.circular(999),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    width: 54,
                    height: 54,
                    transform: Matrix4.translationValues(
                      0,
                      selected ? -14 : 0,
                      0,
                    ),
                    decoration: selected
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const RadialGradient(
                              center: Alignment(-0.35, -0.45),
                              radius: 1.1,
                              colors: [
                                Color(0xFFFFE082),
                                Color(0xFFFF8A3D),
                                Color(0xFFE51B23),
                              ],
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFC94D),
                              width: 3,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x66E51B23),
                                blurRadius: 14,
                                offset: Offset(0, 6),
                              ),
                            ],
                          )
                        : null,
                    alignment: Alignment.center,
                    child: _GoldenIcon(
                      icon: icon,
                      size: selected ? 36 : 38,
                      onBadge: selected,
                    ),
                  ),
                  if (i == 2 && unread > 0)
                    Positioned(
                      top: selected ? -18 : -4,
                      right: 2,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF2E88),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text(
                          unread > 99 ? '99+' : '$unread',
                          maxLines: 1,
                          style: AppTheme.body(
                            9,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 1),
              _NavLabel(label, selected: selected),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavLabel extends StatelessWidget {
  final String text;
  final bool selected;
  const _NavLabel(this.text, {required this.selected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 14,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: AppTheme.body(
            10.5,
            weight: selected ? FontWeight.w800 : FontWeight.w700,
            color: selected ? const Color(0xFFD97706) : const Color(0xFF9A7B4F),
          ),
        ),
      ),
    );
  }
}

class _GoldenIcon extends StatelessWidget {
  final _NavIcon icon;
  final double size;
  final bool onBadge;
  const _GoldenIcon({
    required this.icon,
    required this.size,
    this.onBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _GoldenIconPainter(icon, onBadge),
    );
  }
}

class _GoldenIconPainter extends CustomPainter {
  final _NavIcon icon;
  final bool onBadge;
  const _GoldenIconPainter(this.icon, this.onBadge);

  Paint _gold(Rect r, {bool light = false}) {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: onBadge
            ? const [Color(0xFFFFFFFF), Color(0xFFFFE9A8), Color(0xFFFFC94D)]
            : light
            ? const [Color(0xFFFFF3C4), Color(0xFFFFD54F), Color(0xFFF59E0B)]
            : const [Color(0xFFFFE082), Color(0xFFFFB300), Color(0xFFD97706)],
      ).createShader(r);
  }

  Paint get _dark =>
      Paint()
        ..color = onBadge ? const Color(0xFFB45309) : const Color(0xFF92400E);
  Paint get _shine => Paint()..color = Colors.white.withValues(alpha: 0.75);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.drawOval(
      Rect.fromLTWH(s * 0.18, s * 0.84, s * 0.64, s * 0.1),
      Paint()..color = const Color(0xFF92400E).withValues(alpha: 0.18),
    );
    switch (icon) {
      case _NavIcon.home:
        _home(canvas, s);
      case _NavIcon.game:
        _game(canvas, s);
      case _NavIcon.globe:
        _globe(canvas, s);
      case _NavIcon.mail:
        _mail(canvas, s);
      case _NavIcon.person:
        _person(canvas, s);
    }
  }

  void _home(Canvas c, double s) {
    final body = Path()
      ..moveTo(s * 0.22, s * 0.88)
      ..lineTo(s * 0.22, s * 0.52)
      ..lineTo(s * 0.78, s * 0.52)
      ..lineTo(s * 0.78, s * 0.88)
      ..close();
    c.drawPath(body, _gold(Rect.fromLTWH(0, 0, s, s)));
    final dome = Path()
      ..moveTo(s * 0.24, s * 0.54)
      ..quadraticBezierTo(s * 0.26, s * 0.3, s * 0.5, s * 0.2)
      ..quadraticBezierTo(s * 0.74, s * 0.3, s * 0.76, s * 0.54)
      ..close();
    c.drawPath(dome, _gold(Rect.fromLTWH(0, 0, s, s), light: true));
    c.drawLine(
      Offset(s * 0.5, s * 0.2),
      Offset(s * 0.5, s * 0.1),
      _dark..strokeWidth = s * 0.045,
    );
    c.drawCircle(
      Offset(s * 0.5, s * 0.09),
      s * 0.045,
      _gold(Rect.fromLTWH(0, 0, s, s)),
    );
    for (final x in [0.16, 0.84]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(s * (x - 0.035), s * 0.42, s * 0.07, s * 0.46),
          Radius.circular(s * 0.03),
        ),
        _gold(Rect.fromLTWH(0, 0, s, s)),
      );
      c.drawCircle(
        Offset(s * x, s * 0.4),
        s * 0.055,
        _gold(Rect.fromLTWH(0, 0, s, s), light: true),
      );
    }
    final door = Path()
      ..moveTo(s * 0.42, s * 0.88)
      ..lineTo(s * 0.42, s * 0.68)
      ..quadraticBezierTo(s * 0.5, s * 0.58, s * 0.58, s * 0.68)
      ..lineTo(s * 0.58, s * 0.88)
      ..close();
    c.drawPath(door, _dark);
    c.drawOval(Rect.fromLTWH(s * 0.3, s * 0.3, s * 0.16, s * 0.07), _shine);
  }

  void _game(Canvas c, double s) {
    final body = Path()
      ..moveTo(s * 0.3, s * 0.3)
      ..lineTo(s * 0.7, s * 0.3)
      ..quadraticBezierTo(s * 0.92, s * 0.32, s * 0.9, s * 0.62)
      ..quadraticBezierTo(s * 0.88, s * 0.84, s * 0.72, s * 0.8)
      ..lineTo(s * 0.6, s * 0.68)
      ..lineTo(s * 0.4, s * 0.68)
      ..lineTo(s * 0.28, s * 0.8)
      ..quadraticBezierTo(s * 0.12, s * 0.84, s * 0.1, s * 0.62)
      ..quadraticBezierTo(s * 0.08, s * 0.32, s * 0.3, s * 0.3)
      ..close();
    c.drawPath(body, _gold(Rect.fromLTWH(0, 0, s, s)));
    c.drawOval(Rect.fromLTWH(s * 0.2, s * 0.34, s * 0.34, s * 0.1), _shine);
    final dpad = Paint()..color = const Color(0xFFB45309);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.24, s * 0.47, s * 0.2, s * 0.07),
        Radius.circular(s * 0.03),
      ),
      dpad,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s * 0.305, s * 0.405, s * 0.07, s * 0.2),
        Radius.circular(s * 0.03),
      ),
      dpad,
    );
    const dots = [
      (0.68, 0.44, Color(0xFFE51B23)),
      (0.78, 0.54, Color(0xFF22A06B)),
      (0.58, 0.54, Color(0xFF2563EB)),
      (0.68, 0.64, Color(0xFFF59E0B)),
    ];
    for (final (x, y, color) in dots) {
      c.drawCircle(Offset(s * x, s * y), s * 0.045, Paint()..color = color);
      c.drawCircle(Offset(s * (x - 0.015), s * (y - 0.015)), s * 0.015, _shine);
    }
  }

  void _globe(Canvas c, double s) {
    final center = Offset(s * 0.5, s * 0.48);
    c.drawCircle(center, s * 0.31, _gold(Rect.fromLTWH(0, 0, s, s)));
    final line = Paint()
      ..color = const Color(0xFFB45309).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.028;
    c.drawOval(
      Rect.fromCenter(center: center, width: s * 0.34, height: s * 0.62),
      line,
    );
    c.drawLine(Offset(s * 0.19, s * 0.48), Offset(s * 0.81, s * 0.48), line);
    c.drawArc(
      Rect.fromCenter(center: center, width: s * 0.56, height: s * 0.3),
      0.15,
      math.pi - 0.3,
      false,
      line,
    );
    c.drawOval(Rect.fromLTWH(s * 0.3, s * 0.24, s * 0.2, s * 0.1), _shine);
    final ring = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFE082), Color(0xFFD97706)],
      ).createShader(Rect.fromLTWH(0, 0, s, s))
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.055;
    c.save();
    c.translate(s * 0.5, s * 0.52);
    c.rotate(-0.32);
    c.drawOval(
      Rect.fromCenter(center: Offset.zero, width: s * 0.96, height: s * 0.34),
      ring,
    );
    c.restore();
  }

  void _mail(Canvas c, double s) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.1, s * 0.26, s * 0.8, s * 0.54),
      Radius.circular(s * 0.09),
    );
    c.drawRRect(rect, _gold(Rect.fromLTWH(0, 0, s, s)));
    final flap = Path()
      ..moveTo(s * 0.12, s * 0.3)
      ..lineTo(s * 0.5, s * 0.62)
      ..lineTo(s * 0.88, s * 0.3)
      ..lineTo(s * 0.88, s * 0.24)
      ..lineTo(s * 0.12, s * 0.24)
      ..close();
    c.drawPath(flap, _gold(Rect.fromLTWH(0, 0, s, s), light: true));
    final edge = Paint()
      ..color = const Color(0xFFB45309).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.03;
    c.drawLine(Offset(s * 0.13, s * 0.77), Offset(s * 0.42, s * 0.52), edge);
    c.drawLine(Offset(s * 0.87, s * 0.77), Offset(s * 0.58, s * 0.52), edge);
    c.drawOval(Rect.fromLTWH(s * 0.18, s * 0.3, s * 0.24, s * 0.07), _shine);
  }

  void _person(Canvas c, double s) {
    c.drawCircle(
      Offset(s * 0.5, s * 0.34),
      s * 0.19,
      _gold(Rect.fromLTWH(0, 0, s, s), light: true),
    );
    final shoulders = Path()
      ..moveTo(s * 0.14, s * 0.9)
      ..quadraticBezierTo(s * 0.16, s * 0.58, s * 0.5, s * 0.56)
      ..quadraticBezierTo(s * 0.84, s * 0.58, s * 0.86, s * 0.9)
      ..close();
    c.drawPath(shoulders, _gold(Rect.fromLTWH(0, 0, s, s)));
    c.drawOval(Rect.fromLTWH(s * 0.38, s * 0.2, s * 0.15, s * 0.08), _shine);
    c.drawOval(Rect.fromLTWH(s * 0.26, s * 0.64, s * 0.22, s * 0.08), _shine);
  }

  @override
  bool shouldRepaint(_GoldenIconPainter old) =>
      old.icon != icon || old.onBadge != onBadge;
}
