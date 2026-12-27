import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/gift_model.dart';
import '../services/cloudinary_service.dart';

/// Premium photorealistic per-gift artwork bundled as transparent WebP
/// assets (one detailed render per catalog gift, emoji gifts included).
/// The drawn painter below remains only as a fallback for unknown gift ids.
class GiftArt extends StatelessWidget {
  final GiftModel gift;
  final double size;
  const GiftArt({super.key, required this.gift, this.size = 56});

  @override
  Widget build(BuildContext context) {
    // Custom gift from the Global Manager Panel: exact uploaded
    // media. A video gift shows its poster frame here; the
    // centre popup plays the video itself.
    if (gift.mediaUrl.isNotEmpty) {
      final url = gift.isVideo
          ? CloudinaryService.videoPosterUrl(gift.mediaUrl)
          : gift.mediaUrl;
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.network(
              url,
              cacheWidth: (size * 2).round(),
              width: size,
              height: size,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.card_giftcard,
                size: size * 0.7,
                color: const Color(0xFFFFD54F),
              ),
            ),
            if (gift.isVideo)
              Icon(
                Icons.play_circle_fill,
                size: size * 0.34,
                color: Colors.white.withValues(alpha: 0.9),
              ),
          ],
        ),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: Image.asset(
        'assets/gifts/${gift.id}.webp',
        cacheWidth: (size * 2).round(),
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) =>
            gift.id.startsWith('emoji-')
            ? Center(
                child: Text(gift.icon, style: TextStyle(fontSize: size * 0.78)),
              )
            : CustomPaint(painter: _GiftPainter(gift)),
      ),
    );
  }
}

const _gold = Color(0xFFFFC107);
const _goldDark = Color(0xFFB8860B);
const _pink = Color(0xFFFF5C8A);
const _red = Color(0xFFE8433F);
const _cream = Color(0xFFFFF3D6);
const _brown = Color(0xFF7A4A21);
const _dark = Color(0xFF2B2118);

class _GiftPainter extends CustomPainter {
  final GiftModel gift;
  _GiftPainter(this.gift);

  late Canvas c;

  Paint _f(Color color) => Paint()..color = color;
  Paint _s(Color color, double w) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void ell(double x, double y, double rx, double ry, Color color) => c.drawOval(
    Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
    _f(color),
  );
  void circ(double x, double y, double r, Color color) =>
      c.drawCircle(Offset(x, y), r, _f(color));
  void ring(double x, double y, double r, Color color, double w) =>
      c.drawCircle(Offset(x, y), r, _s(color, w));
  void line(
    double x1,
    double y1,
    double x2,
    double y2,
    Color color,
    double w,
  ) => c.drawLine(Offset(x1, y1), Offset(x2, y2), _s(color, w));
  void rrect(double x, double y, double w, double h, double r, Color color) =>
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        _f(color),
      );
  void poly(List<Offset> pts, Color color) {
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    p.close();
    c.drawPath(p, _f(color));
  }

  void path(
    List<List<double>> cmds,
    Color color, {
    bool stroke = false,
    double w = 3,
  }) {
    final p = Path();
    for (final cmd in cmds) {
      switch (cmd.length) {
        case 2:
          if (cmd == cmds.first) {
            p.moveTo(cmd[0], cmd[1]);
          } else {
            p.lineTo(cmd[0], cmd[1]);
          }
        case 4:
          p.quadraticBezierTo(cmd[0], cmd[1], cmd[2], cmd[3]);
        case 6:
          p.cubicTo(cmd[0], cmd[1], cmd[2], cmd[3], cmd[4], cmd[5]);
      }
    }
    p.close();
    c.drawPath(p, stroke ? _s(color, w) : _f(color));
  }

  void heart(double x, double y, double w, Color color) {
    final h = w * 0.92;
    path([
      [x, y + h * 0.42],
      [x - w * 0.62, y - h * 0.08, x - w * 0.34, y - h * 0.55, x, y - h * 0.18],
      [x + w * 0.34, y - h * 0.55, x + w * 0.62, y - h * 0.08, x, y + h * 0.42],
    ], color);
    ell(
      x - w * 0.2,
      y - h * 0.16,
      w * 0.11,
      h * 0.07,
      Colors.white.withValues(alpha: .55),
    );
  }

  void star(double x, double y, double r, Color color, {int points = 5}) {
    final pts = <Offset>[];
    for (var i = 0; i < points * 2; i++) {
      final rad = i.isEven ? r : r * 0.48;
      final a = -math.pi / 2 + i * math.pi / points;
      pts.add(Offset(x + rad * math.cos(a), y + rad * math.sin(a)));
    }
    poly(pts, color);
  }

  void sparkle(
    double x,
    double y,
    double r, [
    Color color = const Color(0xFFFFE082),
  ]) {
    path([
      [x, y - r],
      [x + r * .22, y - r * .22, x + r, y],
      [x + r * .22, y + r * .22, x, y + r],
      [x - r * .22, y + r * .22, x - r, y],
      [x - r * .22, y - r * .22, x, y - r],
    ], color);
  }

  void eye(double x, double y, [double r = 2.6]) {
    circ(x, y, r, _dark);
    circ(x + r * .35, y - r * .35, r * .38, Colors.white);
  }

  void flowerHead(double x, double y, double r, Color petal, Color center) {
    for (var i = 0; i < 6; i++) {
      final a = i * math.pi / 3;
      ell(
        x + r * .62 * math.cos(a),
        y + r * .62 * math.sin(a),
        r * .48,
        r * .48,
        petal,
      );
    }
    circ(x, y, r * .42, center);
    circ(x - r * .12, y - r * .12, r * .13, Colors.white.withValues(alpha: .6));
  }

  void roseHead(double x, double y, double r, Color color) {
    circ(x, y, r, color);
    ring(x, y, r * .68, Color.lerp(color, Colors.black, .25)!, r * .16);
    ring(x, y, r * .4, Color.lerp(color, Colors.white, .25)!, r * .14);
    circ(x, y, r * .16, Color.lerp(color, Colors.black, .2)!);
    ell(
      x - r * .35,
      y - r * .45,
      r * .3,
      r * .16,
      Colors.white.withValues(alpha: .35),
    );
  }

  void crownShape(double x, double y, double w, double h) {
    poly([
      Offset(x - w / 2, y + h / 2),
      Offset(x - w / 2, y - h / 2),
      Offset(x - w / 4, y),
      Offset(x, y - h * .72),
      Offset(x + w / 4, y),
      Offset(x + w / 2, y - h / 2),
      Offset(x + w / 2, y + h / 2),
    ], _gold);
    rrect(x - w / 2, y + h / 2 - 5, w, 7, 3, _goldDark);
    circ(x - w / 2, y - h / 2 - 2, 4, _gold);
    circ(x, y - h * .72 - 2, 4.5, _gold);
    circ(x + w / 2, y - h / 2 - 2, 4, _gold);
    circ(x, y + h * .12, 5, _red);
    circ(x - w * .3, y + h * .18, 3.6, const Color(0xFF38BDF8));
    circ(x + w * .3, y + h * .18, 3.6, const Color(0xFF34D399));
  }

  void lionFace(double x, double y, double r, {bool cub = false}) {
    final mane = cub ? const Color(0xFFF0A04B) : const Color(0xFFD97706);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      circ(x + r * .92 * math.cos(a), y + r * .92 * math.sin(a), r * .34, mane);
    }
    circ(x, y, r * .95, mane);
    circ(x - r * .58, y - r * .62, r * .24, mane);
    circ(x + r * .58, y - r * .62, r * .24, mane);
    circ(x - r * .58, y - r * .62, r * .12, _pink);
    circ(x + r * .58, y - r * .62, r * .12, _pink);
    circ(x, y, r * .72, const Color(0xFFFFD9A0));
    ell(x, y + r * .34, r * .4, r * .3, _cream);
    eye(x - r * .3, y - r * .12, r * .09);
    eye(x + r * .3, y - r * .12, r * .09);
    poly([
      Offset(x - r * .14, y + r * .16),
      Offset(x + r * .14, y + r * .16),
      Offset(x, y + r * .32),
    ], const Color(0xFFB45309));
    path(
      [
        [x, y + r * .32],
        [x, y + r * .44],
        [x - r * .18, y + r * .52, x - r * .3, y + r * .4],
      ],
      _dark,
      stroke: true,
      w: 2,
    );
    path(
      [
        [x, y + r * .44],
        [x + r * .18, y + r * .52, x + r * .3, y + r * .4],
      ],
      _dark,
      stroke: true,
      w: 2,
    );
    ell(
      x - r * .52,
      y + r * .28,
      r * .16,
      r * .1,
      _pink.withValues(alpha: .65),
    );
    ell(
      x + r * .52,
      y + r * .28,
      r * .16,
      r * .1,
      _pink.withValues(alpha: .65),
    );
    if (cub) {
      poly([
        Offset(x + r * .42, y - r * .95),
        Offset(x + r * .78, y - r * 1.12),
        Offset(x + r * .74, y - r * .72),
      ], _pink);
      poly([
        Offset(x + r * .42, y - r * .95),
        Offset(x + r * .12, y - r * 1.14),
        Offset(x + r * .14, y - r * .7),
      ], _pink);
      circ(x + r * .43, y - r * .93, r * .11, _red);
    }
  }

  void catFace(double x, double y, double r, Color fur) {
    poly([
      Offset(x - r * .75, y - r * .35),
      Offset(x - r * .85, y - r * 1.05),
      Offset(x - r * .25, y - r * .72),
    ], fur);
    poly([
      Offset(x + r * .75, y - r * .35),
      Offset(x + r * .85, y - r * 1.05),
      Offset(x + r * .25, y - r * .72),
    ], fur);
    poly([
      Offset(x - r * .68, y - r * .52),
      Offset(x - r * .72, y - r * .88),
      Offset(x - r * .4, y - r * .66),
    ], _pink);
    poly([
      Offset(x + r * .68, y - r * .52),
      Offset(x + r * .72, y - r * .88),
      Offset(x + r * .4, y - r * .66),
    ], _pink);
    ell(x, y, r, r * .88, fur);
    eye(x - r * .34, y - r * .08, r * .1);
    eye(x + r * .34, y - r * .08, r * .1);
    poly([
      Offset(x - r * .12, y + r * .2),
      Offset(x + r * .12, y + r * .2),
      Offset(x, y + r * .36),
    ], _pink);
    line(
      x - r * .45,
      y + r * .3,
      x - r * 1.05,
      y + r * .18,
      Colors.white70,
      1.6,
    );
    line(
      x - r * .45,
      y + r * .42,
      x - r * 1.0,
      y + r * .5,
      Colors.white70,
      1.6,
    );
    line(
      x + r * .45,
      y + r * .3,
      x + r * 1.05,
      y + r * .18,
      Colors.white70,
      1.6,
    );
    line(
      x + r * .45,
      y + r * .42,
      x + r * 1.0,
      y + r * .5,
      Colors.white70,
      1.6,
    );
    ell(x - r * .58, y + r * .34, r * .17, r * .1, _pink.withValues(alpha: .6));
    ell(x + r * .58, y + r * .34, r * .17, r * .1, _pink.withValues(alpha: .6));
  }

  void cakeShape({bool birthday = false}) {
    ell(50, 86, 34, 6, Colors.black.withValues(alpha: .25));
    ell(50, 84, 36, 7, const Color(0xFFB8C4D8));
    ell(50, 82, 36, 7, const Color(0xFFE8EEF7));
    rrect(24, 58, 52, 24, 5, const Color(0xFFFF8FB3));
    rrect(24, 58, 52, 9, 5, const Color(0xFFFF5C8A));
    for (final x in [30.0, 42.0, 54.0, 66.0]) {
      circ(x, 68, 4, const Color(0xFFFF5C8A));
    }
    rrect(32, 40, 36, 20, 5, _cream);
    rrect(32, 40, 36, 8, 5, Colors.white);
    for (final x in [38.0, 50.0, 62.0]) {
      circ(x, 49, 3.4, Colors.white);
    }
    if (birthday) {
      for (final x in [40.0, 50.0, 60.0]) {
        rrect(x - 2, 24, 4, 16, 2, const Color(0xFF38BDF8));
        ell(x, 19, 3.4, 5.5, const Color(0xFFFFB020));
        ell(x, 20, 1.6, 3, const Color(0xFFFFE082));
      }
      sparkle(22, 30, 6);
      sparkle(80, 26, 7);
      circ(28, 72, 2.4, _gold);
      circ(50, 74, 2.4, const Color(0xFF38BDF8));
      circ(70, 72, 2.4, const Color(0xFF34D399));
    } else {
      circ(50, 34, 7, _red);
      ell(47, 31, 2.4, 1.8, Colors.white.withValues(alpha: .7));
      path(
        [
          [50, 28],
          [56, 20, 62, 20],
        ],
        const Color(0xFF2E7D32),
        stroke: true,
        w: 2.4,
      );
      ell(63, 20, 6, 3.4, const Color(0xFF43A047));
    }
  }

  void castleShape({bool sea = false}) {
    if (sea) {
      ell(50, 88, 40, 8, const Color(0xFF0284C7));
      ell(34, 84, 22, 6, const Color(0xFF38BDF8));
      ell(68, 85, 20, 6, const Color(0xFF0EA5E9));
    }
    final wall = sea ? const Color(0xFF7DD3FC) : const Color(0xFFC7B8E8);
    final roof = sea ? const Color(0xFF0369A1) : const Color(0xFF7C3AED);
    rrect(18, 44, 16, 42, 3, wall);
    rrect(66, 44, 16, 42, 3, wall);
    rrect(34, 36, 32, 50, 3, Color.lerp(wall, Colors.white, .25)!);
    poly([Offset(14, 46), Offset(26, 24), Offset(38, 46)], roof);
    poly([Offset(62, 46), Offset(74, 24), Offset(86, 46)], roof);
    poly([Offset(30, 38), Offset(50, 12), Offset(70, 38)], roof);
    line(50, 12, 50, 4, _goldDark, 2);
    poly([Offset(50, 4), Offset(62, 7), Offset(50, 11)], _red);
    for (final x in [26.0, 74.0]) {
      rrect(x - 3.5, 54, 7, 11, 3.5, const Color(0xFFFFE082));
    }
    rrect(46, 46, 8, 12, 4, const Color(0xFFFFE082));
    path([
      [42, 86],
      [42, 70, 58, 70],
      [58, 86],
    ], _brown);
    circ(54, 79, 1.8, _gold);
    if (!sea) {
      for (final p in [Offset(16, 16), Offset(84, 14), Offset(74, 30)]) {
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          line(
            p.dx,
            p.dy,
            p.dx + 8 * math.cos(a),
            p.dy + 8 * math.sin(a),
            i.isEven ? _gold : _pink,
            2,
          );
        }
        circ(p.dx, p.dy, 2.2, Colors.white);
      }
    } else {
      star(20, 20, 6, _gold);
      circ(82, 18, 3, Colors.white70);
      circ(74, 30, 2.2, Colors.white54);
    }
  }

  void ringsShape({bool wedding = false}) {
    ring(40, 58, 22, _gold, 6);
    ring(40, 58, 22, _goldDark, 1.6);
    ring(62, 58, 22, const Color(0xFFE5E7EB), 6);
    ring(62, 58, 22, const Color(0xFF9CA3AF), 1.6);
    poly([
      Offset(40, 22),
      Offset(31, 34),
      Offset(40, 44),
      Offset(49, 34),
    ], const Color(0xFF7DD3FC));
    poly([
      Offset(40, 22),
      Offset(36, 34),
      Offset(40, 44),
    ], Colors.white.withValues(alpha: .65));
    line(31, 34, 49, 34, Colors.white, 1.6);
    sparkle(24, 26, 7);
    sparkle(78, 30, 6);
    if (wedding) {
      heart(51, 40, 20, _pink);
      flowerHead(24, 78, 10, Colors.white, _gold);
      flowerHead(78, 78, 10, _pink, _gold);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    // Soft halo + ground shadow so art sits nicely on the dark panel.
    circ(50, 50, 46, Colors.white.withValues(alpha: .05));
    circ(50, 50, 46, Colors.transparent);
    ell(50, 90, 30, 5, Colors.black.withValues(alpha: .22));
    _draw();
    if (gift.price >= 10000) {
      sparkle(14, 14, 6);
      sparkle(88, 18, 7);
      sparkle(84, 82, 5);
    }
    canvas.restore();
  }

  void _draw() {
    switch (gift.icon) {
      case 'lollipop':
        line(50, 52, 50, 92, Colors.white, 5);
        circ(50, 36, 27, _pink);
        ring(50, 36, 20, Colors.white, 6);
        ring(50, 36, 12, const Color(0xFF38BDF8), 6);
        circ(50, 36, 5.5, _gold);
        ell(40, 24, 8, 5, Colors.white.withValues(alpha: .5));
        poly([Offset(50, 60), Offset(36, 52), Offset(38, 68)], _red);
        poly([Offset(50, 60), Offset(64, 52), Offset(62, 68)], _red);
        circ(50, 60, 4, _goldDark);
      case 'duck':
        ell(48, 66, 30, 20, const Color(0xFFFFD93B));
        poly([
          Offset(20, 58),
          Offset(8, 44),
          Offset(26, 46),
        ], const Color(0xFFF5B301));
        circ(70, 42, 17, const Color(0xFFFFD93B));
        ell(88, 47, 10, 6, const Color(0xFFFF8A3D));
        line(79, 47, 97, 47, const Color(0xFFD96C00), 2);
        eye(74, 38, 3);
        ell(62, 50, 6, 4, _pink.withValues(alpha: .7));
        ell(46, 66, 17, 11, const Color(0xFFF5B301));
        path(
          [
            [34, 62],
            [46, 74, 60, 64],
          ],
          const Color(0xFFD96C00),
          stroke: true,
          w: 2.4,
        );
        ell(50, 88, 34, 6, const Color(0xFF38BDF8).withValues(alpha: .8));
        ell(36, 86, 16, 4, Colors.white.withValues(alpha: .55));
      case 'flower':
        line(50, 58, 50, 90, const Color(0xFF2E7D32), 4);
        ell(38, 76, 11, 5, const Color(0xFF43A047));
        ell(62, 70, 11, 5, const Color(0xFF43A047));
        if (gift.id == 'sister-bond') {
          flowerHead(36, 44, 17, _pink, _gold);
          flowerHead(64, 44, 17, const Color(0xFFC084FC), _gold);
          heart(50, 66, 16, _red);
        } else {
          flowerHead(34, 48, 16, const Color(0xFFC084FC), _gold);
          flowerHead(66, 48, 16, const Color(0xFF38BDF8), _gold);
          flowerHead(50, 32, 19, _pink, _gold);
          poly([
            Offset(38, 84),
            Offset(62, 84),
            Offset(56, 94),
            Offset(44, 94),
          ], const Color(0xFFF59E0B));
        }
      case 'rose':
        line(50, 56, 46, 90, const Color(0xFF2E7D32), 4);
        ell(36, 74, 12, 5.5, const Color(0xFF43A047));
        ell(60, 66, 12, 5.5, const Color(0xFF2E7D32));
        poly([
          Offset(50, 58),
          Offset(40, 44),
          Offset(60, 44),
        ], const Color(0xFF2E7D32));
        roseHead(
          50,
          34,
          21,
          gift.id == 'elf-rose' ? const Color(0xFF9B5CFF) : _red,
        );
        if (gift.id == 'elf-rose') {
          sparkle(22, 22, 7, const Color(0xFFC4B5FD));
          sparkle(80, 30, 6, const Color(0xFFC4B5FD));
          circ(76, 56, 3, _gold);
          circ(24, 54, 2.6, _gold);
        }
      case 'cake':
        cakeShape(birthday: gift.id == 'happy-birthday');
      case 'lion':
        lionFace(50, 52, 34, cub: gift.id == 'little-simba');
        if (gift.id == 'simbas-love') heart(80, 22, 20, _red);
      case 'roar':
        lionFace(42, 52, 32);
        for (var i = 0; i < 3; i++) {
          path(
            [
              [76.0 + i * 8, 38.0 - i * 4],
              [86.0 + i * 8, 52, 76.0 + i * 8, 66.0 + i * 4],
            ],
            _gold,
            stroke: true,
            w: 3.4,
          );
        }
      case 'rocket':
        ell(50, 88, 26, 6, const Color(0xFF7C3AED).withValues(alpha: .7));
        poly([Offset(36, 62), Offset(20, 84), Offset(38, 80)], _red);
        poly([Offset(64, 62), Offset(80, 84), Offset(62, 80)], _red);
        path([
          [50, 6],
          [68, 28, 66, 58],
          [66, 76, 34, 76],
          [34, 58, 32, 28],
        ], Colors.white);
        path([
          [50, 6],
          [62, 22, 64, 38],
          [36, 38, 38, 22],
        ], _red);
        circ(50, 50, 11, const Color(0xFF38BDF8));
        ring(50, 50, 11, _goldDark, 3);
        ell(46, 46, 4, 3, Colors.white.withValues(alpha: .8));
        rrect(38, 70, 24, 7, 3, _gold);
        path([
          [42, 78],
          [50, 98, 58, 78],
        ], const Color(0xFFFF8A3D));
        path([
          [46, 78],
          [50, 90, 54, 78],
        ], _gold);
        star(18, 24, 6, _gold);
        star(84, 34, 5, _gold);
      case 'clover':
        line(50, 56, 44, 90, const Color(0xFF2E7D32), 4);
        for (final p in [
          Offset(36, 38),
          Offset(64, 38),
          Offset(36, 62),
          Offset(64, 62),
        ]) {
          circ(p.dx, p.dy, 17, const Color(0xFF43C04A));
          circ(p.dx - 5, p.dy - 6, 6, Colors.white.withValues(alpha: .35));
        }
        circ(50, 50, 7, const Color(0xFF2E9E3B));
        sparkle(82, 20, 7);
        circ(18, 78, 4, _gold);
        circ(84, 76, 3.4, _gold);
      case 'star':
        star(50, 50, 38, _gold);
        star(50, 50, 38, Colors.transparent);
        path([
          [50, 14],
          [58, 38, 84, 40],
          [62, 56, 70, 82],
          [50, 66],
        ], const Color(0xFFFFE082));
        eye(42, 48, 3);
        eye(58, 48, 3);
        path(
          [
            [42, 58],
            [50, 65, 58, 58],
          ],
          _brown,
          stroke: true,
          w: 2.6,
        );
        ell(34, 56, 6, 4, _pink.withValues(alpha: .8));
        ell(66, 56, 6, 4, _pink.withValues(alpha: .8));
        sparkle(16, 22, 6);
        sparkle(86, 26, 7);
        if (gift.id == 'starry-ode') {
          circ(20, 74, 3, Colors.white);
          circ(82, 72, 3.6, Colors.white);
          line(24, 84, 76, 84, const Color(0xFFC4B5FD), 3);
        }
      case 'heart':
        heart(
          50,
          54,
          62,
          gift.id == 'fantasy-love' ? const Color(0xFF9B5CFF) : _red,
        );
        if (gift.id == 'kiss-u') {
          ell(50, 54, 16, 9, const Color(0xFFFF8FB3));
          path(
            [
              [36, 54],
              [50, 60, 64, 54],
            ],
            const Color(0xFFB3123F),
            stroke: true,
            w: 3,
          );
          heart(80, 24, 18, _pink);
          heart(20, 30, 14, _pink);
        } else if (gift.id == 'valentines-day') {
          heart(76, 30, 24, _pink);
          heart(24, 72, 18, const Color(0xFFFF8FB3));
          sparkle(84, 66, 7);
        } else if (gift.id == 'soulmate') {
          heart(38, 54, 42, _red);
          heart(64, 54, 42, _pink);
          sparkle(50, 20, 8);
        } else {
          sparkle(82, 24, 7);
          sparkle(18, 34, 5);
        }
      case 'gem':
        poly([
          Offset(26, 34),
          Offset(42, 20),
          Offset(58, 20),
          Offset(74, 34),
          Offset(50, 82),
        ], const Color(0xFF38BDF8));
        poly([
          Offset(26, 34),
          Offset(50, 82),
          Offset(42, 34),
        ], const Color(0xFF0284C7));
        poly([
          Offset(74, 34),
          Offset(50, 82),
          Offset(58, 34),
        ], const Color(0xFF7DD3FC));
        poly([
          Offset(42, 20),
          Offset(58, 20),
          Offset(50, 34),
        ], Colors.white.withValues(alpha: .75));
        line(26, 34, 74, 34, Colors.white, 2);
        heart(50, 50, 22, Colors.white.withValues(alpha: .9));
        sparkle(80, 22, 7, Colors.white);
        sparkle(20, 58, 5, Colors.white);
      case 'moon':
        path([
          [66, 12],
          [34, 26, 34, 54],
          [34, 82, 66, 90],
          [50, 74, 50, 50],
          [50, 26, 66, 12],
        ], _gold);
        star(72, 34, 11, const Color(0xFFFFE082));
        star(82, 62, 7, _gold);
        circ(24, 24, 2.6, Colors.white);
        circ(84, 84, 2.6, Colors.white);
        eye(46, 48, 2.6);
        path(
          [
            [40, 60],
            [47, 65, 54, 60],
          ],
          _brown,
          stroke: true,
          w: 2.4,
        );
      case 'crescent':
        path([
          [64, 8],
          [30, 24, 30, 52],
          [30, 80, 64, 92],
          [46, 74, 46, 50],
          [46, 26, 64, 8],
        ], const Color(0xFF2FA84F));
        star(70, 38, 15, Colors.white);
        sparkle(84, 72, 7);
        circ(20, 84, 3, _gold);
      case 'castle':
        castleShape(sea: gift.id == 'sea-castle');
      case 'car':
        ell(50, 84, 38, 6, Colors.black.withValues(alpha: .3));
        path([
          [14, 68],
          [18, 52, 34, 50],
          [42, 36, 58, 36],
          [72, 50, 84, 54],
          [90, 68, 86, 74],
          [16, 74],
        ], _red);
        path([
          [38, 50],
          [46, 40, 56, 40],
          [64, 50],
        ], const Color(0xFFBFE9FF));
        line(51, 40, 51, 50, _red, 3);
        heart(50, 62, 20, Colors.white);
        circ(30, 76, 10, _dark);
        circ(72, 76, 10, _dark);
        circ(30, 76, 4.6, const Color(0xFFCBD5E1));
        circ(72, 76, 4.6, const Color(0xFFCBD5E1));
        ell(86, 62, 5, 3.4, const Color(0xFFFFE082));
        heart(82, 26, 18, _pink);
        heart(20, 32, 13, _pink);
      case 'tent':
        circ(82, 20, 9, _gold);
        poly([
          Offset(50, 22),
          Offset(90, 84),
          Offset(10, 84),
        ], const Color(0xFF0F766E));
        poly([
          Offset(50, 22),
          Offset(90, 84),
          Offset(50, 84),
        ], const Color(0xFF14B8A6));
        poly([
          Offset(50, 48),
          Offset(66, 84),
          Offset(34, 84),
        ], const Color(0xFF134E4A));
        poly([
          Offset(50, 48),
          Offset(58, 84),
          Offset(42, 84),
        ], const Color(0xFFFFE082));
        line(50, 22, 50, 10, _brown, 3);
        poly([Offset(50, 10), Offset(64, 14), Offset(50, 19)], _red);
        for (final x in [18.0, 82.0]) {
          poly([
            Offset(x, 84),
            Offset(x + 7, 58),
            Offset(x + 14, 84),
          ], const Color(0xFF166534));
          poly([
            Offset(x + 1, 68),
            Offset(x + 7, 46),
            Offset(x + 13, 68),
          ], const Color(0xFF22C55E));
        }
        circ(24, 88, 3, _gold);
        circ(76, 88, 3, _gold);
      case 'tree':
        rrect(45, 62, 10, 26, 4, _brown);
        circ(50, 42, 27, const Color(0xFFF5B301));
        circ(32, 54, 18, _gold);
        circ(68, 54, 18, _gold);
        circ(50, 30, 17, const Color(0xFFFFD54F));
        for (final p in [
          Offset(38, 38),
          Offset(60, 32),
          Offset(50, 52),
          Offset(30, 58),
          Offset(70, 58),
          Offset(44, 66),
        ]) {
          circ(p.dx, p.dy, 4.4, _goldDark);
          circ(p.dx - 1.4, p.dy - 1.4, 1.6, const Color(0xFFFFE082));
        }
        ell(50, 90, 30, 5, const Color(0xFFB8860B).withValues(alpha: .6));
        sparkle(18, 24, 6);
        sparkle(84, 28, 7);
      case 'pets':
        catFace(36, 54, 24, const Color(0xFFF5A65B));
        catFace(66, 56, 22, const Color(0xFFC7CEDA));
        heart(51, 26, 26, _red);
        ell(36, 84, 14, 6, const Color(0xFFF5A65B));
        ell(66, 84, 14, 6, const Color(0xFFC7CEDA));
      case 'cat':
        catFace(50, 52, 32, const Color(0xFF8B93A7));
        rrect(36, 78, 28, 8, 4, _red);
        circ(50, 88, 5, _gold);
        sparkle(82, 24, 6);
      case 'waves':
        // Dolphin leaping over waves.
        path([
          [16, 62],
          [34, 30, 62, 26],
          [82, 24, 90, 40],
          [76, 44, 66, 52],
          [48, 66, 28, 70],
        ], const Color(0xFF38BDF8));
        path([
          [28, 64],
          [48, 54, 68, 46],
          [52, 66, 34, 70],
        ], Colors.white.withValues(alpha: .85));
        poly([
          Offset(18, 62),
          Offset(6, 50),
          Offset(10, 68),
        ], const Color(0xFF0284C7));
        poly([
          Offset(50, 30),
          Offset(58, 16),
          Offset(64, 30),
        ], const Color(0xFF0284C7));
        poly([
          Offset(52, 58),
          Offset(44, 74),
          Offset(60, 66),
        ], const Color(0xFF0284C7));
        eye(76, 38, 2.8);
        path(
          [
            [82, 46],
            [88, 48, 92, 44],
          ],
          _dark,
          stroke: true,
          w: 2,
        );
        for (final y in [78.0, 88.0]) {
          path(
            [
              [8, y],
              [22, y - 8, 36, y],
              [50, y + 8, 64, y],
              [78, y - 8, 92, y],
            ],
            const Color(0xFF0EA5E9),
            stroke: true,
            w: 4,
          );
        }
        circ(24, 30, 3, Colors.white70);
        circ(34, 20, 2.4, Colors.white54);
        heart(84, 18, 15, _pink);
      case 'sea':
        heart(50, 48, 56, const Color(0xFF0EA5E9));
        path(
          [
            [28, 52],
            [40, 42, 52, 52],
            [64, 62, 76, 50],
          ],
          Colors.white.withValues(alpha: .8),
          stroke: true,
          w: 3.4,
        );
        path(
          [
            [32, 64],
            [44, 55, 56, 64],
            [66, 72, 74, 63],
          ],
          Colors.white.withValues(alpha: .55),
          stroke: true,
          w: 3,
        );
        circ(70, 24, 4, Colors.white70);
        circ(80, 36, 3, Colors.white54);
        circ(22, 30, 3, Colors.white54);
        star(50, 78, 9, const Color(0xFFFF9A62));
      case 'slide':
        // Cub on a playground slide.
        line(26, 88, 26, 34, const Color(0xFF64748B), 5);
        line(40, 88, 40, 34, const Color(0xFF64748B), 5);
        for (final y in [48.0, 62.0, 76.0]) {
          line(26, y, 40, y, const Color(0xFF94A3B8), 4);
        }
        path([
          [34, 36],
          [62, 58, 88, 66],
          [88, 78, 60, 72],
          [40, 52, 30, 46],
        ], const Color(0xFFFF8A3D));
        path(
          [
            [34, 36],
            [62, 58, 88, 66],
          ],
          const Color(0xFFFFB020),
          stroke: true,
          w: 5,
        );
        lionFace(46, 34, 17, cub: true);
        ell(62, 52, 10, 7, const Color(0xFFFFD9A0));
        circ(20, 20, 8, _gold);
        ell(50, 90, 36, 5, const Color(0xFF43A047).withValues(alpha: .8));
      case 'mask':
        path([
          [16, 38],
          [34, 24, 50, 34],
          [66, 24, 84, 38],
          [80, 62, 62, 72],
          [50, 64, 38, 72],
          [20, 62, 16, 38],
        ], const Color(0xFF7C3AED));
        path(
          [
            [16, 38],
            [34, 24, 50, 34],
            [66, 24, 84, 38],
          ],
          _gold,
          stroke: true,
          w: 3.4,
        );
        ell(36, 48, 9, 5.5, Colors.white);
        ell(64, 48, 9, 5.5, Colors.white);
        circ(36, 48, 2.8, _dark);
        circ(64, 48, 2.8, _dark);
        circ(50, 34, 5, _red);
        circ(28, 34, 3.4, const Color(0xFF38BDF8));
        circ(72, 34, 3.4, const Color(0xFF34D399));
        path(
          [
            [38, 66],
            [50, 74, 62, 66],
          ],
          _gold,
          stroke: true,
          w: 3,
        );
        sparkle(86, 20, 6);
        sparkle(14, 74, 5);
      case 'prayer':
        ell(38, 56, 15, 27, const Color(0xFFF2C094));
        ell(62, 56, 15, 27, const Color(0xFFE8A87C));
        for (var i = 0; i < 4; i++) {
          line(
            31.0 + i * 4.5,
            34,
            33.0 + i * 4.5,
            52,
            const Color(0xFFC97E4F),
            2,
          );
          line(
            69.0 - i * 4.5,
            34,
            67.0 - i * 4.5,
            52,
            const Color(0xFFC97E4F),
            2,
          );
        }
        rrect(24, 76, 24, 14, 4, const Color(0xFF2563EB));
        rrect(52, 76, 24, 14, 4, const Color(0xFF1D4ED8));
        heart(50, 22, 24, _red);
        sparkle(20, 30, 6);
        sparkle(82, 34, 6);
      case 'letter':
        rrect(16, 34, 68, 46, 6, Colors.white);
        poly([
          Offset(16, 36),
          Offset(50, 62),
          Offset(84, 36),
        ], const Color(0xFFFFD9E4));
        line(16, 80, 42, 58, const Color(0xFFE5C4CF), 2.4);
        line(84, 80, 58, 58, const Color(0xFFE5C4CF), 2.4);
        heart(50, 64, 26, _red);
        heart(78, 24, 18, _pink);
        sparkle(20, 22, 6);
      case 'bunny':
        ell(38, 26, 9, 22, Colors.white);
        ell(62, 26, 9, 22, Colors.white);
        ell(38, 28, 4.5, 15, _pink);
        ell(62, 28, 4.5, 15, _pink);
        circ(50, 60, 27, Colors.white);
        eye(40, 56, 3);
        eye(60, 56, 3);
        ell(50, 64, 5, 3.6, _pink);
        rrect(45, 70, 10, 8, 2, Colors.white);
        line(50, 70, 50, 78, const Color(0xFFCBD5E1), 1.8);
        ell(34, 66, 7, 4.4, _pink.withValues(alpha: .65));
        ell(66, 66, 7, 4.4, _pink.withValues(alpha: .65));
        heart(82, 52, 20, _red);
        heart(18, 46, 14, _pink);
      case 'crown':
        crownShape(50, 54, 68, 46);
        if (gift.id == 'family-crown') {
          heart(50, 20, 20, _red);
          circ(24, 82, 5, _pink);
          circ(50, 86, 5.5, const Color(0xFF38BDF8));
          circ(76, 82, 5, const Color(0xFF34D399));
        } else {
          sparkle(18, 22, 6);
          sparkle(84, 26, 7);
        }
      case 'shisha':
        path([
          [36, 88],
          [40, 62, 60, 62],
          [64, 88],
        ], const Color(0xFF7DD3FC).withValues(alpha: .9));
        ell(50, 80, 13, 8, const Color(0xFF0284C7).withValues(alpha: .8));
        rrect(46, 34, 8, 30, 3, _goldDark);
        rrect(40, 24, 20, 12, 4, const Color(0xFF8B5A2B));
        circ(45, 24, 4, const Color(0xFFFF8A3D));
        circ(55, 22, 4.6, _red);
        ell(50, 17, 5, 7, Colors.white.withValues(alpha: .55));
        ell(58, 10, 4, 6, Colors.white.withValues(alpha: .4));
        path(
          [
            [54, 48],
            [82, 52, 80, 76],
            [78, 88, 64, 86],
          ],
          _red,
          stroke: true,
          w: 4.4,
        );
        line(64, 86, 74, 78, _goldDark, 5);
        circ(50, 70, 3, Colors.white70);
        circ(44, 78, 2.4, Colors.white54);
      case 'egg':
        path([
          [50, 14],
          [74, 40, 72, 64],
          [70, 86, 50, 88],
          [30, 86, 28, 64],
          [26, 40, 50, 14],
        ], Colors.white);
        poly([
          Offset(28, 52),
          Offset(38, 44),
          Offset(46, 54),
          Offset(54, 44),
          Offset(62, 54),
          Offset(72, 48),
          Offset(72, 64),
          Offset(28, 64),
        ], const Color(0xFFFFD9A0));
        circ(50, 38, 13, const Color(0xFFFFD93B));
        poly([
          Offset(60, 40),
          Offset(72, 44),
          Offset(60, 48),
        ], const Color(0xFFFF8A3D));
        eye(54, 36, 2.8);
        ell(44, 44, 5, 3.4, _pink.withValues(alpha: .8));
        ell(50, 90, 28, 5, const Color(0xFFB08954));
        line(28, 88, 72, 88, _brown, 3);
      case 'donkey':
        ell(32, 26, 8, 22, const Color(0xFF9AA3B2));
        ell(68, 26, 8, 22, const Color(0xFF9AA3B2));
        ell(32, 28, 4, 15, _pink);
        ell(68, 28, 4, 15, _pink);
        ell(50, 58, 28, 30, const Color(0xFFB6BECB));
        ell(50, 74, 19, 15, Colors.white);
        eye(38, 50, 3.4);
        eye(62, 50, 3.4);
        ell(43, 74, 3.4, 4.6, _dark);
        ell(57, 74, 3.4, 4.6, _dark);
        path(
          [
            [40, 84],
            [50, 90, 60, 84],
          ],
          _dark,
          stroke: true,
          w: 2.6,
        );
        rrect(42, 84, 16, 9, 2, Colors.white);
        line(50, 84, 50, 93, const Color(0xFFCBD5E1), 1.8);
        path(
          [
            [42, 32],
            [50, 22, 58, 32],
          ],
          _brown,
          stroke: true,
          w: 5,
        );
        ell(28, 64, 6, 4, _pink.withValues(alpha: .7));
        ell(72, 64, 6, 4, _pink.withValues(alpha: .7));
      case 'dress':
        poly([
          Offset(42, 16),
          Offset(58, 16),
          Offset(56, 38),
          Offset(44, 38),
        ], Colors.white);
        path([
          [44, 38],
          [26, 82, 20, 88],
          [80, 88, 74, 82],
          [56, 38],
        ], Colors.white);
        path([
          [44, 38],
          [34, 70, 30, 86],
          [44, 86, 46, 52],
        ], const Color(0xFFE8EEF7));
        path([
          [56, 38],
          [66, 70, 70, 86],
          [56, 86, 54, 52],
        ], const Color(0xFFDCE6F2));
        rrect(42, 36, 16, 7, 3, _pink);
        circ(50, 39.5, 3.6, _gold);
        heart(50, 24, 15, _pink);
        for (final p in [
          Offset(36, 66),
          Offset(50, 76),
          Offset(64, 66),
          Offset(44, 84),
          Offset(58, 84),
        ]) {
          sparkle(p.dx, p.dy, 4.4, const Color(0xFFBFE9FF));
        }
        ell(50, 90, 34, 5, _pink.withValues(alpha: .5));
      case 'watch':
        rrect(40, 6, 20, 22, 6, const Color(0xFF1F2937));
        rrect(40, 72, 20, 22, 6, const Color(0xFF1F2937));
        circ(50, 50, 30, _gold);
        circ(50, 50, 25, const Color(0xFF14532D));
        for (var i = 0; i < 12; i++) {
          final a = i * math.pi / 6;
          circ(
            50 + 20 * math.cos(a),
            50 + 20 * math.sin(a),
            i % 3 == 0 ? 2.4 : 1.4,
            _gold,
          );
        }
        line(50, 50, 50, 34, Colors.white, 3.6);
        line(50, 50, 62, 56, Colors.white, 3.6);
        circ(50, 50, 3.4, _gold);
        rrect(78, 45, 7, 10, 3, _goldDark);
        sparkle(20, 24, 6);
      case 'rings':
        ringsShape(wedding: gift.id == 'dream-wedding');
      case 'scepter':
        line(50, 44, 50, 92, _goldDark, 7);
        line(50, 44, 50, 92, _gold, 3.4);
        circ(50, 30, 19, _gold);
        circ(50, 30, 14, const Color(0xFFFFD54F));
        star(50, 30, 11, _red);
        for (var i = 0; i < 8; i++) {
          final a = i * math.pi / 4;
          circ(50 + 19 * math.cos(a), 30 + 19 * math.sin(a), 3, _goldDark);
        }
        circ(50, 58, 5, const Color(0xFF38BDF8));
        circ(50, 72, 5, _red);
        circ(50, 92, 6, _gold);
        sparkle(20, 24, 6);
        sparkle(82, 34, 7);
      case 'carnival':
        for (var i = 0; i < 5; i++) {
          final x = 14.0 + i * 18;
          line(8, 14, 92, 14, Colors.white54, 2);
          poly(
            [Offset(x, 15), Offset(x + 14, 15), Offset(x + 7, 30)],
            [
              _red,
              _gold,
              const Color(0xFF38BDF8),
              const Color(0xFF34D399),
              _pink,
            ][i],
          );
        }
        rrect(34, 56, 32, 30, 5, _red);
        ell(50, 56, 16, 6, Colors.white);
        ell(50, 86, 16, 6, _goldDark);
        line(42, 58, 42, 84, _gold, 3);
        line(58, 58, 58, 84, _gold, 3);
        line(38, 56, 30, 38, _brown, 4);
        line(62, 56, 72, 36, _brown, 4);
        circ(29, 36, 5, Colors.white);
        circ(73, 34, 5, Colors.white);
        for (final p in [
          Offset(20, 46),
          Offset(84, 52),
          Offset(26, 76),
          Offset(78, 78),
        ]) {
          circ(p.dx, p.dy, 3, _gold);
        }
        sparkle(50, 40, 7);
      case 'couple':
        // Woman's long hair behind both faces, then faces on top.
        path([
          [64, 18],
          [80, 22, 79, 56],
          [72, 44, 56, 44],
          [50, 56, 49, 24],
        ], const Color(0xFF5B3418));
        path([
          [24, 88],
          [26, 58, 46, 58],
          [48, 88],
        ], const Color(0xFF2563EB));
        path([
          [54, 88],
          [58, 58, 72, 58],
          [78, 88],
        ], _pink);
        circ(36, 36, 13, const Color(0xFFF2C094));
        circ(64, 36, 13, const Color(0xFFF7CFA9));
        path([
          [23, 34],
          [25, 21, 36, 20],
          [47, 21, 49, 34],
          [42, 27, 30, 27],
        ], _brown);
        path([
          [51, 34],
          [53, 21, 64, 20],
          [75, 21, 77, 34],
          [70, 27, 58, 27],
        ], const Color(0xFF5B3418));
        eye(32, 36, 2.2);
        eye(41, 36, 2.2);
        eye(60, 36, 2.2);
        eye(69, 36, 2.2);
        path(
          [
            [32, 44],
            [36, 47, 41, 44],
          ],
          _brown,
          stroke: true,
          w: 2,
        );
        path(
          [
            [60, 44],
            [64, 47, 69, 44],
          ],
          _brown,
          stroke: true,
          w: 2,
        );
        heart(50, 56, 24, _red);
        heart(84, 20, 15, _pink);
      case 'knight':
        path([
          [50, 10],
          [76, 18, 76, 48],
          [76, 74, 50, 90],
          [24, 74, 24, 48],
          [24, 18, 50, 10],
        ], const Color(0xFFCBD5E1));
        path([
          [50, 16],
          [70, 22, 70, 48],
          [70, 68, 50, 82],
          [30, 68, 30, 48],
          [30, 22, 50, 16],
        ], const Color(0xFF2563EB));
        poly([
          Offset(50, 16),
          Offset(70, 22),
          Offset(70, 48),
          Offset(50, 48),
        ], const Color(0xFF1D4ED8));
        heart(50, 44, 28, _red);
        line(34, 78, 66, 24, const Color(0xFFE5E7EB), 5);
        poly([
          Offset(66, 24),
          Offset(72, 14),
          Offset(70, 28),
        ], const Color(0xFFE5E7EB));
        line(58, 66, 68, 76, _goldDark, 5);
        ring(50, 44, 20, _gold, 2.4);
        sparkle(84, 20, 6);
      case 'coin':
        circ(50, 52, 34, _gold);
        ring(50, 52, 34, _goldDark, 3);
        ring(50, 52, 26, _goldDark, 2.4);
        star(50, 52, 17, _goldDark);
        ell(38, 34, 10, 6, Colors.white.withValues(alpha: .55));
        circ(18, 80, 10, _gold);
        ring(18, 80, 10, _goldDark, 2);
        circ(84, 82, 8, _gold);
        ring(84, 82, 8, _goldDark, 2);
        sparkle(82, 24, 7);
      case 'bolt':
        poly([
          Offset(56, 6),
          Offset(26, 54),
          Offset(46, 54),
          Offset(38, 94),
          Offset(76, 42),
          Offset(54, 42),
        ], _gold);
        poly([
          Offset(56, 6),
          Offset(26, 54),
          Offset(46, 54),
          Offset(50, 30),
        ], const Color(0xFFFFE082));
        sparkle(20, 26, 6);
        sparkle(84, 66, 7);
        circ(82, 26, 3, Colors.white70);
      case 'gift':
        rrect(24, 44, 52, 44, 5, _red);
        rrect(18, 32, 64, 16, 5, const Color(0xFFB3123F));
        rrect(45, 32, 10, 56, 3, _gold);
        ell(38, 24, 13, 8, _gold);
        ell(62, 24, 13, 8, _gold);
        circ(50, 28, 6, _goldDark);
        sparkle(16, 52, 6);
        sparkle(86, 58, 7);
        circ(32, 66, 3, Colors.white54);
        circ(68, 74, 3, Colors.white54);
      case 'badge':
        star(50, 44, 34, _gold, points: 10);
        circ(50, 44, 23, const Color(0xFFFFD54F));
        heart(50, 46, 28, _red);
        poly([
          Offset(38, 68),
          Offset(30, 94),
          Offset(46, 84),
          Offset(50, 94),
          Offset(52, 70),
        ], const Color(0xFF2563EB));
        poly([
          Offset(62, 68),
          Offset(70, 94),
          Offset(54, 84),
          Offset(50, 94),
          Offset(48, 70),
        ], _pink);
        sparkle(84, 22, 6);
      case 'shield':
        path([
          [50, 8],
          [80, 18, 80, 46],
          [80, 72, 50, 92],
          [20, 72, 20, 46],
          [20, 18, 50, 8],
        ], _gold);
        path([
          [50, 15],
          [73, 23, 73, 46],
          [73, 67, 50, 84],
          [27, 67, 27, 46],
          [27, 23, 50, 15],
        ], const Color(0xFF7C3AED));
        poly([
          Offset(50, 15),
          Offset(73, 23),
          Offset(73, 46),
          Offset(50, 46),
        ], const Color(0xFF5B21B6));
        star(50, 46, 17, _gold);
        circ(50, 70, 4, Colors.white);
        sparkle(86, 20, 6);
      default:
        rrect(24, 44, 52, 44, 5, const Color(0xFF7C3AED));
        rrect(18, 32, 64, 16, 5, const Color(0xFF5B21B6));
        rrect(45, 32, 10, 56, 3, _gold);
        ell(38, 24, 13, 8, _gold);
        ell(62, 24, 13, 8, _gold);
        circ(50, 28, 6, _goldDark);
        sparkle(16, 52, 6);
        sparkle(86, 58, 7);
    }
  }

  @override
  bool shouldRepaint(_GiftPainter old) =>
      old.gift.id != gift.id || old.gift.icon != gift.icon;
}
