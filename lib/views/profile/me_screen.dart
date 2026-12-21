import 'dart:math' as math;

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
import '../../widgets/vip_decor.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../agency/agency_screen.dart';
import '../admin/admin_panel_screen.dart';
import '../admin/manager_panel_screen.dart';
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

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      body: SingleChildScrollView(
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
                          AppTheme.balanceGradient,
                          'V',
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
                          'SVIP',
                          state.svipTier > 0
                              ? 'SVIP ${state.svipTier} >'
                              : 'Not active >',
                          AppTheme.svipGradient,
                          'V',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const VipScreen(),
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
                          'Balance',
                          '${state.formatNumber(state.coins)} >',
                          AppTheme.balanceGradient,
                          r'$',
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
                          'Withdraw',
                          '${state.formatNumber(state.beans)} beans >',
                          AppTheme.svipGradient,
                          'W',
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const WalletScreen(initialTab: 1),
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
                        MaterialPageRoute(builder: (_) => const StoreScreen()),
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
                        MaterialPageRoute(builder: (_) => const FamilyScreen()),
                      ),
                    ),
                    _menuRow(
                      context,
                      Icons.star_border_rounded,
                      'Level',
                      () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const LevelScreen()),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LevelPill(level: state.me.level),
                          const SizedBox(width: 4),
                          CharmPill(value: state.fansCount),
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
                      Icons.settings_outlined,
                      'Setting',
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
                        MaterialPageRoute(builder: (_) => const TasksScreen()),
                      ),
                    ),
                    _menuRow(
                      context,
                      Icons.groups_outlined,
                      'Agency',
                      () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AgencyScreen()),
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
                    if (state.isAdmin)
                      _menuRow(
                        context,
                        Icons.workspace_premium_outlined,
                        'Manager panel',
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const ManagerPanelScreen(),
                          ),
                        ),
                      ),
                    if (state.isAdmin)
                      _menuRow(
                        context,
                        Icons.admin_panel_settings_outlined,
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
                'Song transfer is not live yet. Jab ye feature ayega, '
                'aap apne songs apne personal room mein transfer kar '
                'sakenge. Abhi koi song upload ya transfer nahi hota.',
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
                  label: 'Samajh gaya',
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
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              UserProfileScreen(userId: me.id, profile: state.myProfile),
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _FestiveBannerPainter())),
          Padding(
            padding: EdgeInsets.fromLTRB(16, topInset + 26, 10, 30),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: AvatarWidget(
                        user: me,
                        size: 84,
                        ring: true,
                        framed: true,
                      ),
                    ),
                    Positioned(
                      right: -6,
                      bottom: -6,
                      child: InkWell(
                        onTap: state.avatarUploading
                            ? null
                            : () => _photoSheet(context, state),
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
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
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: DecoratedName(name: me.name, size: 22),
                          ),
                          const SizedBox(width: 6),
                          FlagChip(country: me.country),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF8E87A0),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'ID',
                              style: AppTheme.body(
                                10.5,
                                weight: FontWeight.w800,
                                color: Colors.white,
                              ).copyWith(fontStyle: FontStyle.italic),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${me.id}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.display(
                                17,
                                color: const Color(0xFF3A3A44),
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () async {
                              await Clipboard.setData(
                                ClipboardData(text: '${me.id}'),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('ID copied')),
                                );
                              }
                            },
                            customBorder: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(5),
                              child: Icon(
                                Icons.copy,
                                size: 16,
                                color: Color(0xFF6B6B78),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ProfileTags(
                        level: me.level,
                        charm: state.fansCount,
                        vipTier: state.vipTier,
                        svipTier: state.svipTier,
                        familyName: familyName,
                        tags: state.myProfile?.tags ?? const [],
                        agencyId: state.myProfile?.agencyId ?? '',
                        bdId: state.myProfile?.bdId ?? '',
                        hostAgencyId: state.myProfile?.hostAgencyId ?? '',
                        vipTag: VipTag(tier: state.vipTier),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(
                    Icons.chevron_right,
                    size: 30,
                    color: Color(0xFF3A3A44),
                  ),
                ),
              ],
            ),
          ),
        ],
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
                  color: const Color(0xFF9A9AA5),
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
                      color: const Color(0xFF9A9AA5),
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
    Gradient gradient,
    String coinLabel,
    VoidCallback onTap,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: 92 * textScale.clamp(1, 1.25),
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: radius,
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              children: [
                Positioned(
                  right: -6,
                  top: 4,
                  bottom: 4,
                  width: 104,
                  child: CustomPaint(painter: _GoldCoinPainter(coinLabel)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 70, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          title,
                          maxLines: 1,
                          style: AppTheme.display(
                            21,
                            color: const Color(0xFFFFD54F),
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value,
                            maxLines: 1,
                            style: AppTheme.body(
                              12.5,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, size: 28, color: const Color(0xFF2B2B36)),
                  Positioned(
                    right: -2,
                    bottom: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF14B8A6),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    16,
                    weight: FontWeight.w600,
                    color: const Color(0xFF2B2B36),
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

class _FestiveBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFC46B),
            Color(0xFFFF8A3D),
            Color(0xFFFF5E3A),
            Color(0xFFF2C14E),
          ],
        ).createShader(rect),
    );
    // Fireworks
    void burst(Offset center, double r, Color color) {
      final paint = Paint()
        ..color = color.withValues(alpha: 0.85)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < 12; i++) {
        final angle = i * math.pi / 6;
        canvas.drawLine(
          center + Offset(math.cos(angle), math.sin(angle)) * r * 0.35,
          center + Offset(math.cos(angle), math.sin(angle)) * r,
          paint,
        );
      }
      canvas.drawCircle(center, 2.5, Paint()..color = Colors.white);
    }

    burst(Offset(size.width * 0.16, size.height * 0.22), 26, Colors.white);
    burst(
      Offset(size.width * 0.62, size.height * 0.16),
      20,
      const Color(0xFFFFE082),
    );
    burst(Offset(size.width * 0.9, size.height * 0.3), 16, Colors.white);
    // Balloons
    void balloon(Offset center, double r, Color color) {
      canvas.drawOval(
        Rect.fromCenter(center: center, width: r * 1.6, height: r * 2),
        Paint()..color = color.withValues(alpha: 0.75),
      );
      final path = Path()
        ..moveTo(center.dx, center.dy + r)
        ..quadraticBezierTo(
          center.dx + 6,
          center.dy + r + 14,
          center.dx - 3,
          center.dy + r + 26,
        );
      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    balloon(
      Offset(size.width * 0.42, size.height * 0.2),
      13,
      const Color(0xFFFF7BAC),
    );
    balloon(
      Offset(size.width * 0.78, size.height * 0.14),
      11,
      const Color(0xFFFFB03A),
    );
    // Confetti
    final confetti = [
      const Color(0xFFE84393),
      const Color(0xFF14B8A6),
      Colors.white,
      const Color(0xFFFFD54F),
    ];
    for (var i = 0; i < 26; i++) {
      final x = (i * 53 % 100) / 100 * size.width;
      final y = (i * 37 % 70) / 100 * size.height;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i * 0.7);
      canvas.drawRect(
        const Rect.fromLTWH(-3, -1.5, 6, 3),
        Paint()..color = confetti[i % confetti.length].withValues(alpha: 0.8),
      );
      canvas.restore();
    }
    // Skyline silhouette
    final skyline = Path()..moveTo(0, size.height);
    final base = size.height;
    final towers = [0.42, 0.62, 0.5, 0.78, 0.56, 0.68, 0.46, 0.6];
    final step = size.width / towers.length;
    for (var i = 0; i < towers.length; i++) {
      final x = i * step;
      final top = base - size.height * 0.34 * towers[i];
      skyline
        ..lineTo(x, top + 10)
        ..quadraticBezierTo(x + step / 2, top - 12, x + step, top + 10);
    }
    skyline
      ..lineTo(size.width, base)
      ..close();
    canvas.drawPath(
      skyline,
      Paint()..color = const Color(0xFFB45309).withValues(alpha: 0.28),
    );
    // Fade into page background
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.62, size.width, size.height * 0.38),
      Paint()
        ..shader =
            const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x00F7F7FA), Color(0xFFF7F7FA)],
            ).createShader(
              Rect.fromLTWH(
                0,
                size.height * 0.62,
                size.width,
                size.height * 0.38,
              ),
            ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoldCoinPainter extends CustomPainter {
  final String label;
  const _GoldCoinPainter(this.label);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.58, size.height * 0.5);
    // Orbit rings
    for (final (rx, ry, tilt) in [(46.0, 15.0, -0.32), (40.0, 12.0, 0.22)]) {
      canvas.save();
      canvas.translate(center.dx, center.dy + 8);
      canvas.rotate(tilt);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..shader =
              const LinearGradient(
                colors: [
                  Color(0xFFFFE082),
                  Color(0xFFD9A514),
                  Color(0xFFFFF3C4),
                ],
              ).createShader(
                Rect.fromCenter(
                  center: Offset.zero,
                  width: rx * 2,
                  height: ry * 2,
                ),
              ),
      );
      canvas.restore();
    }
    // Coin
    final coinRect = Rect.fromCircle(center: center, radius: 27);
    canvas.drawCircle(
      center,
      27,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.4, -0.4),
          colors: [Color(0xFFFFF3C4), Color(0xFFFFC93D), Color(0xFFD9A514)],
        ).createShader(coinRect),
    );
    canvas.drawCircle(
      center,
      21,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFFB8860B).withValues(alpha: 0.8),
    );
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          color: Color(0xFF9A7408),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      center - Offset(textPainter.width / 2, textPainter.height / 2),
    );
  }

  @override
  bool shouldRepaint(_GoldCoinPainter oldDelegate) =>
      oldDelegate.label != label;
}
