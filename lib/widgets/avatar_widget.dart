import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../theme/app_theme.dart';

class AvatarWidget extends StatelessWidget {
  final AppUser user;
  final double size;
  final bool ring;
  const AvatarWidget({super.key, required this.user, this.size = 48, this.ring = false});
  @override
  Widget build(BuildContext context) {
    final gradient = AppTheme.roomGradients[user.id % AppTheme.roomGradients.length];
    final circle = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradient),
        shape: BoxShape.circle,
      ),
      child: Text(user.initials, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.38)),
    );
    if (!ring) return circle;
    return Container(
      width: size + 4,
      height: size + 4,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppTheme.gold, width: 2)),
      child: circle,
    );
  }
}
