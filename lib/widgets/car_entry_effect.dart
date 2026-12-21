import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/economy_catalog.dart';
import '../theme/app_theme.dart';

/// Premium animated vehicle entry: the equipped car drives in from
/// the left with headlight glow, light trail and a gentle bounce,
/// stops centre-screen under the user's name, then drives out.
/// Uses the real car artwork from assets/cars as-is.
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

  static const duration = Duration(milliseconds: 3600);

  static bool hasVehicle(String vehicleId) =>
      EconomyCatalog.storeItemById(vehicleId)?.category == 'Car';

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
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final width = MediaQuery.sizeOf(context).width;
          // Drive in (0-0.35), hold centre (0.35-0.75), drive out.
          final double x;
          if (t < 0.35) {
            x = -width * 0.75 * (1 - Curves.easeOutCubic.transform(t / 0.35));
          } else if (t < 0.75) {
            x = 0;
          } else {
            x = width * 0.85 * Curves.easeInCubic.transform((t - 0.75) / 0.25);
          }
          final bounce = math.sin(t * math.pi * 14) * 2.2;
          final glow = 0.55 + 0.45 * math.sin(t * math.pi * 6);
          final fade = t < 0.08
              ? t / 0.08
              : t > 0.92
              ? (1 - t) / 0.08
              : 1.0;
          return Opacity(
            opacity: fade.clamp(0.0, 1.0),
            child: Align(
              alignment: const Alignment(0, 0.28),
              child: Transform.translate(
                offset: Offset(x, bounce),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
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
                            color: colors.first.withValues(alpha: 0.65 * glow),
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
                              backgroundImage: NetworkImage(widget.avatarUrl),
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
                    const SizedBox(height: 6),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: width * 0.92,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: colors.first.withValues(
                                  alpha: 0.45 * glow,
                                ),
                                blurRadius: 46,
                                spreadRadius: 6,
                              ),
                            ],
                          ),
                        ),
                        Image.asset(
                          'assets/cars/${widget.vehicleId}.webp',
                          cacheWidth: 900,
                          width: width * 0.94,
                          height: 190,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                          errorBuilder: (_, _, _) => Icon(
                            Icons.directions_car,
                            size: 110,
                            color: colors.first,
                          ),
                        ),
                        Positioned(
                          right: 6,
                          bottom: 34,
                          child: Container(
                            width: 54,
                            height: 16,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.85 * glow),
                                  Colors.transparent,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: width * 0.8,
                      height: 5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            colors.first.withValues(alpha: 0.8 * glow),
                            Colors.transparent,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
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
