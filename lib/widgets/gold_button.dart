import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool ghost;
  final bool small;
  const GoldButton({super.key, required this.label, this.onPressed, this.ghost = false, this.small = false});
  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(small ? 999 : 14);
    if (ghost) {
      return SizedBox(
        height: small ? 32 : 46,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: AppTheme.card,
            side: const BorderSide(color: AppTheme.gold, width: 1.2),
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: AppTheme.body(small ? 12 : 14, weight: FontWeight.w700, color: AppTheme.text))),
        ),
      );
    }
    return Container(
      height: small ? 32 : 46,
      decoration: BoxDecoration(gradient: AppTheme.goldGradient, borderRadius: radius, boxShadow: [BoxShadow(color: AppTheme.gold.withValues(alpha: 0.3), blurRadius: 8, offset: const Offset(0, 3))]),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: radius)),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: AppTheme.body(small ? 12 : 14, weight: FontWeight.w700, color: AppTheme.darkText))),
      ),
    );
  }
}
