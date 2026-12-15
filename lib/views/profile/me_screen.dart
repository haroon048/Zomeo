import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/avatar_presets.dart';
import '../../data/economy_catalog.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../agency/agency_screen.dart';
import '../admin/admin_panel_screen.dart';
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

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        festive: true,
        child: SingleChildScrollView(
          child: Column(
            children: [
              _header(context, state),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _balanceCard(
                            context,
                            'Balance',
                            '${state.formatNumber(state.coins)} coins >',
                            AppTheme.balanceGradient,
                            Icons.account_balance_wallet_outlined,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const WalletScreen(),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _balanceCard(
                            context,
                            'SVIP',
                            '2026-11-17 >',
                            AppTheme.svipGradient,
                            Icons.diamond_outlined,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const VipScreen(),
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
                        Icons.headset,
                        AppTheme.purple,
                        'Host center',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const HostCenterScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.image,
                        AppTheme.pink,
                        'Upload room theme',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const UploadRoomThemeScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.emoji_events,
                        AppTheme.gold,
                        'Medal gallery',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MedalGalleryScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.store,
                        AppTheme.orange,
                        'Store',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StoreScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.checkroom,
                        AppTheme.purple,
                        'My dress',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MyDressScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.family_restroom,
                        AppTheme.ok,
                        'Family',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FamilyScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.star,
                        AppTheme.gold,
                        'Level',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LevelScreen(),
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _levelPill('5', AppTheme.ok),
                            const SizedBox(width: 4),
                            _levelPill('6', AppTheme.gold),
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
                        Icons.help_outline,
                        AppTheme.purple,
                        'Feedback & Help',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const HelpScreen()),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.settings,
                        AppTheme.muted,
                        'Settings',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    _vehicleCard(context, state),
                    const SizedBox(height: 16),
                    _menuGroup([
                      _menuRow(
                        context,
                        Icons.diversity_3,
                        AppTheme.linkBlue,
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
                        AppTheme.pink,
                        'Moments',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MomentsScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.task_alt,
                        AppTheme.ok,
                        'Tasks and check-in',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const TasksScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.groups,
                        AppTheme.linkBlue,
                        'Agency',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AgencyScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.edit_outlined,
                        AppTheme.purple,
                        'Edit profile',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        ),
                      ),
                      _menuRow(
                        context,
                        Icons.face,
                        AppTheme.pink,
                        'Avatar preset',
                        () => _avatarPresetSheet(context, state),
                      ),
                      if (state.isAdmin)
                        _menuRow(
                          context,
                          Icons.admin_panel_settings,
                          AppTheme.err,
                          'Admin panel',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AdminPanelScreen(),
                            ),
                          ),
                        ),
                    ]),
                    if (state.isSuspended) ...[
                      const SizedBox(height: 16),
                      ProCard(
                        color: const Color(0xFFFFF0F0),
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

  Widget _header(BuildContext context, AppState state) {
    final me = state.me;
    final topInset = MediaQuery.viewPaddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
      child: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
        child: Stack(
          children: [
            Positioned(
              top: -54,
              right: -24,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
            ),
            Positioned(
              bottom: -64,
              right: 72,
              child: Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.gold2.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, topInset + 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      InkWell(
                        onTap: state.avatarUploading
                            ? null
                            : () => _photoSheet(context, state),
                        customBorder: const CircleBorder(),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            AvatarWidget(
                              user: me,
                              size: 68,
                              ring: true,
                              framed: true,
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppTheme.gold2,
                                    width: 1.4,
                                  ),
                                  boxShadow: AppTheme.cardShadow,
                                ),
                                child: state.avatarUploading
                                    ? const Padding(
                                        padding: EdgeInsets.all(5),
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppTheme.violet,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt,
                                        size: 14,
                                        color: AppTheme.darkGold,
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              me.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.display(21, color: Colors.white),
                            ),
                            const SizedBox(height: 7),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _levelPill('5', AppTheme.ok),
                                _levelPill('6', AppTheme.gold),
                                if (state.vip > 0)
                                  _levelPill(
                                    'SVIP ${state.vip}',
                                    AppTheme.pink,
                                  ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.28,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.family_restroom,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Sweet Family',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTheme.body(
                                            11.5,
                                            weight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'ID ${me.id}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.body(
                                          12.5,
                                          weight: FontWeight.w600,
                                          color: Colors.white.withValues(
                                            alpha: 0.88,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    InkWell(
                                      onTap: () async {
                                        await Clipboard.setData(
                                          ClipboardData(text: '${me.id}'),
                                        );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text('ID copied'),
                                            ),
                                          );
                                        }
                                      },
                                      customBorder: const CircleBorder(),
                                      child: Padding(
                                        padding: const EdgeInsets.all(5),
                                        child: Icon(
                                          Icons.copy,
                                          size: 15,
                                          color: Colors.white.withValues(
                                            alpha: 0.9,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      GoldButton(
                        label: 'Edit',
                        small: true,
                        ghost: true,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const EditProfileScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          _headerStat(
                            context,
                            state,
                            state.followCount,
                            'Follow',
                            'Following',
                          ),
                          const VerticalDivider(
                            width: 1,
                            thickness: 1,
                            indent: 8,
                            endIndent: 8,
                            color: AppTheme.line,
                          ),
                          _headerStat(
                            context,
                            state,
                            state.fansCount,
                            'Fans',
                            'Followers',
                          ),
                          const VerticalDivider(
                            width: 1,
                            thickness: 1,
                            indent: 8,
                            endIndent: 8,
                            color: AppTheme.line,
                          ),
                          _headerStat(
                            context,
                            state,
                            state.friendsCount,
                            'Friends',
                            'Following',
                          ),
                          const VerticalDivider(
                            width: 1,
                            thickness: 1,
                            indent: 8,
                            endIndent: 8,
                            color: AppTheme.line,
                          ),
                          _headerStatWithBadge(
                            context,
                            state,
                            state.visitorsCount,
                            'Visitors',
                            state.visitorsBadge,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vehicleCard(BuildContext context, AppState state) {
    final me = state.me;
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MyDressScreen())),
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            gradient: AppTheme.festiveGradient,
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 6),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeInOut,
                  builder: (_, value, child) => Transform.translate(
                    offset: Offset(value, 0),
                    child: child,
                  ),
                  child: const Icon(
                    Icons.directions_car,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Animated vehicle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(17, color: Colors.white),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      EconomyCatalog.storeItemById(
                            me.equippedVehicleId,
                          )?.name ??
                          'Equip a vehicle from My dress',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        12.5,
                        weight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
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
              const Divider(height: 1, indent: 66, endIndent: 16),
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Profile photo removed'),
                          ),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Photo could not be removed.'),
                          ),
                        );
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
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 82,
      );
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorText('Photo picker could not open', error),
            ),
          ),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      }
    } on CloudinaryException catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo could not save. Try again.'),
          ),
        );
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Avatar preset could not save.'),
                              ),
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

  Widget _levelPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, Color.lerp(color, AppTheme.deepPurple, 0.28)!],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: AppTheme.body(11, weight: FontWeight.w800, color: Colors.white),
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
          state.setFollowsTab(tab);
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const FollowsScreen()));
        },
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('$value', style: AppTheme.display(18)),
              ),
              const SizedBox(height: 1),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  11.5,
                  weight: FontWeight.w700,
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
          state.setFollowsTab('Followers');
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const FollowsScreen()));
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
                    child: Text('$value', style: AppTheme.display(18)),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: -9,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
    Gradient gradient,
    IconData icon,
    VoidCallback onTap,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: 94 * textScale.clamp(1, 1.25),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: radius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.4)),
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg - 1),
            child: Stack(
              children: [
                Positioned(
                  top: -28,
                  right: -18,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppTheme.gold2.withValues(alpha: 0.55),
                        width: 1.6,
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(icon, size: 18, color: AppTheme.gold2),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.display(
                              16,
                              color: const Color(0xFFFFD54F),
                            ).copyWith(fontStyle: FontStyle.italic),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: AppTheme.display(18, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _menuRow(
    BuildContext context,
    IconData icon,
    Color tint,
    String title,
    VoidCallback onTap, {
    Widget? trailing,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              ProIconBadge(
                icon: icon,
                size: 40,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [tint, Color.lerp(tint, AppTheme.deepPurple, 0.38)!],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    14.5,
                    weight: FontWeight.w700,
                    color: AppTheme.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  const Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: AppTheme.muted,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
