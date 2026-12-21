import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Golden Colourful ID Badge: golden wings + crown frame, golden
/// "ID" label and the ID number in rainbow colours, one colour per
/// digit. Only for special/golden ID users; normal users keep the
/// plain white ID text. The number is dynamic database text.
class GoldenIdBadge extends StatelessWidget {
  final String id;
  final double scale;
  const GoldenIdBadge({super.key, required this.id, this.scale = 1});

  static const _rainbow = [
    Color(0xFFFF2D2D),
    Color(0xFFFF7A00),
    Color(0xFFFFC400),
    Color(0xFF35D435),
    Color(0xFF00B7FF),
    Color(0xFF7C4DFF),
    Color(0xFFFF2D95),
    Color(0xFF00E5C0),
  ];

  @override
  Widget build(BuildContext context) {
    final digits = id.trim().isEmpty ? '—' : id.trim();
    final h = 30.0 * scale;
    return SizedBox(
      height: h + 12 * scale,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          CustomPaint(
            size: Size((digits.length * 15 + 86) * scale, h + 12 * scale),
            painter: _GoldenBadgePainter(),
          ),
          Padding(
            padding: EdgeInsets.only(top: 7 * scale),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'ID',
                  style: TextStyle(
                    fontSize: 15 * scale,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: const Color(0xFFFFD54F),
                    shadows: const [
                      Shadow(color: Color(0xFF7A4D00), offset: Offset(0, 1)),
                    ],
                  ),
                ),
                SizedBox(width: 5 * scale),
                for (var i = 0; i < digits.length; i++)
                  Text(
                    digits[i],
                    style: TextStyle(
                      fontSize: 17 * scale,
                      fontWeight: FontWeight.w900,
                      color: _rainbow[i % _rainbow.length],
                      shadows: const [
                        Shadow(color: Colors.black, offset: Offset(0, 1.2)),
                        Shadow(color: Color(0xFFFFD54F), blurRadius: 4),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldenBadgePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final plate = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.30, w * 0.72, h * 0.58),
      Radius.circular(h * 0.20),
    );
    // Wings left and right, layered golden feathers.
    for (final flip in [1.0, -1.0]) {
      canvas.save();
      canvas.translate(w / 2, 0);
      canvas.scale(flip, 1);
      for (var i = 0; i < 4; i++) {
        final y = h * (0.38 + i * 0.13);
        final len = w * (0.20 - i * 0.018);
        final path = Path()
          ..moveTo(w * 0.30, y)
          ..quadraticBezierTo(
            w * 0.30 + len * 0.55,
            y - h * 0.16,
            w * 0.30 + len,
            y - h * 0.05,
          )
          ..quadraticBezierTo(
            w * 0.30 + len * 0.5,
            y + h * 0.10,
            w * 0.30,
            y + h * 0.09,
          )
          ..close();
        canvas.drawPath(
          path,
          Paint()
            ..shader = LinearGradient(
              colors: const [Color(0xFFFFE082), Color(0xFFB8860B)],
            ).createShader(Rect.fromLTWH(w * 0.3, y - h * 0.16, len, h * 0.3)),
        );
      }
      canvas.restore();
    }
    // Dark plate with golden border and glow.
    canvas.drawRRect(
      plate,
      Paint()
        ..color = const Color(0xFFFFB300).withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawRRect(
      plate,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF16264D), Color(0xFF050A1E)],
        ).createShader(plate.outerRect),
    );
    canvas.drawRRect(
      plate,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, h * 0.045)
        ..shader = const LinearGradient(
          colors: [
            Color(0xFFFFF3C4),
            Color(0xFFD4AF37),
            Color(0xFF8A5A00),
            Color(0xFFFFD54F),
          ],
        ).createShader(plate.outerRect),
    );
    // Crown on top centre.
    final cx = w / 2;
    final cw = h * 0.62;
    final top = h * 0.02;
    final crown = Path()
      ..moveTo(cx - cw / 2, top + h * 0.30)
      ..lineTo(cx - cw / 2, top + h * 0.10)
      ..lineTo(cx - cw * 0.24, top + h * 0.24)
      ..lineTo(cx, top)
      ..lineTo(cx + cw * 0.24, top + h * 0.24)
      ..lineTo(cx + cw / 2, top + h * 0.10)
      ..lineTo(cx + cw / 2, top + h * 0.30)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF3C4), Color(0xFFD4AF37), Color(0xFF8A5A00)],
        ).createShader(Rect.fromLTWH(cx - cw / 2, top, cw, h * 0.3)),
    );
    canvas.drawCircle(
      Offset(cx, top + h * 0.20),
      h * 0.045,
      Paint()..color = const Color(0xFFDC2626),
    );
    // Diamond below plate.
    final dy = h * 0.94;
    final diamond = Path()
      ..moveTo(cx, dy - h * 0.09)
      ..lineTo(cx + h * 0.07, dy)
      ..lineTo(cx, dy + h * 0.09)
      ..lineTo(cx - h * 0.07, dy)
      ..close();
    canvas.drawPath(diamond, Paint()..color = const Color(0xFFBDEBFF));
  }

  @override
  bool shouldRepaint(_GoldenBadgePainter old) => false;
}

/// Plain ID for normal users, golden badge for golden users.
class IdBadge extends StatelessWidget {
  final String id;
  final bool golden;
  final double scale;
  final Color plainColor;
  const IdBadge({
    super.key,
    required this.id,
    this.golden = false,
    this.scale = 1,
    this.plainColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    if (golden && id.trim().isNotEmpty) {
      return GoldenIdBadge(id: id, scale: scale);
    }
    return Text(
      'ID $id',
      style: TextStyle(
        fontSize: 12 * scale,
        fontWeight: FontWeight.w700,
        color: plainColor,
      ),
    );
  }
}
