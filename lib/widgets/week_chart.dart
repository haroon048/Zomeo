import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class WeekChart extends StatelessWidget {
  final String title;
  final List<double> lastWeek;
  final List<double> thisWeek;
  final List<String> labels;
  final List<String> yLabels;
  final double yMax;
  final String peakLast;
  final String peakThis;
  const WeekChart({
    super.key,
    required this.title,
    required this.lastWeek,
    required this.thisWeek,
    required this.labels,
    required this.yLabels,
    required this.yMax,
    required this.peakLast,
    required this.peakThis,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(title, style: AppTheme.body(14, weight: FontWeight.w700)),
              _legend(const Color(0xFF50C9C3), 'Last week'),
              _legend(const Color(0xFF4A3FD4), 'This week'),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 140,
            child: CustomPaint(
              size: Size.infinite,
              painter: _LineChartPainter(
                lastWeek: lastWeek,
                thisWeek: thisWeek,
                yLabels: yLabels,
                yMax: yMax,
                peakLast: peakLast,
                peakThis: peakThis,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 44),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: labels
                  .map(
                    (l) => Expanded(
                      child: Text(
                        l,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(11, color: AppTheme.muted),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: AppTheme.body(11, color: AppTheme.muted)),
      ],
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> lastWeek;
  final List<double> thisWeek;
  final List<String> yLabels;
  final double yMax;
  final String peakLast;
  final String peakThis;
  _LineChartPainter({
    required this.lastWeek,
    required this.thisWeek,
    required this.yLabels,
    required this.yMax,
    required this.peakLast,
    required this.peakThis,
  });

  static const double _left = 44;

  @override
  void paint(Canvas canvas, Size size) {
    final chartWidth = size.width - _left;
    final gridPaint = Paint()
      ..color = AppTheme.line
      ..strokeWidth = 1;
    for (int i = 0; i < yLabels.length; i++) {
      final y =
          size.height - 14 - (i / (yLabels.length - 1)) * (size.height - 28);
      canvas.drawLine(Offset(_left, y), Offset(size.width, y), gridPaint);
      final textPainter = TextPainter(
        text: TextSpan(
          text: yLabels[i],
          style: const TextStyle(fontSize: 10, color: AppTheme.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(canvas, Offset(0, y - 6));
    }
    Offset point(List<double> values, int i) {
      final x = _left + chartWidth * (i / (values.length - 1));
      final y = size.height - 14 - (values[i] / yMax) * (size.height - 28);
      return Offset(x, y);
    }

    void drawLine(List<double> values, Color color, String peak) {
      final path = Path();
      for (int i = 0; i < values.length; i++) {
        final p = point(values, i);
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          final prev = point(values, i - 1);
          final midX = (prev.dx + p.dx) / 2;
          path.cubicTo(midX, prev.dy, midX, p.dy, p.dx, p.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2.5
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round,
      );
      for (int i = 0; i < values.length; i++) {
        canvas.drawCircle(point(values, i), 3, Paint()..color = color);
      }
      int peakIndex = 0;
      for (int i = 1; i < values.length; i++) {
        if (values[i] > values[peakIndex]) peakIndex = i;
      }
      final peakPoint = point(values, peakIndex);
      canvas.drawCircle(peakPoint, 4, Paint()..color = color);
      canvas.drawCircle(
        peakPoint,
        7,
        Paint()..color = color.withValues(alpha: 0.25),
      );
      final textPainter = TextPainter(
        text: TextSpan(
          text: peak,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.text,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final tx = (peakPoint.dx - textPainter.width / 2)
          .clamp(_left, size.width - textPainter.width)
          .toDouble();
      final ty = (peakPoint.dy - 20).clamp(0.0, size.height - 14).toDouble();
      textPainter.paint(canvas, Offset(tx, ty));
    }

    drawLine(lastWeek, const Color(0xFF50C9C3), peakLast);
    drawLine(thisWeek, const Color(0xFF4A3FD4), peakThis);
  }

  @override
  bool shouldRepaint(covariant _LineChartPainter old) =>
      old.lastWeek != lastWeek || old.thisWeek != thisWeek || old.yMax != yMax;
}
