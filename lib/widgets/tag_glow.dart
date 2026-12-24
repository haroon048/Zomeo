import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Blink/glow for tags + ID badges (profile, Me, chat): opacity
/// breathing, tiny scale pulse and a soft golden halo behind the
/// artwork. Seed staggers neighbours so a row of tags shimmers
/// instead of blinking in lockstep. [intensity] makes premium
/// tags (SVIP) blink clearly stronger than ordinary tags, [drift]
/// gives the family pill a gentle professional side-to-side move,
/// and [shine] sweeps a light band across the artwork.
class TagGlow extends StatefulWidget {
  final Widget child;
  final int seed;
  final double intensity;
  final double drift;
  final bool shine;
  const TagGlow({
    super.key,
    required this.child,
    this.seed = 0,
    this.intensity = 1,
    this.drift = 0,
    this.shine = false,
  });

  @override
  State<TagGlow> createState() => _TagGlowState();
}

class _TagGlowState extends State<TagGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.intensity > 1.3 ? 1150 : 1700),
    value: (widget.seed.abs() % 7) / 7,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced) {
      _c.stop();
      _c.value = 0.85;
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
    final k = widget.intensity.clamp(0.5, 2.0);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) {
          final t = Curves.easeInOut.transform(_c.value);
          final shineX = -1.4 + 2.8 * t;
          return Transform.translate(
            offset: Offset(widget.drift * (t - 0.5) * 2, 0),
            child: Opacity(
              opacity: (1 - 0.16 * k * (1 - t)).clamp(0.55, 1.0),
              child: Transform.scale(
                scale: 1 + 0.035 * k * t,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFC107).withValues(
                          alpha: (0.10 + 0.34 * t) * k > 0.85
                              ? 0.85
                              : (0.10 + 0.34 * t) * k,
                        ),
                        blurRadius: 6 + 10 * k * t,
                        spreadRadius: 0.8 * k * t,
                      ),
                    ],
                  ),
                  child: widget.shine
                      ? Stack(
                          clipBehavior: Clip.none,
                          children: [
                            child!,
                            Positioned.fill(
                              child: IgnorePointer(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment(shineX - 0.55, -0.4),
                                        end: Alignment(shineX + 0.55, 0.4),
                                        colors: [
                                          Colors.transparent,
                                          Colors.white.withValues(
                                            alpha: 0.38 * math.sin(t * math.pi),
                                          ),
                                          Colors.transparent,
                                        ],
                                        stops: const [0.25, 0.5, 0.75],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        )
                      : child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Professional profile-frame motion: the WHOLE framed avatar
/// (DP + frame together, so the face never leaves the frame hole)
/// floats gently and breathes. Profile/Me only — mic seats keep
/// their settled fit and are never wrapped in this.
class ProfileFrameMotion extends StatefulWidget {
  final Widget child;
  const ProfileFrameMotion({super.key, required this.child});

  @override
  State<ProfileFrameMotion> createState() => _ProfileFrameMotionState();
}

class _ProfileFrameMotionState extends State<ProfileFrameMotion>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduced) {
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
          return Transform.translate(
            offset: Offset(0, -2.6 * t),
            child: Transform.scale(scale: 1 + 0.014 * t, child: child),
          );
        },
      ),
    );
  }
}
