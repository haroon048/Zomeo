import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'vip_decor.dart';

class DecoratedName extends StatelessWidget {
  final String name;
  final double size;
  final Color color;
  const DecoratedName({
    super.key,
    required this.name,
    this.size = 21,
    this.color = const Color(0xFFFFB020),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_border_rounded, size: size * 0.95, color: color),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.display(size, color: color).copyWith(
              shadows: const [
                Shadow(
                  color: Color(0x66000000),
                  offset: Offset(0, 1),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 2),
        Icon(Icons.favorite, size: size * 0.95, color: AppTheme.pink),
      ],
    );
  }
}

class FlagChip extends StatelessWidget {
  final String country;
  const FlagChip({super.key, required this.country});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 19,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white, width: 1.2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: CustomPaint(painter: _FlagPainter(country.toUpperCase())),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String code;
  const _FlagPainter(this.code);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    Paint p(Color c) => Paint()..color = c;
    switch (code) {
      case 'PK':
      case 'PAKISTAN':
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p(const Color(0xFF046A38)));
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.28, h), p(Colors.white));
        canvas.drawCircle(
          Offset(w * 0.62, h * 0.52),
          h * 0.30,
          p(Colors.white),
        );
        canvas.drawCircle(
          Offset(w * 0.70, h * 0.44),
          h * 0.26,
          p(const Color(0xFF046A38)),
        );
        _star(canvas, Offset(w * 0.78, h * 0.30), h * 0.13, Colors.white);
      case 'AE':
      case 'UAE':
        canvas.drawRect(
          Rect.fromLTWH(0, 0, w, h / 3),
          p(const Color(0xFF00732F)),
        );
        canvas.drawRect(Rect.fromLTWH(0, h / 3, w, h / 3), p(Colors.white));
        canvas.drawRect(Rect.fromLTWH(0, 2 * h / 3, w, h / 3), p(Colors.black));
        final path = Path()
          ..moveTo(0, 0)
          ..lineTo(w * 0.34, h / 2)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(path, p(const Color(0xFFFF0000)));
      case 'SA':
      case 'SAUDI':
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p(const Color(0xFF165D31)));
        canvas.drawRect(
          Rect.fromLTWH(w * 0.18, h * 0.30, w * 0.64, h * 0.14),
          p(Colors.white),
        );
        canvas.drawRect(
          Rect.fromLTWH(w * 0.24, h * 0.62, w * 0.52, h * 0.08),
          p(Colors.white),
        );
      case 'AF':
      case 'AFGHANISTAN':
        canvas.drawRect(Rect.fromLTWH(0, 0, w / 3, h), p(Colors.black));
        canvas.drawRect(
          Rect.fromLTWH(w / 3, 0, w / 3, h),
          p(const Color(0xFFD32011)),
        );
        canvas.drawRect(
          Rect.fromLTWH(2 * w / 3, 0, w / 3, h),
          p(const Color(0xFF007A36)),
        );
        canvas.drawCircle(Offset(w / 2, h / 2), h * 0.20, p(Colors.white));
      default:
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p(AppTheme.linkBlue));
        canvas.drawCircle(
          Offset(w / 2, h / 2),
          h * 0.30,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        canvas.drawLine(
          Offset(w * 0.2, h / 2),
          Offset(w * 0.8, h / 2),
          Paint()
            ..color = Colors.white
            ..strokeWidth = 1,
        );
    }
  }

  void _star(Canvas canvas, Offset center, double r, Color color) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? r : r * 0.45;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FlagPainter oldDelegate) => oldDelegate.code != code;
}

class BadgePill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final List<Color> colors;
  const BadgePill({
    super.key,
    this.icon,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: Colors.white),
            const SizedBox(width: 3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                11,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LevelPill extends StatelessWidget {
  final int level;
  const LevelPill({super.key, required this.level});

  @override
  Widget build(BuildContext context) => BadgePill(
    icon: Icons.star,
    label: '$level',
    colors: const [Color(0xFF2ED3B7), Color(0xFF14A085)],
  );
}

class CharmPill extends StatelessWidget {
  final int value;
  const CharmPill({super.key, required this.value});

  @override
  Widget build(BuildContext context) => BadgePill(
    icon: Icons.favorite,
    label: '$value',
    colors: const [Color(0xFFF2B183), Color(0xFFE08A4C)],
  );
}

class SvipPill extends StatelessWidget {
  final int vip;
  const SvipPill({super.key, required this.vip});

  @override
  Widget build(BuildContext context) {
    if (SvipDecor.isValid(vip)) {
      return Semantics(label: 'SVIP $vip', child: SvipBadge(tier: vip));
    }
    return const BadgePill(
      label: 'SVIP',
      colors: [Color(0xFFB8B2C4), Color(0xFF8E87A0)],
    );
  }
}

class FamilyPill extends StatelessWidget {
  final String name;
  const FamilyPill({super.key, required this.name});

  @override
  Widget build(BuildContext context) => BadgePill(
    icon: Icons.shield,
    label: name,
    colors: const [Color(0xFF20D8A5), Color(0xFF0E9BB5)],
  );
}

class RoleTagPill extends StatelessWidget {
  final String label;
  const RoleTagPill({super.key, required this.label});
  @override
  Widget build(BuildContext context) {
    final key = label.trim().toLowerCase();
    final (icon, colors) = switch (key) {
      'owner' => (
        Icons.workspace_premium,
        const [Color(0xFFFFD54F), Color(0xFFB8860B)],
      ),
      'super admin' || 'global manager' => (
        Icons.admin_panel_settings,
        const [Color(0xFF7B1FA2), Color(0xFF311B92)],
      ),
      'admin' => (Icons.shield, const [Color(0xFFE53935), Color(0xFF8E0000)]),
      'cs leader' => (
        Icons.support_agent,
        const [Color(0xFF00897B), Color(0xFF004D40)],
      ),
      'cs' => (Icons.headset_mic, const [Color(0xFF26A69A), Color(0xFF00695C)]),
      'bd' => (
        Icons.business_center,
        const [Color(0xFFFF7043), Color(0xFFD84315)],
      ),
      'agent' => (
        Icons.handshake,
        const [Color(0xFF42A5F5), Color(0xFF1565C0)],
      ),
      'agency' => (
        Icons.apartment,
        const [Color(0xFF5E35B1), Color(0xFF311B92)],
      ),
      'host' => (Icons.mic, const [Color(0xFFEC407A), Color(0xFFAD1457)]),
      _ => (Icons.verified, const [Color(0xFF78909C), Color(0xFF37474F)]),
    };
    return BadgePill(icon: icon, label: label, colors: colors);
  }
}

class ProfileTags extends StatelessWidget {
  final int level;
  final int charm;
  final int vipTier;
  final int svipTier;
  final String familyName;
  final List<String> tags;
  final String agencyId;
  final String bdId;
  final String hostAgencyId;
  final Widget? vipTag;
  const ProfileTags({
    super.key,
    required this.level,
    this.charm = 0,
    this.vipTier = 0,
    this.svipTier = 0,
    this.familyName = '',
    this.tags = const [],
    this.agencyId = '',
    this.bdId = '',
    this.hostAgencyId = '',
    this.vipTag,
  });
  @override
  Widget build(BuildContext context) {
    final roles = <String>[];
    void add(String v) {
      final clean = v.trim();
      if (clean.isNotEmpty &&
          !roles.any((e) => e.toLowerCase() == clean.toLowerCase()))
        roles.add(clean);
    }

    for (final t in tags) add(t);
    if (hostAgencyId.isNotEmpty) add('Host');
    if (agencyId.isNotEmpty) add('Agency');
    if (bdId.isNotEmpty) add('BD');
    const order = [
      'owner',
      'super admin',
      'global manager',
      'admin',
      'cs leader',
      'cs',
      'bd',
      'agent',
      'agency',
      'host',
    ];
    roles.sort((a, b) {
      final ai = order.indexOf(a.toLowerCase()),
          bi = order.indexOf(b.toLowerCase());
      return (ai < 0 ? 99 : ai).compareTo(bi < 0 ? 99 : bi);
    });
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      children: [
        LevelPill(level: level),
        if (charm > 0) CharmPill(value: charm),
        for (final r in roles) RoleTagPill(label: r),
        if (SvipDecor.isValid(svipTier))
          SvipTag(tier: svipTier)
        else if (vipTag != null)
          vipTag!,
        if (familyName.isNotEmpty && familyName != 'No family')
          FamilyPill(name: familyName),
      ],
    );
  }
}
