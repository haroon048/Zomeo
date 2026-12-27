import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/family_model.dart';
import '../../models/group_member.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../services/phase2_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../profile/user_profile_screen.dart';
import '../rankings/family_ranking_screen.dart';
import '../../widgets/app_popup.dart';

class FamilyScreen extends StatefulWidget {
  const FamilyScreen({super.key});

  @override
  State<FamilyScreen> createState() => _FamilyScreenState();
}

class _FamilyScreenState extends State<FamilyScreen> {
  static const List<List<Color>> _backgrounds = [
    [Color(0xFF4A2F00), Color(0xFFB8860B), Color(0xFF7A1E46)],
    [Color(0xFF1B0B3B), Color(0xFF6B3FA0), Color(0xFF2E5AAC)],
    [Color(0xFF0A2E22), Color(0xFF1F7A5C), Color(0xFFD9A514)],
    [Color(0xFF3D0F24), Color(0xFF9B2C4A), Color(0xFFFF8A3D)],
  ];
  static const List<String> _backgroundNames = [
    'Golden Hall',
    'Royal Night',
    'Emerald Court',
    'Rose Palace',
  ];
  bool _ensured = false;
  bool _busy = false;
  String? _selectedFamilyId;
  String _createKey = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<AppState>();
    final profile = state.myProfile;
    if (!_ensured && profile != null && state.phase2Service.isReady) {
      _ensured = true;
      state.phase2Service
          .ensureDefaultFamily(profile)
          .catchError((Object _) {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text(
          'Family / Clan',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.display(20),
        ),
        actions: [
          IconButton(
            tooltip: 'Family ranking',
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const FamilyRankingScreen()),
            ),
          ),
        ],
      ),
      body: ProBackground(
        child: profile == null
            ? _empty('Sign in to join Sweet Family.')
            : StreamBuilder<List<FamilyModel>>(
                stream: state.phase2Service.familiesStream(),
                builder: (context, familiesSnapshot) {
                  if (familiesSnapshot.hasError) {
                    return _empty(
                      'Family could not load. Please check your internet connection and try again.',
                    );
                  }
                  if (!familiesSnapshot.hasData) {
                    return const ProLoading(label: 'Loading family…');
                  }
                  final families = familiesSnapshot.data!;
                  final wantedId =
                      _selectedFamilyId ??
                      (profile.familyId.isNotEmpty
                          ? profile.familyId
                          : Phase2Service.defaultFamilyId);
                  FamilyModel? family;
                  for (final f in families) {
                    if (f.id == wantedId) family = f;
                  }
                  family ??= families.isEmpty ? null : families.first;
                  if (family == null) {
                    return _empty(
                      'No family yet. Create your family for '
                      '200,000 coins from the button below.',
                    );
                  }
                  final selected = family;
                  return StreamBuilder<List<GroupMember>>(
                    stream: state.phase2Service.familyMembersStream(
                      selected.id,
                    ),
                    builder: (context, memberSnapshot) {
                      if (memberSnapshot.hasError) {
                        return _empty('Family members could not load.');
                      }
                      final members = memberSnapshot.data ?? [];
                      return _content(
                        context,
                        state,
                        profile,
                        selected,
                        members,
                        families,
                      );
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget _empty(String text) {
    return ProEmptyState(
      icon: Icons.shield,
      title: 'Sweet Family',
      subtitle: text,
    );
  }

  Widget _content(
    BuildContext context,
    AppState state,
    UserProfile profile,
    FamilyModel family,
    List<GroupMember> members,
    List<FamilyModel> families,
  ) {
    final me = members.where((member) => member.uid == profile.uid).firstOrNull;
    final joined = me != null;
    final isOwner = family.ownerUid == profile.uid;
    final today = Phase2Service.dateKey(DateTime.now());
    final checkedIn = me?.lastCheckInDate == today;
    final points = members.fold<int>(
      0,
      (sum, member) => sum + member.checkInCount * 100,
    );
    final checkedToday = members
        .where((member) => member.lastCheckInDate == today)
        .length;
    final colors =
        _backgrounds[family.backgroundIndex.abs() % _backgrounds.length];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in families)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f.name),
                    selected: f.id == family.id,
                    onSelected: (_) => setState(() => _selectedFamilyId = f.id),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: GoldButton(
            label: 'Create Family — 200,000 coins',
            ghost: true,
            onPressed: _busy ? null : () => _createFamilySheet(state, profile),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            image: CloudinaryService.isValidAvatarUrl(family.backgroundImageUrl)
                ? DecorationImage(
                    image: NetworkImage(family.backgroundImageUrl),
                    onError: (_, _) {},
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withValues(alpha: 0.42),
                      BlendMode.darken,
                    ),
                  )
                : null,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.deepPurple.withValues(alpha: 0.30),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _familyDp(family, 64),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          family.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(
                            24,
                          ).copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: FamilyPill(name: 'Clan Lv ${family.level}'),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          joined
                              ? 'You are a member'
                              : 'You have not joined yet',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            12.5,
                            weight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stat('${members.length}', 'Members'),
                  const SizedBox(width: 8),
                  _stat(state.formatCompact(points), 'Points'),
                  const SizedBox(width: 8),
                  _stat('$checkedToday', 'Checked in'),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                family.description,
                style: AppTheme.body(
                  12.5,
                  weight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: GoldButton(
                label: checkedIn ? 'Checked in' : 'Daily check-in',
                onPressed: _busy || !joined || checkedIn
                    ? null
                    : () => _run(() async {
                        final done = await state.phase2Service.checkInFamily(
                          profile,
                          family.id,
                        );
                        if (mounted) {
                          _message(
                            done
                                ? 'Clan check-in complete: +100 points'
                                : 'Already checked in today.',
                          );
                        }
                      }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StreamBuilder<bool>(
                stream: state.phase2Service.familySummonedTodayStream(
                  profile.uid,
                  family.id,
                ),
                builder: (context, snapshot) {
                  final summoned = snapshot.data ?? false;
                  return GoldButton(
                    label: summoned ? 'Summon sent' : 'Clan summon',
                    ghost: true,
                    onPressed: _busy || !joined || summoned
                        ? null
                        : () => _run(() async {
                            final sent = await state.phase2Service.summonFamily(
                              profile,
                              members,
                              family,
                            );
                            if (mounted) {
                              _message(
                                sent
                                    ? 'Clan summon sent to members.'
                                    : 'Clan summon already sent today.',
                              );
                            }
                          }),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GoldButton(
                label: 'Family ranking',
                ghost: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FamilyRankingScreen(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: GoldButton(
                label: joined ? 'Leave family' : 'Join family',
                ghost: true,
                onPressed: _busy || (joined && isOwner)
                    ? null
                    : () => _run(() async {
                        if (joined) {
                          await state.phase2Service.leaveFamily(
                            profile,
                            family.id,
                          );
                          if (mounted) _message('Left ${family.name}.');
                        } else {
                          await state.phase2Service.joinFamily(profile, family);
                          if (mounted) _message('Joined ${family.name}.');
                        }
                      }),
              ),
            ),
          ],
        ),
        if (joined && isOwner && family.id != Phase2Service.defaultFamilyId)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _run(() async {
                        await state.phase2Service.disbandFamily(
                          profile,
                          family,
                        );
                        if (mounted) {
                          setState(() => _selectedFamilyId = null);
                          _message('${family.name} has been disbanded.');
                        }
                      }),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Disband family'),
              ),
            ),
          ),
        const ProSectionHeader(
          title: 'Clan page background',
          icon: Icons.wallpaper,
        ),
        if (!isOwner) ...[
          Text(
            'Only the family owner can change the background.',
            style: AppTheme.body(
              12.5,
              weight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
        ],
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _backgroundNames.asMap().entries.map((entry) {
              final selected = family.backgroundIndex == entry.key;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: _busy || !isOwner
                      ? null
                      : () => _run(
                          () => state.phase2Service.updateFamilySettings(
                            familyId: family.id,
                            backgroundIndex: entry.key,
                            announcement: family.announcement,
                            backgroundImageUrl: '',
                          ),
                        ),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 40),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: selected ? AppTheme.brandGradient : null,
                      color: selected ? null : Colors.white,
                      border: Border.all(
                        color: selected ? Colors.transparent : AppTheme.line,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: selected ? AppTheme.cardShadow : null,
                    ),
                    child: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        13,
                        weight: selected ? FontWeight.w800 : FontWeight.w700,
                        color: selected ? Colors.white : AppTheme.muted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (isOwner) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      XFile? picked;
                      try {
                        picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1280,
                          imageQuality: 78,
                        );
                      } catch (error) {
                        if (mounted) {
                          AppPopup.show(
                            context,
                            friendlyErrorText(
                              'Photo picker could not open',
                              error,
                            ),
                          );
                        }
                        return;
                      }
                      if (picked == null) return;
                      final file = picked;
                      await _run(() async {
                        final url = await CloudinaryService().uploadImage(
                          file,
                          'zomeo/family/${profile.uid}',
                        );
                        await state.phase2Service.updateFamilySettings(
                          familyId: family.id,
                          backgroundIndex: family.backgroundIndex,
                          announcement: family.announcement,
                          backgroundImageUrl: url,
                        );
                      });
                    },
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text(
                'Upload clan background photo',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
        if (isOwner) ...[
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _busy
                  ? null
                  : () async {
                      XFile? picked;
                      try {
                        picked = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1024,
                          imageQuality: 82,
                        );
                      } catch (error) {
                        if (mounted) {
                          AppPopup.show(
                            context,
                            friendlyErrorText(
                              'Photo picker could not open',
                              error,
                            ),
                          );
                        }
                        return;
                      }
                      if (picked == null) return;
                      final file = picked;
                      await _run(() async {
                        final url = await CloudinaryService().uploadImage(
                          file,
                          'zomeo/family-dp/${profile.uid}',
                        );
                        await state.phase2Service.updateFamilySettings(
                          familyId: family.id,
                          backgroundIndex: family.backgroundIndex,
                          announcement: family.announcement,
                          avatarUrl: url,
                        );
                        if (mounted) _message('Family DP updated.');
                      });
                    },
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Change Family DP'),
            ),
          ),
        ],
        const SizedBox(height: 16),
        ProCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProIconBadge(icon: Icons.campaign, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Clan announcement',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(15, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      family.announcement,
                      style: AppTheme.body(
                        12.5,
                        weight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (isOwner)
                IconButton(
                  tooltip: 'Edit announcement',
                  icon: const Icon(Icons.edit, color: AppTheme.violet),
                  onPressed: _busy
                      ? null
                      : () => _editAnnouncement(state, family),
                ),
            ],
          ),
        ),
        const ProSectionHeader(title: 'Family members', icon: Icons.people),
        if (members.isEmpty)
          ProCard(
            child: Row(
              children: [
                const ProIconBadge(icon: Icons.person_add_alt, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No members yet. Join to become the first member.',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          ...members.map((member) {
            final user = AppUser(
              id: 0,
              uid: member.uid,
              name: member.nickname,
              level: member.level,
              country: member.country,
              bio: '',
              avatarUrl: member.avatarUrl,
            );
            return ProCard(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  leading: LiveProfileAvatar(
                    uid: member.uid,
                    fallback: user,
                    size: 44,
                    framed: true,
                  ),
                  title: Text(
                    member.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(14, weight: FontWeight.w800),
                  ),
                  subtitle: LiveWalletLevels(
                    uid: member.uid,
                    builder: (context, senderLevel, _, _) => Text(
                      '${member.role}  •  Lv ${senderLevel ?? '--'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  trailing: Container(
                    constraints: const BoxConstraints(maxWidth: 88),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.champagne,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        state.formatNumber(member.checkInCount * 100),
                        maxLines: 1,
                        style: AppTheme.body(
                          12.5,
                          weight: FontWeight.w800,
                          color: AppTheme.darkGold,
                        ),
                      ),
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => UserProfileScreen(
                        userId: 0,
                        profile: UserProfile(
                          uid: member.uid,
                          email: '',
                          nickname: member.nickname,
                          gender: '',
                          country: member.country,
                          level: member.level,
                          bio: '',
                          isAnonymous: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _familyDp(FamilyModel family, double size) {
    if (CloudinaryService.isValidAvatarUrl(family.avatarUrl)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size / 3),
        child: Image.network(
          family.avatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => PremiumFamilyCrest(size: size),
        ),
      );
    }
    return PremiumFamilyCrest(size: size);
  }

  void _createFamilySheet(AppState state, UserProfile profile) {
    if (profile.familyId.isNotEmpty) {
      _message(
        'You are already in a family. Leave it first, then create '
        'your own family.',
      );
      return;
    }
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String dpUrl = '';
    _createKey = '${profile.uid}_${DateTime.now().microsecondsSinceEpoch}';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Create Family', style: AppTheme.display(20)),
              const SizedBox(height: 6),
              Row(
                children: [
                  const CoinIcon(size: 20),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '200,000 coins will be deducted from your balance.',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nameCtrl,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Family name',
                  hintText: '3 to 30 characters, unique name',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLength: 160,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    XFile? picked;
                    try {
                      picked = await ImagePicker().pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 1024,
                        imageQuality: 82,
                      );
                    } catch (error) {
                      if (mounted) {
                        AppPopup.show(
                          context,
                          friendlyErrorText(
                            'Photo picker could not open',
                            error,
                          ),
                        );
                      }
                      return;
                    }
                    if (picked == null) return;
                    try {
                      final url = await CloudinaryService().uploadImage(
                        picked,
                        'zomeo/family-dp/${profile.uid}',
                      );
                      setSheetState(() => dpUrl = url);
                    } catch (error) {
                      if (mounted) {
                        AppPopup.show(
                          context,
                          friendlyErrorText(
                            'Family DP could not upload',
                            error,
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(
                    dpUrl.isEmpty
                        ? 'Choose Family DP from gallery'
                        : 'Family DP selected — tap to change',
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Create for 200,000 coins',
                  onPressed: _busy
                      ? null
                      : () async {
                          final name = nameCtrl.text.trim();
                          final error = Phase2Service.familyNameError(name);
                          if (error != null) {
                            _message(error);
                            return;
                          }
                          Navigator.of(sheetContext).pop();
                          await _run(() async {
                            final familyId = await state.phase2Service
                                .createFamily(
                                  profile: profile,
                                  name: name,
                                  description: descCtrl.text,
                                  avatarUrl: dpUrl,
                                  idempotencyKey: _createKey,
                                );
                            if (mounted) {
                              setState(() => _selectedFamilyId = familyId);
                              _message(
                                '$name family created. '
                                '200,000 coins deducted.',
                              );
                            }
                          });
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      descCtrl.dispose();
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        _message(friendlyErrorText('Family update could not complete', error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _message(String text) {
    AppPopup.show(context, text);
  }

  void _editAnnouncement(AppState state, FamilyModel family) {
    final controller = TextEditingController(text: family.announcement);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          4,
          20,
          MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ProIconBadge(icon: Icons.campaign, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Clan announcement',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(19),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              maxLines: 4,
              maxLength: 240,
              decoration: const InputDecoration(hintText: 'Announcement'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Save announcement',
                onPressed: () async {
                  Navigator.of(sheetContext).pop();
                  await _run(
                    () => state.phase2Service.updateFamilySettings(
                      familyId: family.id,
                      backgroundIndex: family.backgroundIndex,
                      announcement: controller.text,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: AppTheme.display(18).copyWith(color: Colors.white),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                11,
                weight: FontWeight.w600,
                color: Colors.white.withValues(alpha: 0.88),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
