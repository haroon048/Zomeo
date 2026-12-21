import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final Color color;
  const AppLogo({super.key, this.size = 48, this.color = AppTheme.gold});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LogoPainter(color)),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color color;
  _LogoPainter(this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.083
      ..strokeCap = StrokeCap.round;
    final barPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.062
      ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: size.width * 0.35),
      -0.4,
      4.6,
      false,
      arcPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.79, size.height * 0.29),
      size.width * 0.066,
      dotPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.5, size.height * 0.35),
      Offset(size.width * 0.5, size.height * 0.65),
      barPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.4, size.height * 0.44),
      Offset(size.width * 0.4, size.height * 0.56),
      barPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.6, size.height * 0.42),
      Offset(size.width * 0.6, size.height * 0.58),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
