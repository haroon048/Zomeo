import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../services/cloudinary_service.dart';
import '../../providers/app_state.dart';
import '../../data/economy_catalog.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../agency/agency_screen.dart';
import '../admin/admin_panel_screen.dart';
import '../../data/avatar_presets.dart';
import '../community/community_screen.dart';
import '../moments/moments_screen.dart';
import '../tasks/tasks_screen.dart';
import '../wallet/wallet_screen.dart';
import '../vip/vip_screen.dart';
import '../level/level_screen.dart';
import '../host/host_center_screen.dart';
import '../settings/settings_screen.dart';
import '../settings/help_screen.dart';
import '../store/store_screen.dart';
import '../family/family_screen.dart';
import 'follows_screen.dart';
import 'medal_gallery_screen.dart';
import 'my_dress_screen.dart';
import 'upload_room_theme_screen.dart';

class MeScreen extends StatelessWidget {
  const MeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 42, 16, 14),
              decoration: const BoxDecoration(
                gradient: AppTheme.festiveGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -30,
                    right: 30,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -40,
                    right: -10,
                    child: Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: state.avatarUploading
                                ? null
                                : () => _photoSheet(context, state),
                            customBorder: const CircleBorder(),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors:
                                          EconomyCatalog.storeItemById(
                                            me.equippedFrameId,
                                          )?.colors ??
                                          [Colors.white, Colors.white],
                                    ),
                                  ),
                                  child: AvatarWidget(
                                    user: me,
                                    size: 64,
                                    ring: true,
                                  ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: state.avatarUploading
                                        ? const Padding(
                                            padding: EdgeInsets.all(5),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    children: [
                                      Text(
                                        me.name,
                                        style: AppTheme.display(
                                          20,
                                        ).copyWith(color: Colors.white),
                                      ),
                                      const SizedBox(width: 6),
                                      _levelPill('5', AppTheme.ok),
                                      const SizedBox(width: 4),
                                      _levelPill('6', AppTheme.gold),
                                      const SizedBox(width: 4),
                                      _levelPill('SVIP 1', AppTheme.pink),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 4),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.2,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.family_restroom,
                                              size: 12,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Sweet Family',
                                              style: AppTheme.body(
                                                11,
                                                weight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'ID ${me.id}',
                                        style: AppTheme.body(
                                          12,
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () async {
                                          await Clipboard.setData(
                                            ClipboardData(text: '${me.id}'),
                                          );
                                          if (context.mounted)
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              const SnackBar(
                                                content: Text('ID copied'),
                                              ),
                                            );
                                        },
                                        child: Icon(
                                          Icons.copy,
                                          size: 14,
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GoldButton(
                            label: 'Edit',
                            small: true,
                            ghost: true,
                            onPressed: () => _edit(context, state),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _headerStat(
                              context,
                              state,
                              state.followCount,
                              'Follow',
                              'Following',
                            ),
                            _headerStat(
                              context,
                              state,
                              state.fansCount,
                              'Fans',
                              'Followers',
                            ),
                            _headerStat(
                              context,
                              state,
                              state.friendsCount,
                              'Friends',
                              'Following',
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
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _balanceCard(
                          context,
                          'Balance',
                          '${state.formatNumber(state.coins)} coins >',
                          AppTheme.balanceGradient,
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
                          () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const VipScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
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
                      MaterialPageRoute(builder: (_) => const StoreScreen()),
                    ),
                  ),
                  _menuRow(
                    context,
                    Icons.checkroom,
                    AppTheme.purple,
                    'My dress',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MyDressScreen()),
                    ),
                  ),
                  _menuRow(
                    context,
                    Icons.family_restroom,
                    AppTheme.ok,
                    'Family',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const FamilyScreen()),
                    ),
                  ),
                  _menuRow(
                    context,
                    Icons.star,
                    AppTheme.gold,
                    'Level',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LevelScreen()),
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
                          size: 18,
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
                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MyDressScreen()),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: AppTheme.headerGradient,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: 10),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeInOut,
                            builder: (_, value, child) => Transform.translate(
                              offset: Offset(value, 0),
                              child: child,
                            ),
                            child: const Icon(
                              Icons.directions_car,
                              size: 42,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Animated vehicle',
                                  style: AppTheme.display(
                                    16,
                                  ).copyWith(color: Colors.white),
                                ),
                                Text(
                                  EconomyCatalog.storeItemById(
                                        me.equippedVehicleId,
                                      )?.name ??
                                      'Equip a vehicle from My dress',
                                  style: AppTheme.body(12, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.white),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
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
                      MaterialPageRoute(builder: (_) => const MomentsScreen()),
                    ),
                  ),
                  _menuRow(
                    context,
                    Icons.task_alt,
                    AppTheme.ok,
                    'Tasks and check-in',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TasksScreen()),
                    ),
                  ),
                  _menuRow(
                    context,
                    Icons.groups,
                    AppTheme.linkBlue,
                    'Agency',
                    () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AgencyScreen()),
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
                  if (state.isSuspended)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        state.suspensionMessage,
                        style: AppTheme.body(13, color: AppTheme.err),
                      ),
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _photoSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose profile photo'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickPhoto(context, state);
              },
            ),
            if (state.me.avatarUrl.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Remove profile photo'),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  try {
                    await state.removeProfilePhoto();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Profile photo removed')),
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
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo picker could not open.')),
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
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    snapshot.data!,
                    width: 220,
                    height: 220,
                    fit: BoxFit.cover,
                  ),
                )
              : const SizedBox(
                  width: 220,
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                ),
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
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Choose avatar preset', style: AppTheme.display(17)),
              const SizedBox(height: 6),
              Text(
                'Tap your profile photo to upload a picture, or choose a preset below.',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 12,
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
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: AvatarPresets.gradients[i],
                          ),
                          border: Border.all(
                            color: state.me.avatarPreset == AvatarPresets.ids[i]
                                ? AppTheme.gold
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: Icon(
                          AvatarPresets.icons[i],
                          color: Colors.white,
                        ),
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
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
          state.setFollowsTab(tab);
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const FollowsScreen()));
        },
        child: Column(
          children: [
            Text('$value', style: AppTheme.display(17)),
            Text(label, style: AppTheme.body(11, color: AppTheme.muted)),
          ],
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
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Column(
              children: [
                Text('$value', style: AppTheme.display(17)),
                Text(label, style: AppTheme.body(11, color: AppTheme.muted)),
              ],
            ),
            Positioned(
              top: -8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppTheme.err,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '+$badge',
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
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
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 86,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Stack(
          children: [
            Positioned(
              top: -22,
              right: -12,
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.5),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            Positioned(
              top: -12,
              right: 4,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.display(17).copyWith(
                      color: const Color(0xFFFFD54F),
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: AppTheme.display(19).copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: const BoxDecoration(
          color: AppTheme.card,
          border: Border(bottom: BorderSide(color: Color(0xFFF1F2F5))),
        ),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              child: Icon(icon, color: const Color(0xFF159A8C), size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: AppTheme.body(14, weight: FontWeight.w600),
              ),
            ),
            trailing ??
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppTheme.muted,
                ),
          ],
        ),
      ),
    );
  }

  void _edit(BuildContext context, AppState state) {
    final nameCtrl = TextEditingController(text: state.me.name);
    final bioCtrl = TextEditingController(text: state.me.bio);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 16,
          right: 16,
          top: 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit profile', style: AppTheme.display(16)),
            const SizedBox(height: 12),
            Text('Nickname', style: AppTheme.body(12, color: AppTheme.muted)),
            TextField(
              controller: nameCtrl,
              maxLength: 16,
              decoration: const InputDecoration(counterText: ''),
            ),
            const SizedBox(height: 12),
            Text('Bio', style: AppTheme.body(12, color: AppTheme.muted)),
            TextField(controller: bioCtrl, maxLength: 80, maxLines: 3),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Save',
                onPressed: () {
                  if (nameCtrl.text.trim().length < 2) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Nickname needs at least 2 characters.'),
                      ),
                    );
                    return;
                  }
                  state.updateProfile(nameCtrl.text.trim(), bioCtrl.text);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Profile updated')),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}
