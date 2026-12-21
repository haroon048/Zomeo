import 'dart:math' as math;

import 'package:flutter/material.dart';

/// VIP 1-8 visual identity: frame asset, badge/tag colors and the
/// speaking mic effect. Tier 0 (non-VIP) renders nothing anywhere.
class VipStyle {
  final Color main;
  final Color light;
  final Color dark;
  const VipStyle(this.main, this.light, this.dark);

  static const _styles = <VipStyle>[
    VipStyle(Color(0xFFCD7F32), Color(0xFFFFC890), Color(0xFF5A2E0C)),
    VipStyle(Color(0xFFC0C8D4), Color(0xFFFFFFFF), Color(0xFF5A6472)),
    VipStyle(Color(0xFF1E7BFF), Color(0xFF9FD4FF), Color(0xFF042E7A)),
    VipStyle(Color(0xFF18C83C), Color(0xFFFFD75E), Color(0xFF04500F)),
    VipStyle(Color(0xFF963CDC), Color(0xFFDCAAFF), Color(0xFF2D0A5A)),
    VipStyle(Color(0xFFDC2830), Color(0xFFFFAAAA), Color(0xFF5A050F)),
    VipStyle(Color(0xFF1A1A1E), Color(0xFFFFD76E), Color(0xFF000000)),
    VipStyle(Color(0xFFAAE1FF), Color(0xFFFFFFFF), Color(0xFF468CC8)),
  ];

  static int clampTier(int tier) => tier.clamp(0, 8);
  static VipStyle? of(int tier) =>
      tier >= 1 && tier <= 8 ? _styles[tier - 1] : null;
  static String frameAsset(int tier) => 'assets/vip/vip-$tier-frame.png';
  static String tagAsset(int tier) => 'assets/vip/vip-$tier-tag.png';
  static String speakingAsset(int tier) => 'assets/vip/vip-$tier-speaking.png';
  static String label(int tier) => 'VIP $tier';
}

/// Small premium VIP pill shown next to names (chat, leaderboard,
/// search, members, gift panel). Hidden for non-VIP.
class VipBadge extends StatelessWidget {
  final int tier;
  final double scale;
  const VipBadge({super.key, required this.tier, this.scale = 1});

  @override
  Widget build(BuildContext context) {
    if (VipStyle.of(tier) == null) return const SizedBox.shrink();
    return Image.asset(
      VipStyle.tagAsset(tier),
      height: 16 * scale,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
  }
}

/// Larger VIP tag for profile headers.
class VipTag extends StatelessWidget {
  final int tier;
  const VipTag({super.key, required this.tier});

  @override
  Widget build(BuildContext context) {
    if (VipStyle.of(tier) == null) return const SizedBox.shrink();
    return VipBadge(tier: tier, scale: 1.35);
  }
}

/// Transparent premium VIP frame over an avatar, with a gentle shine
/// pulse. One frame at a time: callers only use this when no equipped
/// store frame is active.
class VipFrameOverlay extends StatefulWidget {
  final int tier;
  final double size;
  final Widget child;
  const VipFrameOverlay({
    super.key,
    required this.tier,
    required this.size,
    required this.child,
  });

  @override
  State<VipFrameOverlay> createState() => _VipFrameOverlayState();
}

class _VipFrameOverlayState extends State<VipFrameOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = VipStyle.of(widget.tier);
    if (style == null) return widget.child;
    final box = widget.size * 1.42;
    return SizedBox(
      width: box,
      height: box,
      child: Stack(
        alignment: Alignment.center,
        children: [
          widget.child,
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) {
                final t = Curves.easeInOut.transform(_pulse.value);
                return Container(
                  width: box,
                  height: box,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: style.main.withValues(alpha: 0.18 + 0.22 * t),
                        blurRadius: 10 + 8 * t,
                        spreadRadius: 1 + 2 * t,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    VipStyle.frameAsset(widget.tier),
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Speaking mic effect for VIP seats: expanding rings + wave bars in
/// the tier color. Animates ONLY while real voice is detected
/// ([speaking] true) and never while muted; otherwise invisible.
class VipMicEffect extends StatefulWidget {
  final int tier;
  final bool speaking;
  final bool muted;
  final double level;
  final double size;
  const VipMicEffect({
    super.key,
    required this.tier,
    required this.speaking,
    required this.muted,
    this.level = 0,
    required this.size,
  });

  @override
  State<VipMicEffect> createState() => _VipMicEffectState();
}

class _VipMicEffectState extends State<VipMicEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _active =>
      VipStyle.of(widget.tier) != null && widget.speaking && !widget.muted;

  @override
  void initState() {
    super.initState();
    if (_active) _anim.repeat();
  }

  @override
  void didUpdateWidget(VipMicEffect old) {
    super.didUpdateWidget(old);
    if (_active && !_anim.isAnimating) {
      _anim.repeat();
    } else if (!_active && _anim.isAnimating) {
      _anim.stop();
      _anim.value = 0;
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = VipStyle.of(widget.tier);
    if (style == null || !_active) return const SizedBox.shrink();
    final amp = 0.45 + 0.55 * widget.level.clamp(0.0, 1.0);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) {
          final pulse = 0.5 + 0.5 * math.sin(_anim.value * math.pi * 2);
          final scale = 1 + (0.04 + 0.10 * amp) * pulse;
          return Opacity(
            opacity: 0.55 + 0.45 * pulse,
            child: Transform.scale(
              scale: scale,
              child: Image.asset(
                VipStyle.speakingAsset(widget.tier),
                width: widget.size * 1.9,
                height: widget.size * 1.9,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => CustomPaint(
                  size: Size.square(widget.size * 1.7),
                  painter: _VipMicPainter(style, _anim.value, amp, widget.tier),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VipMicPainter extends CustomPainter {
  final VipStyle style;
  final double t;
  final double amp;
  final int tier;
  const _VipMicPainter(this.style, this.t, this.amp, this.tier);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final base = size.width / 3.4;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final r = base * (1 + phase * 0.85 * amp);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6 - phase * 1.6
          ..color = style.main.withValues(alpha: (1 - phase) * 0.75),
      );
    }
    final bars = 5 + tier;
    for (var i = 0; i < bars; i++) {
      final a = i / bars * math.pi * 2 + t * math.pi * 2;
      final len = base * 0.16 * amp * (0.6 + 0.4 * math.sin(t * 12 + i));
      final p1 = center + Offset(math.cos(a), math.sin(a)) * base * 1.08;
      final p2 =
          center + Offset(math.cos(a), math.sin(a)) * (base * 1.08 + len);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = style.light.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_VipMicPainter old) =>
      old.t != t || old.amp != amp || old.tier != tier;
}
