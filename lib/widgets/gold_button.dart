import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Primary call-to-action used across Mini Voice Party.
///
/// The button grows with the user's text scale instead of shrinking its
/// label, keeps a comfortable tap target, and has a clear disabled state so
/// busy actions (for example "Please wait...") still read as intentional.
class GoldButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool ghost;
  final bool small;

  const GoldButton({
    super.key,
    required this.label,
    this.onPressed,
    this.ghost = false,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final radius = BorderRadius.circular(999);
    final labelStyle = AppTheme.display(
      small ? 13 : 15,
      color: ghost
          ? (enabled ? AppTheme.deepPurple : AppTheme.muted)
          : AppTheme.darkText,
    );
    final padding = EdgeInsets.symmetric(
      horizontal: small ? 16 : 22,
      vertical: small ? 8 : 13,
    );
    final minimumSize = Size(0, small ? 36 : 48);

    final child = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: labelStyle,
    );

    if (ghost) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white.withValues(alpha: 0.94),
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.55),
          foregroundColor: AppTheme.deepPurple,
          disabledForegroundColor: AppTheme.muted,
          side: BorderSide(
            color: enabled ? AppTheme.gold : AppTheme.line,
            width: 1.4,
          ),
          elevation: 0,
          minimumSize: minimumSize,
          padding: padding,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        child: child,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled
            ? AppTheme.goldGradient
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE4D9B8), Color(0xFFD8CBA6)],
              ),
        borderRadius: radius,
        border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: AppTheme.gold.withValues(alpha: 0.34),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : const [],
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: AppTheme.darkText,
          disabledForegroundColor: AppTheme.darkText.withValues(alpha: 0.62),
          shadowColor: Colors.transparent,
          elevation: 0,
          minimumSize: minimumSize,
          padding: padding,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        child: child,
      ),
    );
  }
}
