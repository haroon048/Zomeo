import 'package:flutter/material.dart';
import '../data/avatar_presets.dart';
import '../models/app_user.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';

class AvatarWidget extends StatelessWidget {
  final AppUser user;
  final double size;
  final bool ring;
  const AvatarWidget({
    super.key,
    required this.user,
    this.size = 48,
    this.ring = false,
  });

  @override
  Widget build(BuildContext context) {
    final index = AvatarPresets.indexFor(user.avatarPreset, user.id);
    final gradient = AvatarPresets.gradients[index];
    final hasPreset = user.avatarPreset.isNotEmpty;
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        shape: BoxShape.circle,
      ),
      child: hasPreset
          ? Icon(
              AvatarPresets.icons[index],
              color: Colors.white,
              size: size * 0.48,
            )
          : Text(
              user.initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: size * 0.38,
              ),
            ),
    );
    final circle = CloudinaryService.isValidAvatarUrl(user.avatarUrl)
        ? ClipOval(
            child: Image.network(
              user.avatarUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : fallback,
            ),
          )
        : fallback;
    if (!ring) return circle;
    return Container(
      width: size + 4,
      height: size + 4,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.gold, width: 2),
      ),
      child: circle,
    );
  }
}
