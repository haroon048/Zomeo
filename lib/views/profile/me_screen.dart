import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../core/app_localization.dart';
import '../../data/avatar_presets.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/golden_id_badge.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/vip_decor.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../agency/agency_screen.dart';
import '../admin/admin_panel_screen.dart';
import '../admin/bd_center_screen.dart';
import '../admin/manager_panel_screen.dart';
import '../admin/manager_role_panel_screen.dart';
import '../admin/super_admin_panel_screen.dart';
import '../coin_reseller/coin_reseller_panel_screen.dart';
import '../coin_seller/coin_seller_panel_screen.dart';
import '../commission/commission_screen.dart';
import '../community/community_screen.dart';
import '../family/family_screen.dart';
import '../host/host_center_screen.dart';
import '../level/level_screen.dart';
import '../moments/moments_screen.dart';
import '../settings/help_screen.dart';
import '../settings/settings_screen.dart';
import '../store/store_screen.dart';
import '../tasks/tasks_screen.dart';
import '../vip/vip_screen.dart';
import '../wallet/wallet_screen.dart';
import 'edit_profile_screen.dart';
import 'follows_screen.dart';
import 'medal_gallery_screen.dart';
import 'my_dress_screen.dart';
import 'upload_room_theme_screen.dart';
import 'user_profile_screen.dart';
import '../../widgets/app_popup.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _header(context, state),
              _statsRow(context, state),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _balanceCard(
                            context,
                            'VIP',
                            state.vipTier > 0
                                ? 'VIP ${state.vipTier} >'
                                : 'Not active >',
                            'assets/cards/vip-card.webp',
                            0.145,
                            0.765,
                            0.32,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const VipScreen(svip: false),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _balanceCard(
                            context,
                            'Balance',
                            '${state.formatNumber(state.coins)} >',
                            'assets/cards/balance-card.webp',
                            0.175,
                            0.605,
                            0.29,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const WalletScreen(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _balanceCard(
                            context,
                            'SVIP',
                            state.svipTier > 0
                                ? 'SVIP ${state.svipTier} >'
                                : 'Not active >',
                            'assets/cards/svip-card.webp',
                            0.175,
                            0.695,
                            0.29,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const VipScreen(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _balanceCard(
                            context,
                            'Withdraw',
                            '${state.formatNumber(state.beans)} beans >',
                            'assets/cards/withdraw-card.webp',
                            0.065,
                            0.625,
                            0.29,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const WalletScreen(initialTab: 1),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _menuGroup([
                      _menuRow(
                        context,
                        Icons.cottage_outlined,
                        'Host center',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const HostCenterScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.groups_outlined,
                        'Agency center',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AgencyScreen(),
                          ),
                        ),
                        trailing: _agencyBadge(state),
                      ),
                      _menuRow(
                        context,
                        Icons.image_outlined,
                        'Upload room theme',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UploadRoomThemeScreen(),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _menuGroup([
                      _menuRow(
                        context,
                        Icons.military_tech_outlined,
                        'Medal gallery',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MedalGalleryScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.storefront_outlined,
                        'Store',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StoreScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.shopping_bag_outlined,
                        'My dress',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MyDressScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.people_outline,
                        'Family',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FamilyScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.star_border_rounded,
                        'Level',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LevelScreen(),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Always show both badges, even LV 0 /
                            // heart 0, so sending/receiving
                            // progress is visible from the start.
                            if (state.ownWalletReady) ...[
                              LevelPill(level: state.senderLevel),
                              const SizedBox(width: 4),
                              CharmPill(value: state.receiverLevel),
                            ] else ...[
                              const BadgePill(
                                icon: Icons.star,
                                label: 'LV --',
                                colors: [Color(0xFF5A6472), Color(0xFF39404C)],
                              ),
                              const SizedBox(width: 4),
                              const BadgePill(
                                icon: Icons.favorite,
                                label: '--',
                                colors: [Color(0xFF5A6472), Color(0xFF39404C)],
                              ),
                            ],
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right,
                              size: 19,
                              color: AppTheme.muted,
                            ),
                          ],
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.library_music_outlined,
                        'Transfer songs',
                        () => _transferSongsSheet(context),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _menuGroup([
                      _menuRow(
                        context,
                        Icons.diversity_3_outlined,
                        'Community',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CommunityScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.photo_library_outlined,
                        'Moments',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MomentsScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.task_alt_outlined,
                        'Tasks and check-in',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TasksScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.help_outline,
                        'Feedback & Help',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const HelpScreen()),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.edit_outlined,
                        'Edit profile',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.face_outlined,
                        'Avatar preset',
                        () => _avatarPresetSheet(context, state),
                      ),
                      // A Manager ID that also carries the Super
                      // Admin tag uses the Manager Panel below;
                      // the Super Admin panel would only show a
                      // dead access message for that ID.
                      if (state.isSuperAdmin &&
                          !(state.adminUser?.isPanelManager ?? false))
                        _menuRow(
                          context,
                          Icons.admin_panel_settings,
                          'Super Admin panel',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SuperAdminPanelScreen(),
                            ),
                          ),
                        ),
                      if (state.canSeeManagerRolePanel)
                        _menuRow(
                          context,
                          Icons.manage_accounts_outlined,
                          'Manager Panel',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ManagerRolePanelScreen(),
                            ),
                          ),
                        ),
                      if (state.canSeeManagerPanel)
                        _menuRow(
                          context,
                          Icons.workspace_premium_outlined,
                          'Global Manager Panel',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ManagerPanelScreen(),
                            ),
                          ),
                        ),
                      if (state.canSeeAdminPanel)
                        _menuRow(
                          context,
                          Icons.admin_panel_settings_outlined,
                          'Admin Center',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AdminPanelScreen(),
                            ),
                          ),
                        ),
                      if (state.canSeeBdCenter)
                        _menuRow(
                          context,
                          Icons.business_center_outlined,
                          'BD Center',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BdCenterScreen(),
                            ),
                          ),
                        ),
                      _menuRow(
                        context,
                        Icons.account_balance_wallet_outlined,
                        'Commission & Targets',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const CommissionScreen(),
                          ),
                        ),
                        coinIcon: true,
                      ),
                      if (state.canSeeCoinSellerPanel)
                        _menuRow(
                          context,
                          Icons.storefront_outlined,
                          'Coin Seller Panel',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CoinSellerPanelScreen(),
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/tags/coin-seller-tag.webp',
                                height: 26,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_right,
                                size: 20,
                                color: Color(0xFFB9B9C4),
                              ),
                            ],
                          ),
                          coinIcon: true,
                        ),
                      if (state.canSeeCoinResellerPanel)
                        _menuRow(
                          context,
                          Icons.storefront_outlined,
                          'Coin Reseller Panel',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CoinResellerPanelScreen(),
                            ),
                          ),
                          coinIcon: true,
                        ),
                    ]),
                    const SizedBox(height: 16),
                    _menuGroup([
                      _menuRow(
                        context,
                        Icons.settings_outlined,
                        'Setting',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                      ),
                    ]),
                    if (state.isSuspended) ...[
                      const SizedBox(height: 16),
                      ProCard(
                        color: AppTheme.card2,
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppTheme.err,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                state.suspensionMessage,
                                style: AppTheme.body(
                                  13,
                                  weight: FontWeight.w600,
                                  color: AppTheme.err,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _transferSongsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Transfer songs', style: AppTheme.display(19)),
              const SizedBox(height: 8),
              Text(
                'Song transfer is not live yet. When this feature arrives, '
                'you will be able to transfer your songs to your personal room. '
                'No songs are uploaded or transferred yet.',
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Got it',
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statsRow(BuildContext context, AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headerStat(context, state, state.followCount, 'Follow', 'Follow'),
          _headerStat(context, state, state.fansCount, 'Fans', 'Fans'),
          _headerStat(context, state, state.friendsCount, 'Friends', 'Friends'),
          _headerStatWithBadge(
            context,
            state,
            state.visitorsCount,
            'Visitors',
            state.visitorsBadge,
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, AppState state) {
    final me = state.me;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final familyName = state.myProfile?.familyId == 'sweet-family'
        ? 'Sweet Family'
        : 'No family';
    return Padding(
      padding: EdgeInsets.fromLTRB(14, topInset + 18, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Clean header (Haroon photo 24 Dec): fixed DP box,
              // no added wings backdrop, nothing overlaps the
              // name / ID badge / details column.
              SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  children: [
                    Center(
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => UserProfileScreen(
                              userId: me.id,
                              profile: state.myProfile,
                            ),
                          ),
                        ),
                        child: AvatarWidget(
                          user: me,
                          size: 68,
                          ring: true,
                          framed: true,
                          profileMode: true,
                          svipTier: state.svipTier,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 10,
                      bottom: 10,
                      child: InkWell(
                        onTap: state.avatarUploading
                            ? null
                            : () => _photoSheet(context, state),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: AppTheme.goldGradient,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.4),
                            boxShadow: AppTheme.cardShadow,
                          ),
                          child: state.avatarUploading
                              ? const Padding(
                                  padding: EdgeInsets.all(6),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.darkText,
                                  ),
                                )
                              : const Icon(
                                  Icons.camera_alt,
                                  size: 15,
                                  color: AppTheme.darkText,
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: GestureDetector(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => UserProfileScreen(
                                  userId: me.id,
                                  profile: state.myProfile,
                                ),
                              ),
                            ),
                            child: DecoratedName(
                              name: me.name,
                              size: 23,
                              color: AppTheme.gold2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        FlagChip(country: me.country),
                        InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => UserProfileScreen(
                                userId: me.id,
                                profile: state.myProfile,
                              ),
                            ),
                          ),
                          customBorder: const CircleBorder(),
                          child: const Padding(
                            padding: EdgeInsets.all(2),
                            child: Icon(
                              Icons.chevron_right,
                              size: 26,
                              color: AppTheme.champagne,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _idBadge(context, me.id),
                    ),
                    if (state.myProfile != null) ...[
                      const SizedBox(height: 7),
                      Text(
                        [
                          if (state.myProfile!.gender.trim().isNotEmpty)
                            state.myProfile!.gender.trim(),
                          state.myProfile!.countryLabel,
                          if (state.myProfile!.birthDate != null)
                            state.myProfile!.birthdayLabel,
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          12.5,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (state.ownWalletReady) ...[
                          LevelPill(level: state.senderLevel),
                          const SizedBox(width: 8),
                          CharmPill(value: state.receiverLevel),
                        ] else ...[
                          const BadgePill(
                            icon: Icons.star,
                            label: 'LV --',
                            colors: [Color(0xFF5A6472), Color(0xFF39404C)],
                          ),
                          const SizedBox(width: 8),
                          const BadgePill(
                            icon: Icons.favorite,
                            label: '--',
                            colors: [Color(0xFF5A6472), Color(0xFF39404C)],
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Tags full width below DP + name/ID, wrapping like the
          // reference (SVIP/VIP first, then every role tag).
          ProfileTags(
            level: state.senderLevel,
            charm: state.receiverLevel,
            levelsReady: state.ownWalletReady,
            vipTier: state.vipTier,
            svipTier: state.svipTier,
            familyName: familyName,
            tags: [
              ...(state.myProfile?.tags ?? const <String>[]),
              if (state.isGlobalManager) 'Global Manager',
              if (state.isSuperAdmin) 'Super Admin',
            ],
            earnedMedals: state.ownWalletReady ? state.earnedMedals : const [],
            agencyId: state.myProfile?.agencyId ?? '',
            bdId: state.myProfile?.bdId ?? '',
            hostAgencyId: state.myProfile?.hostAgencyId ?? '',
            vipTag: VipTag(tier: state.vipTier),
            showLevelCharm: false,
          ),
        ],
      ),
    );
  }

  /// Red/gold ID badge from the reference: ID crest with red wings
  /// on the left, the real dynamic ID number in gold, white copy
  /// icon on the right. Tap copies the ID.
  Widget _idBadge(BuildContext context, int id) {
    return Semantics(
      button: true,
      label: 'ID $id, tap to copy',
      child: InkWell(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: '$id'));
          if (context.mounted) {
            AppPopup.show(context, 'ID copied');
          }
        },
        borderRadius: BorderRadius.circular(999),
        child: RoyalIdBadge(id: '$id'),
      ),
    );
  }

  Widget _menuGroup(List<Widget> rows) {
    return ProCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            rows[i],
            if (i != rows.length - 1)
              const Divider(height: 1, indent: 58, endIndent: 16),
          ],
        ],
      ),
    );
  }

  void _photoSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _sheetTile(
                icon: Icons.photo_library_outlined,
                title: 'Choose profile photo',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickPhoto(context, state);
                },
              ),
              if (state.me.avatarUrl.isNotEmpty)
                _sheetTile(
                  icon: Icons.delete_outline,
                  title: 'Remove profile photo',
                  color: AppTheme.err,
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    try {
                      await state.removeProfilePhoto();
                      if (context.mounted) {
                        AppPopup.show(context, 'Profile photo removed');
                      }
                    } catch (_) {
                      if (context.mounted) {
                        AppPopup.show(context, 'Photo could not be removed.');
                      }
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color color = AppTheme.violet,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: ProIconBadge(
        icon: icon,
        size: 42,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, AppTheme.deepPurple, 0.35)!],
        ),
      ),
      title: Text(
        title,
        style: AppTheme.body(
          15,
          weight: FontWeight.w700,
          color: color == AppTheme.err ? AppTheme.err : AppTheme.text,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
      onTap: onTap,
    );
  }

  Future<void> _pickPhoto(BuildContext context, AppState state) async {
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 95,
      );
    } catch (error) {
      if (context.mounted) {
        AppPopup.show(
          context,
          friendlyErrorText('Photo picker could not open', error),
        );
      }
      return;
    }
    if (picked == null || !context.mounted) return;
    final file = picked;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Use this profile photo?'),
        content: FutureBuilder(
          future: file.readAsBytes(),
          builder: (_, snapshot) => snapshot.hasData
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  child: Image.memory(
                    snapshot.data!,
                    width: 220,
                    height: 220,
                    fit: BoxFit.cover,
                  ),
                )
              : const SizedBox(width: 220, height: 220, child: ProLoading()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await state.uploadProfilePhoto(file);
      if (context.mounted) {
        AppPopup.show(context, 'Profile photo updated');
      }
    } on CloudinaryException catch (error) {
      if (context.mounted) {
        AppPopup.show(context, error.message);
      }
    } catch (_) {
      if (context.mounted) {
        AppPopup.show(context, 'Profile photo could not save. Try again.');
      }
    }
  }

  void _avatarPresetSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose avatar preset', style: AppTheme.display(19)),
              const SizedBox(height: 6),
              Text(
                'Tap your profile photo to upload a picture, or choose a preset below.',
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                children: [
                  for (var i = 0; i < AvatarPresets.ids.length; i++)
                    InkWell(
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        try {
                          await state.saveAvatarPreset(AvatarPresets.ids[i]);
                        } catch (_) {
                          if (context.mounted) {
                            AppPopup.show(
                              context,
                              'Avatar preset could not save.',
                            );
                          }
                        }
                      },
                      customBorder: const CircleBorder(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: AvatarPresets.gradients[i],
                              ),
                              border: Border.all(
                                color:
                                    state.me.avatarPreset ==
                                        AvatarPresets.ids[i]
                                    ? AppTheme.gold
                                    : Colors.white,
                                width: 3,
                              ),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Icon(
                              AvatarPresets.icons[i],
                              color: Colors.white,
                              size: 27,
                            ),
                          ),
                          if (state.me.avatarPreset == AvatarPresets.ids[i])
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppTheme.gold,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 14,
                                  color: AppTheme.darkText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerStat(
    BuildContext context,
    AppState state,
    int value,
    String label,
    String tab,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  ProfileStatsScreen(initialTab: tab, uid: state.authUid),
            ),
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$value', style: AppTheme.display(24)),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  13,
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

  Widget _headerStatWithBadge(
    BuildContext context,
    AppState state,
    int value,
    String label,
    int badge,
  ) {
    return Expanded(
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProfileStatsScreen(
                initialTab: 'Visitors',
                uid: state.authUid,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('$value', style: AppTheme.display(24)),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (badge > 0)
              Positioned(
                top: -14,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.err,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white, width: 1.4),
                  ),
                  child: Text(
                    '+$badge',
                    maxLines: 1,
                    style: AppTheme.body(
                      9.5,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _balanceCard(
    BuildContext context,
    String title,
    String value,
    String asset,
    double pillX,
    double pillY,
    double pillW,
    VoidCallback onTap,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final radius = BorderRadius.circular(18);
    final height = 104 * textScale.clamp(1.0, 1.2);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: LayoutBuilder(
              builder: (context, constraints) => Stack(
                fit: StackFit.expand,
                children: [
                  // Exact supplied card artwork, whole card shown.
                  Image.asset(
                    asset,
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.high,
                    errorBuilder: (_, _, _) => Container(
                      decoration: const BoxDecoration(
                        gradient: AppTheme.balanceGradient,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        title,
                        style: AppTheme.display(
                          21,
                          color: const Color(0xFFFFD54F),
                        ),
                      ),
                    ),
                  ),
                  // Dynamic amount/level pill over the artwork's
                  // baked pill, same place and style.
                  Positioned(
                    left: constraints.maxWidth * pillX,
                    top: height * pillY,
                    width: constraints.maxWidth * pillW,
                    height: 21,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF140A02),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: const Color(0xFFFFBE3C),
                          width: 1.2,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: AppTheme.body(
                            11.5,
                            weight: FontWeight.w900,
                            color: const Color(0xFFFFDC78),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Exact Agency badge on the Agency center row, only for an
  /// account that really is an agency.
  Widget? _agencyBadge(AppState state) {
    final profile = state.myProfile;
    final isAgency =
        state.adminUser?.role == 'agency' ||
        state.isGlobalManager ||
        (profile?.agencyId.trim().isNotEmpty ?? false) ||
        (profile?.tags.any((t) => t.trim().toLowerCase() == 'agency') ?? false);
    if (!isAgency) return null;
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RoleTagPill(label: 'Agency', height: 20),
        SizedBox(width: 6),
        Icon(Icons.chevron_right, size: 19, color: AppTheme.muted),
      ],
    );
  }

  Widget _menuRow(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback onTap, {
    Widget? trailing,
    bool coinIcon = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              coinIcon
                  ? const CoinIcon(size: 30)
                  : Icon(icon, size: 28, color: AppTheme.gold2),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    16,
                    weight: FontWeight.w600,
                    color: AppTheme.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: Color(0xFFB9B9C4),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
