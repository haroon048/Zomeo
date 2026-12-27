import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../models/app_user.dart';
import '../../models/moment_model.dart';
import '../../models/relationship_model.dart';
import '../../models/room_model.dart';
import '../../models/store_item.dart';
import '../../models/user_profile.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../services/profile_stats_service.dart';
import '../../services/relationship_service.dart';
import '../../services/social_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/golden_id_badge.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/vip_decor.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../../widgets/relationship_banner.dart';
import '../messages/chat_screen.dart';
import '../room/gift_sheet.dart';
import '../room/room_screen.dart';
import 'edit_profile_screen.dart';
import 'follows_screen.dart';
import 'medal_gallery_screen.dart';
import 'my_dress_screen.dart';
import 'relationship_tab.dart';
import '../../widgets/app_popup.dart';

class UserProfileScreen extends StatefulWidget {
  final int userId;
  final UserProfile? profile;
  const UserProfileScreen({super.key, required this.userId, this.profile});

  @visibleForTesting
  static UserProfile mergeProfiles(UserProfile? partial, UserProfile? live) =>
      _UserProfileScreenState.mergeProfiles(partial, live);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  int _tab = 0;
  bool _openingRoom = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || profile == null || Firebase.apps.isEmpty) return;
      final appState = context.read<AppState>();
      final myUid = appState.authUid;
      if (myUid == null || myUid == profile!.uid) return;
      // Privacy -> Mysterious Visitor: visit is not recorded.
      if (appState.mysteriousVisitor) return;
      // Best-effort visitor tracking for the Visitors list.
      ProfileStatsService().recordVisit(myUid, profile!.uid).catchError((_) {});
    });
  }

  UserProfile? _liveProfile;
  UserProfile? get profile => _liveProfile ?? widget.profile;

  /// Merge the caller's partial snapshot (seat/chat/members, which
  /// carries the numeric ID) with the live users document. Identity
  /// fields fall back to the snapshot so the profile never shows
  /// "ID 0", but everything a panel can remove — tags, agency/BD/
  /// host codes, VIP/SVIP tiers, family and equipped decor — comes
  /// from the live document exactly. Unioning the snapshot tags (or
  /// picking its codes/tiers when live is empty/zero) made removed
  /// tags keep showing on the profile forever.
  @visibleForTesting
  static UserProfile mergeProfiles(UserProfile? partial, UserProfile? live) {
    if (partial == null) return live!;
    if (live == null) return partial;
    String pick(String a, String b) => a.trim().isNotEmpty ? a : b;
    return UserProfile(
      uid: live.uid,
      email: pick(live.email, partial.email),
      nickname: pick(live.nickname, partial.nickname),
      gender: pick(live.gender, partial.gender),
      country: pick(live.country, partial.country),
      dateOfBirth: pick(live.dateOfBirth, partial.dateOfBirth),
      level: live.level > 1 ? live.level : partial.level,
      bio: pick(live.bio, partial.bio),
      isAnonymous: live.isAnonymous,
      avatarUrl: pick(live.avatarUrl, partial.avatarUrl),
      familyId: live.familyId,
      equippedFrameId: live.equippedFrameId,
      equippedSeatFrameId: live.equippedSeatFrameId,
      equippedMicWaveId: live.equippedMicWaveId,
      equippedVehicleId: live.equippedVehicleId,
      equippedEntryId: live.equippedEntryId,
      avatarPreset: pick(live.avatarPreset, partial.avatarPreset),
      age: live.age > 0 ? live.age : partial.age,
      zomeoId: pick(
        live.zomeoId == '0' ? '' : live.zomeoId,
        partial.zomeoId == '0' ? '' : partial.zomeoId,
      ),
      tags: live.tags,
      agencyId: live.agencyId,
      bdId: live.bdId,
      hostAgencyId: live.hostAgencyId,
      vipTier: live.vipTier,
      svipTier: live.svipTier,
      goldenId: live.goldenId,
      profileComplete: live.profileComplete || partial.profileComplete,
      settings: live.settings,
    );
  }

  Future<void> _openRoom(AppState state, AppUser user) async {
    final target = profile;
    if (target == null || _openingRoom) return;
    setState(() => _openingRoom = true);
    final navigator = Navigator.of(context);
    // Ayome-style entering transition: Diamond stage overlay while the
    // personal room is created/opened, held briefly so it reads as a
    // deliberate transition instead of a flicker.
    var overlayOpen = true;
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, _, _) => _EnteringRoomOverlay(user: user),
      transitionBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
    try {
      final results = await Future.wait<Object?>([
        state.roomButtonTarget(target),
        Future<void>.delayed(const Duration(milliseconds: 750)),
      ]);
      final room = results.first as RoomModel?;
      if (!mounted) return;
      overlayOpen = false;
      navigator.pop(); // entering overlay
      if (room == null) {
        AppPopup.show(
          context,
          'A personal room has not been created for ${user.name} yet.',
        );
        return;
      }
      if (room.locked && room.hostUid != state.authUid) {
        AppPopup.show(
          context,
          'This room is locked; you need an invite from the host.',
        );
        return;
      }
      state.enterRoomModel(room);
      if (state.currentRoom?.id == room.id) {
        navigator.push(
          PageRouteBuilder<void>(
            transitionDuration: const Duration(milliseconds: 380),
            pageBuilder: (_, _, _) => const RoomScreen(),
            transitionsBuilder: (_, animation, _, child) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.97, end: 1).animate(animation),
                child: child,
              ),
            ),
          ),
        );
      } else {
        AppPopup.show(
          context,
          state.backendError ?? 'Could not open the room.',
        );
      }
    } catch (_) {
      if (overlayOpen && mounted) navigator.pop();
      if (mounted) {
        AppPopup.show(context, 'Could not open the room.');
      }
    } finally {
      if (mounted) setState(() => _openingRoom = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // Live profile: callers may pass a partial snapshot (room seat,
    // chat, search). Streaming the users document guarantees the DP,
    // frame and VIP/SVIP tiers shown here are the real current ones.
    final uid = profile?.uid ?? '';
    if (uid.isNotEmpty && Firebase.apps.isNotEmpty) {
      return StreamBuilder<UserProfile?>(
        stream: RelationshipService().profileStream(uid),
        builder: (context, snapshot) => _buildWith(
          state,
          snapshot.data == null
              ? profile
              : mergeProfiles(widget.profile, snapshot.data),
        ),
      );
    }
    return _buildWith(state, profile);
  }

  Widget _buildWith(AppState state, UserProfile? liveProfile) {
    _liveProfile = liveProfile;
    final user = profile == null
        ? state.userById(widget.userId)
        : AppUser(
            // Real numeric Mini Voice Party ID first; callers pass userId 0
            // from chat/members, which showed as "ID 0".
            id: int.tryParse(profile!.zomeoId) ?? widget.userId,
            uid: profile!.uid,
            name: profile!.nickname,
            level: profile!.level,
            country: profile!.country,
            bio: profile!.bio,
            avatarUrl: profile!.avatarUrl,
            avatarPreset: profile!.avatarPreset,
            equippedFrameId: profile!.equippedFrameId,
            equippedSeatFrameId: profile!.equippedSeatFrameId,
            vipTier: profile!.vipTier,
            svipTier: profile!.svipTier,
            goldenId: profile!.goldenId,
            zomeoId: profile!.zomeoId,
          );
    final isOwn = profile != null && profile!.uid == state.authUid;
    final following = profile == null
        ? state.following.contains(widget.userId)
        : state.followingUids.contains(profile!.uid);
    final topInset = MediaQuery.viewPaddingOf(context).top;
    // Never show ID 0: real numeric ID, else a dash until it loads.
    final displayId = user.zomeoId.isNotEmpty && user.zomeoId != '0'
        ? user.zomeoId
        : (user.id > 0 ? '${user.id}' : '—');

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cover(context, state, user, isOwn, topInset),
              Padding(
                // Name chip sits lower so the whole frame behind the
                // DP (crown, wings and bottom banner) stays clear
                // above it instead of being covered by the chip.
                padding: const EdgeInsets.fromLTRB(16, 26, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GlowingGoldCard(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      topRadius: 20,
                      bottomRadius: 20,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: DecoratedName(name: user.name, size: 23),
                              ),
                              const SizedBox(width: 7),
                              if (profile != null && profile!.gender.isNotEmpty)
                                Container(
                                  width: 22,
                                  height: 22,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color:
                                        profile!.gender.toLowerCase() ==
                                            'female'
                                        ? AppTheme.pink
                                        : AppTheme.linkBlue,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    profile!.gender.toLowerCase() == 'female'
                                        ? Icons.female
                                        : Icons.male,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              const SizedBox(width: 6),
                              FlagChip(country: user.country),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              // Golden ID chip in the ID row itself for
                              // every user; no separate chip above.
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: RoyalIdBadge(
                                    id: displayId,
                                    width: 196,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () async {
                                  await Clipboard.setData(
                                    ClipboardData(text: displayId),
                                  );
                                  if (context.mounted) {
                                    AppPopup.show(context, 'ID copied');
                                  }
                                },
                                customBorder: const CircleBorder(),
                                child: const Padding(
                                  padding: EdgeInsets.all(5),
                                  child: Icon(
                                    Icons.copy,
                                    size: 16,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              if ((isOwn
                                      ? state.svipTier
                                      : (profile?.svipTier ?? 0)) >=
                                  1)
                                SvipTag(
                                  tier: isOwn
                                      ? state.svipTier
                                      : (profile?.svipTier ?? 0),
                                ),
                              if ((isOwn ? state.vipTier : user.vipTier) >= 1)
                                VipTag(
                                  tier: isOwn ? state.vipTier : user.vipTier,
                                ),
                              const Spacer(),
                              const Icon(
                                Icons.cake_outlined,
                                size: 18,
                                color: AppTheme.gold2,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  profile?.birthdayLabel ?? 'Birthday not set',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    13,
                                    weight: FontWeight.w700,
                                    color: AppTheme.gold2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (user.bio.trim().isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              user.bio,
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w500,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                          if (profile != null) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (profile!.gender.trim().isNotEmpty)
                                  _identityChip(
                                    profile!.gender.toLowerCase() == 'female'
                                        ? Icons.female
                                        : profile!.gender.toLowerCase() ==
                                              'male'
                                        ? Icons.male
                                        : Icons.person_outline,
                                    profile!.gender.trim(),
                                  ),
                                _identityChip(
                                  Icons.public_outlined,
                                  profile!.countryLabel,
                                ),
                                _identityChip(
                                  Icons.cake_outlined,
                                  profile!.birthDate == null
                                      ? 'Birthday not set'
                                      : '${profile!.birthdayLabel} • ${profile!.ageYears} years',
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 10),
                          LiveWalletLevels(
                            uid: profile?.uid ?? '',
                            builder:
                                (
                                  context,
                                  senderLevel,
                                  receiverLevel,
                                  wallet,
                                ) => ProfileTags(
                                  level: senderLevel ?? 0,
                                  charm: receiverLevel ?? 0,
                                  levelsReady:
                                      senderLevel != null &&
                                      receiverLevel != null,
                                  vipTier: isOwn ? state.vipTier : user.vipTier,
                                  svipTier: isOwn
                                      ? state.svipTier
                                      : (profile?.svipTier ?? 0),
                                  familyName:
                                      profile?.familyId == 'sweet-family'
                                      ? 'Sweet Family'
                                      : '',
                                  tags: profile?.tags ?? const [],
                                  earnedMedals:
                                      senderLevel == null ||
                                          receiverLevel == null
                                      ? const []
                                      : isOwn
                                      ? state.earnedMedals
                                      : state.earnedMedalsForWallet(
                                          wallet,
                                          familyJoined:
                                              (profile?.familyId ?? '')
                                                  .isNotEmpty,
                                        ),
                                  agencyId: profile?.agencyId ?? '',
                                  bdId: profile?.bdId ?? '',
                                  hostAgencyId: profile?.hostAgencyId ?? '',
                                  vipTag: VipTag(
                                    tier: isOwn ? state.vipTier : user.vipTier,
                                  ),
                                  showTierTag: false,
                                ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _statsCard(state, user, isOwn),
                    if (profile != null) _cpBanner(),
                    if (profile != null) ...[
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (!isOwn)
                            Expanded(
                              child: GoldButton(
                                label: following ? 'Following' : 'Follow',
                                ghost: following,
                                onPressed: () async {
                                  try {
                                    await state.toggleFollowUid(profile!.uid);
                                    if (context.mounted) {
                                      AppPopup.show(
                                        context,
                                        following
                                            ? 'Unfollowed'
                                            : 'Following ${user.name}',
                                      );
                                    }
                                  } catch (_) {
                                    if (context.mounted) {
                                      AppPopup.show(
                                        context,
                                        'Follow update failed.',
                                      );
                                    }
                                  }
                                },
                              ),
                            ),
                          if (!isOwn) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: GoldButton(
                                label: 'Message',
                                ghost: true,
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ChatScreen(profile: profile!),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (!isOwn) const SizedBox(width: 10),
                          Expanded(
                            child: GoldButton(
                              label: 'Gift',
                              ghost: true,
                              onPressed: () => showModalBottomSheet<void>(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => GiftSheet(
                                  targetUid: profile!.uid,
                                  targetName: profile!.nickname,
                                  targetAvatarUrl: profile!.avatarUrl,
                                  targetAvatarPreset: profile!.avatarPreset,
                                  personal: true,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _tabs(state, user, isOwn),
            ],
          ),
        ),
      ),
    );
  }

  Widget _identityChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.card.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.gold2),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTheme.body(
              12.5,
              weight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cpBanner() {
    final owner = profile!;
    if (Firebase.apps.isEmpty) return const SizedBox.shrink();
    final service = RelationshipService();
    return StreamBuilder<List<RelationshipRecord>>(
      stream: service.relationshipsStream(owner.uid),
      builder: (context, snapshot) {
        RelationshipRecord? cp;
        for (final record in snapshot.data ?? const <RelationshipRecord>[]) {
          if (record.type == RelationshipType.cp && record.isActive)
            cp = record;
        }
        if (cp == null) return const SizedBox.shrink();
        final partnerUid = cp.partnerFor(owner.uid);
        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: StreamBuilder<UserProfile?>(
            stream: service.profileStream(partnerUid),
            builder: (context, partnerSnapshot) => RelationshipBanner(
              type: RelationshipType.cp,
              owner: owner,
              partner: partnerSnapshot.data,
              days: cp!.daysAt(DateTime.now()),
              active: true,
              profileBanner: true,
            ),
          ),
        );
      },
    );
  }

  Widget _cover(
    BuildContext context,
    AppState state,
    AppUser user,
    bool isOwn,
    double topInset,
  ) {
    return SizedBox(
      height: topInset + 300,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: user.avatarUrl.isNotEmpty
                ? Image.network(
                    user.avatarUrl.replaceFirst(
                      '/upload/',
                      '/upload/w_720,h_720,c_fill,f_auto,q_auto/',
                    ),
                    fit: BoxFit.cover,
                    cacheWidth: 720,
                    errorBuilder: (_, _, _) => _coverFallback(user),
                  )
                : _coverFallback(user),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.18),
                    Colors.transparent,
                    Colors.transparent,
                    AppTheme.bg,
                  ],
                  stops: const [0, 0.3, 0.72, 1],
                ),
              ),
            ),
          ),
          Positioned(
            top: topInset + 10,
            left: 10,
            child: _circleButton(
              Icons.arrow_back_ios_new,
              () => Navigator.of(context).pop(),
            ),
          ),
          Positioned(
            top: topInset + 10,
            right: 14,
            child: _circleButton(
              isOwn ? Icons.edit_outlined : Icons.more_horiz,
              isOwn
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    )
                  : () => _menu(context, state, user),
            ),
          ),
          Positioned(
            right: 0,
            top: topInset + 118,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: profile == null ? null : () => _openRoom(state, user),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(999),
                ),
                child: Ink(
                  padding: const EdgeInsets.fromLTRB(12, 9, 16, 9),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
                    ),
                    borderRadius: BorderRadius.horizontal(
                      left: Radius.circular(999),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_openingRoom)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      else
                        const Icon(
                          Icons.home_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      const SizedBox(width: 5),
                      Text(
                        'Room',
                        style: AppTheme.body(
                          15,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // No white ring container: it drew a circle OVER the
          // frame art and cut the wings/banner visually. The
          // framed avatar reserves its own box, whole frame shows.
          Positioned(
            left: 10,
            bottom: 14,
            child: AvatarWidget(
              user: user,
              size: 104,
              framed: true,
              profileMode: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _coverFallback(AppUser user) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.festiveGradient),
      child: Center(
        child: Text(
          user.initials,
          style: AppTheme.display(
            72,
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ),
      ),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.black.withValues(alpha: 0.38),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, size: 20, color: Colors.white),
        ),
      ),
    );
  }

  Widget _statsCard(AppState state, AppUser user, bool isOwn) {
    Widget cell(String value, String label) => Expanded(
      child: InkWell(
        onTap: profile == null
            ? null
            : () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => ProfileStatsScreen(
                    initialTab: label,
                    uid: profile!.uid,
                    ownerName: profile!.nickname,
                  ),
                ),
              ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value, style: AppTheme.display(20)),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

    final followCell = profile == null
        ? cell('0', 'Follow')
        : StreamBuilder<int>(
            stream: Firebase.apps.isEmpty
                ? null
                : SocialService().followingCountStream(profile!.uid),
            builder: (_, snapshot) => cell(
              snapshot.hasError ? '—' : '${snapshot.data ?? 0}',
              'Follow',
            ),
          );
    final fansCell = profile == null
        ? cell('0', 'Fans')
        : StreamBuilder<int>(
            stream: Firebase.apps.isEmpty
                ? null
                : SocialService().followersCountStream(profile!.uid),
            builder: (_, snapshot) =>
                cell(snapshot.hasError ? '—' : '${snapshot.data ?? 0}', 'Fans'),
          );
    final walletCells = profile == null
        ? [cell('0', 'Sent'), cell('0', 'Received')]
        : [
            StreamBuilder<WalletModel?>(
              stream: Firebase.apps.isEmpty
                  ? null
                  : state.economyService.walletStream(profile!.uid),
              builder: (_, snapshot) => cell(
                snapshot.hasError
                    ? '—'
                    : state.formatCompact(
                        isOwn
                            ? state.effectiveTotalGiftSent
                            : snapshot.data?.totalGiftSent ?? 0,
                      ),
                'Sent',
              ),
            ),
            StreamBuilder<WalletModel?>(
              stream: Firebase.apps.isEmpty
                  ? null
                  : state.economyService.walletStream(profile!.uid),
              builder: (_, snapshot) => cell(
                snapshot.hasError
                    ? '—'
                    : state.formatCompact(
                        isOwn
                            ? state.effectiveTotalGiftReceived
                            : snapshot.data?.totalGiftReceived ?? 0,
                      ),
                'Received',
              ),
            ),
          ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF3D1016), Color(0xFF2B0B10)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppTheme.gold.withValues(alpha: 0.55),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [followCell, fansCell, walletCells[0], walletCells[1]],
      ),
    );
  }

  Widget _tabs(AppState state, AppUser user, bool isOwn) {
    final postsStream = profile == null || Firebase.apps.isEmpty
        ? null
        : state.phase2Service.momentsStream();
    return StreamBuilder<List<MomentModel>>(
      stream: postsStream,
      builder: (context, snapshot) {
        final posts = (snapshot.data ?? const <MomentModel>[])
            .where((m) => m.authorUid == profile?.uid)
            .toList();
        final labels = [
          'Posts(${posts.length})',
          'Dress',
          'Medal gallery',
          'Relationship',
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    InkWell(
                      onTap: () => setState(() => _tab = i),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(2, 6, 26, 10),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              labels[i],
                              style: AppTheme.body(
                                17,
                                weight: _tab == i
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                                color: _tab == i
                                    ? AppTheme.gold2
                                    : AppTheme.muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              width: 34,
                              height: 4,
                              decoration: BoxDecoration(
                                color: _tab == i
                                    ? AppTheme.gold2
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Divider(height: 1, color: AppTheme.gold.withValues(alpha: 0.35)),
            Container(
              color: Colors.transparent,
              constraints: const BoxConstraints(minHeight: 220),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              child: switch (_tab) {
                0 => _postsTab(
                  posts,
                  snapshot.connectionState,
                  snapshot.hasError,
                ),
                1 => _dressTab(context, isOwn, user),
                2 => _medalTab(context, user, isOwn),
                _ =>
                  profile == null
                      ? _emptyTab('Relationship is not available.')
                      : RelationshipTab(profile: profile!),
              },
            ),
          ],
        );
      },
    );
  }

  Widget _emptyTab(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: AppTheme.body(
          14,
          weight: FontWeight.w600,
          color: AppTheme.muted,
        ),
      ),
    );
  }

  Widget _postsTab(
    List<MomentModel> posts,
    ConnectionState connection,
    bool hasError,
  ) {
    if (profile == null) return _emptyTab('No posts yet.');
    if (connection == ConnectionState.waiting && posts.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (hasError && posts.isEmpty) {
      return _emptyTab('Posts could not load. Check internet and try again.');
    }
    if (posts.isEmpty) return _emptyTab('No posts yet.');
    return Column(
      children: [
        for (final post in posts)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (post.text.trim().isNotEmpty)
                  Text(
                    post.text,
                    style: AppTheme.body(14.5, weight: FontWeight.w600),
                  ),
                if (post.imageUrl.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      post.imageUrl,
                      fit: BoxFit.cover,
                      cacheWidth: 480,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _dressTab(BuildContext context, bool isOwn, AppUser user) {
    final p = profile;
    // Active CP: the supplied CP matching frame belongs in Dress
    // too, as a real image card (Haroon, 26 Dec), and it appears
    // / disappears live with accept/remove through this stream.
    if (p != null && p.uid.isNotEmpty && Firebase.apps.isNotEmpty) {
      return StreamBuilder<List<RelationshipRecord>>(
        stream: RelationshipService().relationshipsStream(p.uid),
        builder: (context, snapshot) {
          final hasCp = (snapshot.data ?? const <RelationshipRecord>[]).any(
            (record) => record.type == RelationshipType.cp && record.isActive,
          );
          return _dressCards(context, isOwn, user, hasCp: hasCp);
        },
      );
    }
    return _dressCards(context, isOwn, user, hasCp: false);
  }

  Widget _dressCards(
    BuildContext context,
    bool isOwn,
    AppUser user, {
    required bool hasCp,
  }) {
    final p = profile;
    final cards = <Widget>[
      _dressCard(
        label: 'Frame',
        name: _frameName(user),
        preview: _framePreview(user),
      ),
      if (hasCp)
        _dressCard(
          label: 'CP frame',
          name: 'CP matching frame',
          preview: AvatarWidget(
            user: user,
            size: 68,
            framed: true,
            profileMode: true,
            frameId: 'cp-matching-frame',
          ),
        ),
      _dressCard(
        label: 'Seat frame',
        name: _itemName(p?.equippedSeatFrameId ?? ''),
        preview: _seatPreview(user, p?.equippedSeatFrameId ?? ''),
      ),
      _dressCard(
        label: 'Mic wave',
        name: _itemName(p?.equippedMicWaveId ?? ''),
        preview: _itemPreview(
          user,
          p?.equippedMicWaveId ?? '',
          'Mic Wave',
          Icons.graphic_eq_rounded,
        ),
      ),
      _dressCard(
        label: 'Vehicle',
        name: _itemName(p?.equippedVehicleId ?? ''),
        preview: _itemPreview(
          user,
          p?.equippedVehicleId ?? '',
          'Car',
          Icons.directions_car_rounded,
        ),
      ),
      _dressCard(
        label: 'Entry',
        name: _itemName(p?.equippedEntryId ?? ''),
        preview: _itemPreview(
          user,
          p?.equippedEntryId ?? '',
          'Entry',
          Icons.celebration_rounded,
        ),
      ),
      _dressCard(
        label: 'Tags',
        name: (p?.tags.isNotEmpty ?? false)
            ? p!.tags.join(', ')
            : 'Not equipped',
        preview: _tagsPreview(p?.tags ?? const []),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 300 ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final card in cards) SizedBox(width: width, child: card),
              ],
            );
          },
        ),
        if (isOwn) ...[
          const SizedBox(height: 12),
          GoldButton(
            label: 'Open My dress',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const MyDressScreen())),
          ),
        ],
      ],
    );
  }

  Widget _dressCard({
    required String label,
    required String name,
    required Widget preview,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: AppTheme.card.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          SizedBox(
            height: 116,
            child: Center(
              child: FittedBox(fit: BoxFit.scaleDown, child: preview),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(
              12,
              weight: FontWeight.w700,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            name,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(13.5, weight: FontWeight.w800),
          ),
        ],
      ),
    );
  }

  String _itemName(String id) {
    if (id.isEmpty) return 'Not equipped';
    return EconomyCatalog.storeItemById(id)?.name ??
        id
            .split('-')
            .where((part) => part.isNotEmpty)
            .map(
              (part) =>
                  '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
            )
            .join(' ');
  }

  String _frameName(AppUser user) {
    if (user.equippedFrameId.isNotEmpty) {
      return _itemName(user.equippedFrameId);
    }
    if (user.svipTier > 0) return 'SVIP ${user.svipTier} frame';
    if (user.vipTier > 0) return 'VIP ${user.vipTier} frame';
    return 'Not equipped';
  }

  Widget _emptyPreview(IconData icon) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 62,
          height: 62,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.bg.withValues(alpha: 0.55),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.35)),
          ),
          child: Icon(
            icon,
            size: 28,
            color: AppTheme.muted.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Not equipped',
          style: AppTheme.body(
            12,
            weight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
      ],
    );
  }

  Widget _framePreview(AppUser user) {
    if (user.equippedFrameId.isEmpty &&
        user.vipTier <= 0 &&
        user.svipTier <= 0) {
      return _emptyPreview(Icons.crop_square_rounded);
    }
    return AvatarWidget(
      user: user,
      size: 68,
      framed: true,
      profileMode: true,
      frameId: user.equippedFrameId,
    );
  }

  Widget _seatPreview(AppUser user, String id) {
    if (id.isEmpty) return _emptyPreview(Icons.event_seat_rounded);
    if (AnimatedDecorationFrame.isSuppliedFrame(id)) {
      return AvatarWidget(
        user: user,
        size: 72,
        framed: true,
        seatMode: true,
        frameId: id,
      );
    }
    return _itemPreview(user, id, 'Seat Frame', Icons.event_seat_rounded);
  }

  Widget _itemPreview(
    AppUser user,
    String id,
    String category,
    IconData emptyIcon,
  ) {
    if (id.isEmpty) return _emptyPreview(emptyIcon);
    final item =
        EconomyCatalog.storeItemById(id) ??
        StoreItem(
          id: id,
          name: _itemName(id),
          price: 0,
          category: category,
          icon: emptyIcon,
          colors: const [AppTheme.gold, AppTheme.gold2],
        );
    return DecorationPreview(
      item: item,
      sampleAvatar: AvatarWidget(user: user, size: 46),
    );
  }

  Widget _tagsPreview(List<String> tags) {
    if (tags.isEmpty) return _emptyPreview(Icons.local_offer_rounded);
    return SizedBox(
      width: 150,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final tag in tags.take(4)) RoleTagPill(label: tag, height: 30),
        ],
      ),
    );
  }

  Widget _medalTab(BuildContext context, AppUser user, bool isOwn) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.card.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.military_tech_outlined,
                size: 34,
                color: AppTheme.gold,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isOwn
                      ? 'Your medals are earned from your real activity.'
                      : 'The medals of ${user.name} are earned from their activity.',
                  style: AppTheme.body(14, weight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        if (isOwn) ...[
          const SizedBox(height: 12),
          GoldButton(
            label: 'Open Medal gallery',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MedalGalleryScreen()),
            ),
          ),
        ],
      ],
    );
  }

  void _menu(BuildContext context, AppState state, AppUser user) {
    final me = state.myProfile;
    final target = profile;
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag, color: AppTheme.err),
              title: const Text(
                'Report',
                style: TextStyle(color: AppTheme.err),
              ),
              onTap: () async {
                Navigator.of(context).pop();
                if (me == null || target == null) {
                  AppPopup.show(context, 'Open a real user profile to report.');
                  return;
                }
                try {
                  await state.phase2Service.report(
                    reporter: me,
                    targetType: 'user',
                    targetUid: target.uid,
                    targetId: target.uid,
                    reason: 'Inappropriate behavior',
                  );
                  if (context.mounted) {
                    AppPopup.show(
                      context,
                      'Report sent. Thanks for keeping Mini Voice Party safe.',
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    AppPopup.show(
                      context,
                      friendlyErrorText('Report could not send', error),
                    );
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield, color: AppTheme.err),
              title: const Text('Block', style: TextStyle(color: AppTheme.err)),
              onTap: () async {
                Navigator.of(context).pop();
                if (me == null || target == null) {
                  AppPopup.show(context, 'Open a real user profile to block.');
                  return;
                }
                try {
                  await state.phase2Service.blockUser(me, target);
                  if (context.mounted) {
                    AppPopup.show(context, '${user.name} blocked');
                    Navigator.of(context).pop();
                  }
                } catch (_) {
                  if (context.mounted) {
                    AppPopup.show(context, 'Block failed.');
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EnteringRoomOverlay extends StatefulWidget {
  final AppUser user;
  const _EnteringRoomOverlay({required this.user});

  @override
  State<_EnteringRoomOverlay> createState() => _EnteringRoomOverlayState();
}

class _EnteringRoomOverlayState extends State<_EnteringRoomOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2B0B10), Color(0xFF7A0E18), Color(0xFF180307)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedBuilder(
                animation: _ctrl,
                builder: (_, child) {
                  final t = _ctrl.value;
                  return Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Color.lerp(
                          const Color(0xFFE8B923),
                          const Color(0xFFFFD54F),
                          t,
                        )!,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFB4001E,
                          ).withValues(alpha: 0.45 + t * 0.35),
                          blurRadius: 24 + t * 16,
                          spreadRadius: 2 + t * 3,
                        ),
                      ],
                    ),
                    child: child,
                  );
                },
                child: AvatarWidget(user: widget.user, size: 92, framed: true),
              ),
              const SizedBox(height: 20),
              Text(
                'Entering room...',
                style: AppTheme.display(21, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                widget.user.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  14,
                  weight: FontWeight.w700,
                  color: const Color(0xFFFFE082),
                ),
              ),
              const SizedBox(height: 18),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  color: Color(0xFFE8B923),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
