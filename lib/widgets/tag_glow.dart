import 'package:flutter/material.dart';

/// Halka blink/glow for every tag + ID badge (profile, Me, chat):
/// gentle opacity breathing, tiny scale pulse and a soft golden
/// halo behind the artwork. Seed staggers neighbours so a row of
/// tags shimmers instead of blinking in lockstep.
class TagGlow extends StatefulWidget {
  final Widget child;
  final int seed;
  const TagGlow({super.key, required this.child, this.seed = 0});

  @override
  State<TagGlow> createState() => _TagGlowState();
}

class _TagGlowState extends State<TagGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1700),
    value: (widget.seed.abs() % 7) / 7,
  )..repeat(reverse: true);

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
          return Opacity(
            opacity: 0.9 + 0.1 * t,
            child: Transform.scale(
              scale: 1 + 0.035 * t,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFFFFC107,
                      ).withValues(alpha: 0.12 + 0.3 * t),
                      blurRadius: 6 + 8 * t,
                      spreadRadius: 0.5 * t,
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}
