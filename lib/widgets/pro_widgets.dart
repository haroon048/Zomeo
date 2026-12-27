import 'package:flutter/material.dart';

import '../core/app_localization.dart';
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
    cacheWidth: 1080,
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
                const Color(0xFF2B0714).withValues(alpha: 0.36),
                const Color(0xFF3D0A1E).withValues(alpha: 0.26),
                const Color(0xFF2B0714).withValues(alpha: 0.48),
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

/// Real golden coin artwork used wherever a coin amount is shown,
/// instead of the plain Material monetization icon.
class CoinIcon extends StatelessWidget {
  final double size;
  const CoinIcon({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/gifts/lucky-coin.webp',
    width: size,
    height: size,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.high,
    errorBuilder: (_, _, _) => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppTheme.goldGradient,
      ),
    ),
  );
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
        border: Border.all(color: AppTheme.selection.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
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
                  title.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(18),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!.tr,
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
  final bool coinIcon;
  final Gradient gradient;
  final Color textColor;

  const ProPill({
    super.key,
    required this.label,
    this.icon,
    this.coinIcon = false,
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
          if (coinIcon) ...[
            const CoinIcon(size: 16),
            const SizedBox(width: 4),
          ] else if (icon != null) ...[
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

/// Decent professional app bar shared by every panel and center.
///
/// Deep red gradient, a small gold icon badge, title with an optional
/// one-line subtitle and a hairline gold divider. Deliberately calm:
/// no bright blocks, no heavy glow, so panels read like a proper
/// admin product while staying in the Mini Voice Party theme.
class PanelAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool coinIcon;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final IconData leadingIcon;

  const PanelAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = Icons.admin_panel_settings_outlined,
    this.coinIcon = false,
    this.actions,
    this.bottom,
    this.leadingIcon = Icons.arrow_back_rounded,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: AppTheme.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 4,
      leading: IconButton(
        icon: Icon(leadingIcon, size: 22),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppTheme.selection.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppTheme.selection.withValues(alpha: 0.35),
              ),
            ),
            child: coinIcon
                ? const Center(child: CoinIcon(size: 26))
                : Icon(icon, size: 20, color: AppTheme.selection),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      actions: actions,
      bottom: bottom,
      flexibleSpace: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2E0A10), Color(0xFF1D0509)],
          ),
          border: Border(
            bottom: BorderSide(
              color: AppTheme.selection.withValues(alpha: 0.28),
            ),
          ),
        ),
      ),
    );
  }
}

/// Decent professional section card shared by every panel and center.
///
/// One calm surface everywhere: deep red gradient, soft gold hairline
/// border, gentle shadow, an icon badge chosen from the section title
/// and consistent spacing. Replaces the loud yellow-bordered boxes
/// each panel used to draw on its own.
class PanelCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool coinIcon;
  final Widget? trailing;
  final bool dense;
  final List<Widget> children;

  const PanelCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.coinIcon = false,
    this.trailing,
    this.dense = false,
    required this.children,
  });

  IconData get _icon {
    if (icon != null) return icon!;
    final t = title.toLowerCase();
    if (t.contains('find user') || t.contains('search')) {
      return Icons.person_search_outlined;
    }
    if (t.contains('dashboard')) return Icons.dashboard_outlined;
    if (t.contains('ban') || t.contains('unban')) return Icons.block_outlined;
    if (t.contains('vip') || t.contains('svip')) {
      return Icons.workspace_premium_outlined;
    }
    if (t.contains('frame')) return Icons.crop_square_rounded;
    if (t.contains('tag')) return Icons.local_offer_outlined;
    if (t.contains('agency')) return Icons.business_center_outlined;
    if (t.contains('bd')) return Icons.handshake_outlined;
    if (t.contains('admin')) return Icons.shield_outlined;
    if (t.contains('manager') || t.contains('panel access')) {
      return Icons.admin_panel_settings_outlined;
    }
    if (t.contains('host')) return Icons.headset_mic_outlined;
    if (t.contains('room')) return Icons.meeting_room_outlined;
    if (t.contains('price') || t.contains('coin')) {
      return Icons.toll_outlined;
    }
    if (t.contains('level') || t.contains('threshold')) {
      return Icons.trending_up_rounded;
    }
    if (t.contains('gift')) return Icons.card_giftcard_outlined;
    if (t.contains('earning') || t.contains('salary') || t.contains('income')) {
      return Icons.account_balance_wallet_outlined;
    }
    if (t.contains('permission')) return Icons.lock_outline_rounded;
    if (t.contains('setting')) return Icons.settings_outlined;
    if (t.contains('create')) return Icons.add_circle_outline_rounded;
    if (t.contains('user')) return Icons.people_outline_rounded;
    if (t.contains('report')) return Icons.flag_outlined;
    if (t.contains('support')) return Icons.support_agent_outlined;
    if (t.contains('withdraw')) return Icons.payments_outlined;
    if (t.contains('application')) return Icons.assignment_outlined;
    return Icons.widgets_outlined;
  }

  bool get _showCoin =>
      coinIcon ||
      (icon == null &&
          (title.toLowerCase().contains('price') ||
              title.toLowerCase().contains('coin')));

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(dense ? 18 : 22);
    return Container(
      margin: EdgeInsets.only(bottom: dense ? 10 : 14),
      padding: EdgeInsets.all(dense ? 14 : 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppTheme.card2.withValues(alpha: 0.94),
            AppTheme.card.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: radius,
        border: Border.all(color: AppTheme.selection.withValues(alpha: 0.26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: dense ? 32 : 36,
                  height: dense ? 32 : 36,
                  decoration: BoxDecoration(
                    color: AppTheme.selection.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: AppTheme.selection.withValues(alpha: 0.24),
                    ),
                  ),
                  child: _showCoin
                      ? Center(child: CoinIcon(size: dense ? 22 : 25))
                      : Icon(
                          _icon,
                          size: dense ? 17 : 19,
                          color: AppTheme.selection,
                        ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(dense ? 15 : 16.5),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            12,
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
            SizedBox(height: dense ? 12 : 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// Calm access message for a panel/center the account cannot open yet.
class PanelAccessMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const PanelAccessMessage({
    super.key,
    this.icon = Icons.lock_outline_rounded,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: PanelCard(
            title: title,
            icon: icon,
            children: [
              Text(
                message,
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
