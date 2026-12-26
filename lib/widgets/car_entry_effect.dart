import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/economy_catalog.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';

/// Real drive-in vehicle entry: the equipped car (background
/// removed cutout) drives in from the side it faces, road dashes
/// and dust move with its speed, it brakes smoothly to a stop
/// centre-screen under the user's name, holds, then accelerates
/// out. No zoom, no shake, no pulse, no studio background.
class CarEntryEffect extends StatefulWidget {
  final String vehicleId;
  final String name;
  final String avatarUrl;
  final VoidCallback onDone;

  const CarEntryEffect({
    super.key,
    required this.vehicleId,
    required this.name,
    this.avatarUrl = '',
    required this.onDone,
  });

  static const duration = Duration(milliseconds: 4200);

  static bool hasVehicle(String vehicleId) =>
      EconomyCatalog.storeItemById(vehicleId)?.category == 'Car';

  /// Facing of each supplied car artwork: +1 nose right, -1 nose
  /// left. The car always drives nose-first.
  static int facingOf(String vehicleId) => switch (vehicleId) {
    'golden-lambor' || 'hero-descends' || 'spaceship' => 1,
    _ => -1,
  };

  @override
  State<CarEntryEffect> createState() => _CarEntryEffectState();
}

class _CarEntryEffectState extends State<CarEntryEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: CarEntryEffect.duration,
  )..forward();

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = EconomyCatalog.storeItemById(widget.vehicleId);
    final colors = item?.colors ?? const [AppTheme.gold2, AppTheme.gold];
    final dir = CarEntryEffect.facingOf(widget.vehicleId).toDouble();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final width = MediaQuery.sizeOf(context).width;
          final carW = width * 0.96;
          // Position along the drive: enter 0-0.34 braking to a
          // stop, hold 0.34-0.74, accelerate out 0.74-1.
          final double travel;
          final double speed;
          if (t < 0.34) {
            final p = t / 0.34;
            travel = -1 + Curves.easeOutQuint.transform(p);
            speed = 1 - p;
          } else if (t < 0.74) {
            travel = 0;
            speed = 0;
          } else {
            final p = (t - 0.74) / 0.26;
            travel = Curves.easeInQuart.transform(p);
            speed = p;
          }
          final x = dir * travel * width * 1.05;
          // Suspension settle only while rolling, decaying with
          // speed; the stopped car is perfectly still.
          final settle = speed * math.sin(t * math.pi * 22) * 1.1;
          final nameIn = ((t - 0.30) / 0.12).clamp(0.0, 1.0);
          final fade = t > 0.94 ? (1 - t) / 0.06 : 1.0;
          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Align(
              alignment: const Alignment(0, 0.30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: Curves.easeOut.transform(nameIn),
                    child: Transform.translate(
                      offset: Offset(0, 10 * (1 - nameIn)),
                      child: Container(
                        constraints: BoxConstraints(maxWidth: width * 0.92),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: colors),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: colors.first.withValues(alpha: 0.55),
                              blurRadius: 18,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (widget.avatarUrl.isNotEmpty) ...[
                              CircleAvatar(
                                radius: 13,
                                backgroundImage: NetworkImage(
                                  CloudinaryService.sharpAvatarUrl(
                                    widget.avatarUrl,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Flexible(
                              child: Text(
                                '${widget.name} arrived in ${item?.name ?? 'style'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  14,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: width,
                    height: carW * 0.30,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.bottomCenter,
                      children: [
                        // Road the car actually rolls on: dashes
                        // stream opposite the drive direction at
                        // the car's speed, still when it stops.
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: CustomPaint(
                            size: Size(width, 26),
                            painter: _RoadPainter(
                              offset: -dir * travel * width * 1.05,
                              color: colors.first,
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(x, settle - 8),
                          child: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomCenter,
                            children: [
                              // Motion trail copies behind the car
                              // while it is moving fast.
                              if (speed > 0.25)
                                for (var i = 1; i <= 2; i++)
                                  Transform.translate(
                                    offset: Offset(-dir * i * 16 * speed, 0),
                                    child: Opacity(
                                      opacity: 0.16 * speed / i,
                                      child: _carImage(carW),
                                    ),
                                  ),
                              // Dust kicked up behind the rear wheel.
                              if (speed > 0.08)
                                Positioned(
                                  left: dir > 0 ? carW * 0.04 : null,
                                  right: dir > 0 ? null : carW * 0.04,
                                  bottom: 2,
                                  child: CustomPaint(
                                    size: const Size(90, 34),
                                    painter: _DustPainter(
                                      t: t,
                                      dir: dir,
                                      strength: speed,
                                    ),
                                  ),
                                ),
                              // Headlight beam ahead of the nose.
                              Positioned(
                                left: dir > 0 ? carW * 0.90 : null,
                                right: dir > 0 ? null : carW * 0.90,
                                bottom: carW * 0.10,
                                child: IgnorePointer(
                                  child: Container(
                                    width: width * 0.34,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: dir > 0
                                            ? Alignment.centerLeft
                                            : Alignment.centerRight,
                                        end: dir > 0
                                            ? Alignment.centerRight
                                            : Alignment.centerLeft,
                                        colors: [
                                          Colors.white.withValues(
                                            alpha: 0.30 + 0.25 * speed,
                                          ),
                                          Colors.transparent,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              ),
                              _carImage(carW),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _carImage(double carW) {
    return Image.asset(
      'assets/cars/${widget.vehicleId}-cut.webp',
      width: carW,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => Image.asset(
        'assets/cars/${widget.vehicleId}.webp',
        width: carW,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        errorBuilder: (_, _, _) =>
            const Icon(Icons.directions_car, size: 110, color: Colors.white),
      ),
    );
  }
}

/// Asphalt strip with centre dashes and a soft top edge light.
class _RoadPainter extends CustomPainter {
  final double offset;
  final Color color;
  const _RoadPainter({required this.offset, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final road = Rect.fromLTWH(0, 6, size.width, size.height - 6);
    canvas.drawRect(
      road,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2A2A38), Color(0xFF0C0C14)],
        ).createShader(road),
    );
    canvas.drawLine(
      Offset(0, 6),
      Offset(size.width, 6),
      Paint()
        ..strokeWidth = 1.6
        ..color = color.withValues(alpha: 0.75),
    );
    const dashW = 34.0;
    const gap = 30.0;
    final start = offset % (dashW + gap) - (dashW + gap);
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var x = start; x < size.width; x += dashW + gap) {
      canvas.drawLine(
        Offset(x, size.height - 7),
        Offset(x + dashW, size.height - 7),
        dashPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.offset != offset || old.color != color;
}

/// Soft dust puffs trailing behind the rear wheel while rolling.
class _DustPainter extends CustomPainter {
  final double t;
  final double dir;
  final double strength;
  const _DustPainter({
    required this.t,
    required this.dir,
    required this.strength,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 9; i++) {
      final phase = (t * 3.2 + i / 9) % 1.0;
      final back = phase * size.width * 0.85;
      final x = dir > 0 ? size.width - back : back;
      final y = size.height - 4 - phase * 16 - (i % 3) * 3;
      final r = 3 + phase * 11;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = Colors.white.withValues(
            alpha: (1 - phase) * 0.20 * strength,
          )
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) =>
      old.t != t || old.dir != dir || old.strength != strength;
}
