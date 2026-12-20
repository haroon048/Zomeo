import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/relationship_model.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import 'avatar_widget.dart';

AppUser relationshipAppUser(UserProfile profile) => AppUser(
  id: int.tryParse(profile.zomeoId) ?? profile.uid.hashCode.abs() % 100000000,
  uid: profile.uid,
  name: profile.nickname.isEmpty ? 'Zomeo user' : profile.nickname,
  level: profile.level,
  country: profile.country,
  bio: profile.bio,
  avatarUrl: profile.avatarUrl,
  avatarPreset: profile.avatarPreset,
  equippedFrameId: profile.equippedFrameId,
);

class RelationshipBanner extends StatelessWidget {
  final RelationshipType type;
  final UserProfile owner;
  final UserProfile? partner;
  final int days;
  final bool pending;
  final VoidCallback? onPartnerTap;

  const RelationshipBanner({
    super.key,
    required this.type,
    required this.owner,
    required this.partner,
    this.days = 0,
    this.pending = false,
    this.onPartnerTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCp = type == RelationshipType.cp;
    return AspectRatio(
      aspectRatio: isCp ? 3.15 : 1.82,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final avatarSize = isCp ? height * 0.50 : height * 0.38;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _RelationshipPainter(type)),
              ),
              _person(
                left: width * (isCp ? 0.075 : 0.13),
                top: isCp ? height * 0.13 : height * 0.20,
                size: avatarSize,
                profile: owner,
                showName: true,
                compact: isCp,
              ),
              _person(
                right: width * (isCp ? 0.075 : 0.13),
                top: isCp ? height * 0.13 : height * 0.20,
                size: avatarSize,
                profile: partner,
                showName: true,
                compact: isCp,
                onTap: onPartnerTap,
              ),
              Positioned(
                left: width * 0.36,
                right: width * 0.36,
                top: isCp ? height * 0.10 : height * 0.20,
                child: _CenterEmblem(
                  type: type,
                  days: days,
                  pending: pending,
                  height: isCp ? height * 0.78 : height * 0.58,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _person({
    double? left,
    double? right,
    required double top,
    required double size,
    required UserProfile? profile,
    required bool showName,
    required bool compact,
    VoidCallback? onTap,
  }) {
    final name = profile?.nickname.trim().isNotEmpty == true
        ? profile!.nickname.trim()
        : 'Waiting';
    return Positioned(
      left: left,
      right: right,
      top: top,
      width: size + 24,
      child: InkWell(
        onTap: profile == null ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _GoldenAvatar(profile: profile, size: size),
            if (showName) ...[
              SizedBox(height: compact ? 2 : 5),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style:
                    AppTheme.body(
                      compact ? 10.5 : 13,
                      weight: FontWeight.w900,
                      color: const Color(0xFFFFE6A3),
                    ).copyWith(
                      shadows: const [
                        Shadow(color: Colors.black, blurRadius: 5),
                      ],
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GoldenAvatar extends StatelessWidget {
  final UserProfile? profile;
  final double size;

  const _GoldenAvatar({required this.profile, required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 18,
      height: size + 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size + 18, size + 18),
            painter: const _LaurelRingPainter(),
          ),
          if (profile == null)
            Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Color(0xFF5A4315), Color(0xFF211506)],
                ),
              ),
              child: Icon(
                Icons.favorite,
                color: const Color(0xFFFFD66B),
                size: size * 0.38,
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFD66B), width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: AvatarWidget(
                user: relationshipAppUser(profile!),
                size: size,
              ),
            ),
          Positioned(
            bottom: 0,
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF5B73), Color(0xFF9E1028)],
                  ),
                  border: Border.all(color: const Color(0xFFFFD66B)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterEmblem extends StatelessWidget {
  final RelationshipType type;
  final int days;
  final bool pending;
  final double height;

  const _CenterEmblem({
    required this.type,
    required this.days,
    required this.pending,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    if (type != RelationshipType.cp) {
      return SizedBox(
        height: height,
        child: CustomPaint(
          painter: _EmblemPainter(
            type == RelationshipType.brother
                ? const Color(0xFF35C8FF)
                : const Color(0xFFFF3355),
          ),
        ),
      );
    }
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: const _EmblemPainter(Color(0xFFFF2445)),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(bottom: height * 0.10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  pending ? '…' : '$days',
                  style: AppTheme.display(height * 0.30, color: Colors.white)
                      .copyWith(
                        shadows: const [
                          Shadow(color: Color(0xFF5E0012), blurRadius: 5),
                        ],
                      ),
                ),
                Text(
                  pending ? 'Pending' : 'Days',
                  style: AppTheme.body(
                    height * 0.13,
                    weight: FontWeight.w900,
                    color: const Color(0xFFFFE6A3),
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

class _RelationshipPainter extends CustomPainter {
  final RelationshipType type;

  const _RelationshipPainter(this.type);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.height * 0.10);
    final bgColors = switch (type) {
      RelationshipType.cp => const [
        Color(0xFF3A2708),
        Color(0xFF170D02),
        Color(0xFF332006),
      ],
      RelationshipType.brother => const [
        Color(0xFF071B3D),
        Color(0xFF020A1E),
        Color(0xFF0A244A),
      ],
      RelationshipType.sister => const [
        Color(0xFF4A0716),
        Color(0xFF21030B),
        Color(0xFF570B1D),
      ],
    };
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(3), radius),
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.25),
          radius: 1.15,
          colors: bgColors,
        ).createShader(rect),
    );
    _sparkles(canvas, size);
    _border(canvas, rect.deflate(4), radius, 3.2);
    _border(canvas, rect.deflate(10), radius, 1.1);
    for (final corner in [
      Offset(12, 12),
      Offset(size.width - 12, 12),
      Offset(12, size.height - 12),
      Offset(size.width - 12, size.height - 12),
    ]) {
      _flourish(canvas, corner, size.height * 0.055);
    }
    _flourish(canvas, Offset(size.width / 2, 7), size.height * 0.05);
    _flourish(
      canvas,
      Offset(size.width / 2, size.height - 7),
      size.height * 0.05,
    );
    final gemColor = switch (type) {
      RelationshipType.cp => const Color(0xFFFF2445),
      RelationshipType.brother => const Color(0xFF35C8FF),
      RelationshipType.sister => const Color(0xFFFF5B73),
    };
    for (final point in [
      Offset(size.width / 2, 10),
      Offset(size.width / 2, size.height - 10),
      Offset(10, size.height / 2),
      Offset(size.width - 10, size.height / 2),
    ]) {
      _gem(canvas, point, 6, gemColor);
    }
  }

  void _border(Canvas canvas, Rect rect, Radius radius, double width) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF8A5A08),
            Color(0xFFFFE08A),
            Color(0xFFB97D0D),
            Color(0xFFFFF0B3),
            Color(0xFF8A5A08),
          ],
        ).createShader(rect),
    );
  }

  void _flourish(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..color = const Color(0xFFE8B923);
    canvas.drawCircle(center, radius * 0.36, paint);
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      final start =
          center + Offset(math.cos(angle), math.sin(angle)) * radius * 0.42;
      final end = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawLine(start, end, paint);
      canvas.drawCircle(end, 2.2, Paint()..color = const Color(0xFFFFD66B));
    }
  }

  void _gem(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius * 0.72, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius * 0.72, center.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white, color, const Color(0xFF45000F)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFFFD66B),
    );
  }

  void _sparkles(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFD66B).withValues(alpha: 0.55);
    for (var i = 0; i < 28; i++) {
      final x = ((i * 73) % 100) / 100 * size.width;
      final y = ((i * 41 + 13) % 100) / 100 * size.height;
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 1.7 : 1, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RelationshipPainter oldDelegate) =>
      oldDelegate.type != type;
}

class _LaurelRingPainter extends CustomPainter {
  const _LaurelRingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..shader = const SweepGradient(
          colors: [
            Color(0xFF8A5A08),
            Color(0xFFFFE08A),
            Color(0xFFB97D0D),
            Color(0xFFFFF0B3),
            Color(0xFF8A5A08),
          ],
        ).createShader(Offset.zero & size),
    );
    for (var i = 0; i < 28; i++) {
      final angle = i / 28 * math.pi * 2;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.rotate(angle + math.pi / 2);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 5, height: 10),
        Paint()
          ..color = i.isEven
              ? const Color(0xFFE8B923)
              : const Color(0xFFB97D0D),
      );
      canvas.restore();
    }
    final crown = Path()
      ..moveTo(center.dx - 15, 13)
      ..lineTo(center.dx - 10, 2)
      ..lineTo(center.dx - 3, 10)
      ..lineTo(center.dx, 0)
      ..lineTo(center.dx + 4, 10)
      ..lineTo(center.dx + 11, 2)
      ..lineTo(center.dx + 15, 13)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD66B));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmblemPainter extends CustomPainter {
  final Color gemColor;

  const _EmblemPainter(this.gemColor);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.48);
    _wing(canvas, center, -1, size);
    _wing(canvas, center, 1, size);
    final heart = Path()
      ..moveTo(center.dx, center.dy + size.height * 0.34)
      ..cubicTo(
        center.dx - size.width * 0.38,
        center.dy + size.height * 0.08,
        center.dx - size.width * 0.30,
        center.dy - size.height * 0.30,
        center.dx - size.width * 0.12,
        center.dy - size.height * 0.30,
      )
      ..cubicTo(
        center.dx - size.width * 0.04,
        center.dy - size.height * 0.30,
        center.dx,
        center.dy - size.height * 0.22,
        center.dx,
        center.dy - size.height * 0.16,
      )
      ..cubicTo(
        center.dx,
        center.dy - size.height * 0.22,
        center.dx + size.width * 0.04,
        center.dy - size.height * 0.30,
        center.dx + size.width * 0.12,
        center.dy - size.height * 0.30,
      )
      ..cubicTo(
        center.dx + size.width * 0.30,
        center.dy - size.height * 0.30,
        center.dx + size.width * 0.38,
        center.dy + size.height * 0.08,
        center.dx,
        center.dy + size.height * 0.34,
      )
      ..close();
    canvas.drawPath(
      heart,
      Paint()
        ..shader =
            RadialGradient(
              center: const Alignment(-0.35, -0.45),
              colors: [Colors.white, gemColor, const Color(0xFF45000F)],
            ).createShader(
              Rect.fromCenter(
                center: center,
                width: size.width * 0.72,
                height: size.height * 0.72,
              ),
            ),
    );
    canvas.drawPath(
      heart,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = const Color(0xFFFFD66B),
    );
    final crownY = center.dy - size.height * 0.34;
    final crown = Path()
      ..moveTo(center.dx - size.width * 0.16, crownY)
      ..lineTo(center.dx - size.width * 0.12, crownY - size.height * 0.16)
      ..lineTo(center.dx - size.width * 0.04, crownY - size.height * 0.05)
      ..lineTo(center.dx, crownY - size.height * 0.20)
      ..lineTo(center.dx + size.width * 0.04, crownY - size.height * 0.05)
      ..lineTo(center.dx + size.width * 0.12, crownY - size.height * 0.16)
      ..lineTo(center.dx + size.width * 0.16, crownY)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFFFFD66B));
    canvas.drawCircle(
      Offset(center.dx, crownY - size.height * 0.06),
      4,
      Paint()..color = gemColor,
    );
  }

  void _wing(Canvas canvas, Offset center, int direction, Size size) {
    for (var i = 0; i < 6; i++) {
      final featherCenter = Offset(
        center.dx + direction * size.width * (0.24 + i * 0.035),
        center.dy - size.height * (0.18 - i * 0.055),
      );
      canvas.save();
      canvas.translate(featherCenter.dx, featherCenter.dy);
      canvas.rotate(direction * (-0.48 + i * 0.13));
      final rect = Rect.fromCenter(
        center: Offset.zero,
        width: size.width * (0.42 - i * 0.025),
        height: size.height * 0.13,
      );
      canvas.drawOval(
        rect,
        Paint()
          ..shader = LinearGradient(
            colors: const [
              Color(0xFF8A5A08),
              Color(0xFFFFD66B),
              Color(0xFFB97D0D),
            ],
          ).createShader(rect),
      );
      canvas.drawOval(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0xFF7A4D05),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _EmblemPainter oldDelegate) =>
      oldDelegate.gemColor != gemColor;
}
