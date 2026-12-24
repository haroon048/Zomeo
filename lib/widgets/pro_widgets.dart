import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shared professional UI building blocks used across Mini Voice Party screens.
///
/// Keeping these in one place means Home, Profile, Messages, Wallet, Store,
/// Host Center and the rest share the same spacing, card radius, shadows and
/// empty/loading language instead of each screen inventing its own.
class ProBackground extends StatelessWidget {
  final Widget child;
  final bool festive;

  /// Admin/host room picture. Empty means the same royal background
  /// Home and Me use. A picture always fills the whole screen with
  /// BoxFit.cover (centred, never stretched), whatever its size.
  final String imageUrl;

  /// Optional room theme gradient, used only when there is no picture
  /// and the room is not on the default Mini Voice Party background.
  final List<Color>? gradientColors;

  const ProBackground({
    super.key,
    required this.child,
    this.festive = false,
    this.imageUrl = '',
    this.gradientColors,
  });

  Widget _royal() => Image.asset(
    AppTheme.royalBgAsset,
    fit: BoxFit.cover,
    alignment: Alignment.center,
    cacheWidth: 720,
    errorBuilder: (_, _, _) => const ColoredBox(color: AppTheme.bg),
  );

  @override
  Widget build(BuildContext context) {
    final picture = imageUrl.trim();
    return Stack(
      fit: StackFit.expand,
      children: [
        if (picture.startsWith('https://'))
          Image.network(
            picture,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            cacheWidth: 1080,
            errorBuilder: (_, _, _) => _royal(),
          )
        else if (gradientColors != null)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: gradientColors!,
              ),
            ),
          )
        else
          _royal(),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.42),
                const Color(0xFF180307).withValues(alpha: 0.30),
                Colors.black.withValues(alpha: 0.55),
              ],
              stops: const [0, 0.45, 1],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class ProCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Gradient? gradient;
  final Color? color;

  const ProCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.onTap,
    this.gradient,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    final content = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? (color ?? AppTheme.card) : null,
        gradient: gradient,
        borderRadius: radius,
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.55)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(onTap: onTap, borderRadius: radius, child: content),
    );
  }
}

class ProSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final IconData? icon;

  const ProSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            ProIconBadge(icon: icon!, size: 34),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(18),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      12.5,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class ProIconBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final Gradient gradient;
  final Color iconColor;

  const ProIconBadge({
    super.key,
    required this.icon,
    this.size = 42,
    this.gradient = AppTheme.brandGradient,
    this.iconColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(size * 0.34),
        boxShadow: [
          BoxShadow(
            color: AppTheme.festiveRed.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(icon, color: iconColor, size: size * 0.52),
    );
  }
}

class ProPill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Gradient gradient;
  final Color textColor;

  const ProPill({
    super.key,
    required this.label,
    this.icon,
    this.gradient = AppTheme.goldGradient,
    this.textColor = AppTheme.darkText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppTheme.gold.withValues(alpha: 0.24),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                12,
                weight: FontWeight.w800,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ProEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;
  final bool compact;

  const ProEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(compact ? 18 : 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: ProCard(
            padding: EdgeInsets.symmetric(
              horizontal: 22,
              vertical: compact ? 20 : 28,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProIconBadge(icon: icon, size: compact ? 52 : 64),
                const SizedBox(height: 14),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTheme.display(compact ? 17 : 19),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
                if (action != null) ...[const SizedBox(height: 16), action!],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ProLoading extends StatelessWidget {
  final String label;

  const ProLoading({super.key, this.label = 'Loading…'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.gold.withValues(alpha: 0.55)),
              boxShadow: AppTheme.cardShadow,
            ),
            child: const CircularProgressIndicator(
              color: AppTheme.gold2,
              strokeWidth: 3.2,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            style: AppTheme.body(
              13,
              weight: FontWeight.w700,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Gradient page header for screens that use a plain [AppBar] today. Screens
/// can drop this in as a sliver/header block without changing navigation.
class ProGradientHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;

  const ProGradientHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepPurple.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(21, color: Colors.white),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      12.5,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
