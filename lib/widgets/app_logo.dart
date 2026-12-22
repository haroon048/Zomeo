import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  final Color color;
  const AppLogo({super.key, this.size = 48, this.color = AppTheme.gold});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.22),
      child: Image.asset(
        AppTheme.logoAsset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, _, _) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          color: AppTheme.deepRed,
          child: Icon(Icons.mic, color: color, size: size * 0.55),
        ),
      ),
    );
  }
}
