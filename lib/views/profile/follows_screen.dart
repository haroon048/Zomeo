import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/user_profile.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../services/profile_stats_service.dart';
import '../../services/social_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/golden_id_badge.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import 'user_profile_screen.dart';
import '../../widgets/app_popup.dart';

/// Ayome-style profile stats list. Tapping Follow / Fans / Friends /
/// Visitors on Me, or Follow / Fans / Sent / Received on a profile detail,
/// opens this screen on the matching tab. Sent/Received rows are aggregated
/// from real gift transactions; Follow/Followed buttons are real.
class ProfileStatsScreen extends StatefulWidget {
  final String initialTab;
  final String? uid;
  final String? ownerName;

  const ProfileStatsScreen({
    super.key,
    this.initialTab = 'Follow',
    this.uid,
    this.ownerName,
  });

  static const tabs = [
    'Follow',
    'Fans',
    'Friends',
    'Visitors',
    'Sent',
    'Received',
  ];

  @override
  State<ProfileStatsScreen> createState() => _ProfileStatsScreenState();
}

/// Backwards-compatible name used by older navigation/tests.
class FollowsScreen extends StatelessWidget {
  const FollowsScreen({super.key});

  @override
  Widget build(BuildContext context) => const ProfileStatsScreen();
}

class _RowData {
  final String uid;
  final GiftUserAggregate? gift;
  final VisitorRecord? visitor;
  const _RowData(this.uid, {this.gift, this.visitor});
}

class _ProfileStatsScreenState extends State<ProfileStatsScreen> {
  late String _tab;
  String _query = '';
  final _searchController = TextEditingController();
  final _busyUids = <String>{};
  String _profilesKey = '';
  Future<List<UserProfile>>? _profilesFuture;
  String _ownerKey = '';
  Future<UserProfile?>? _ownerFuture;

  Future<UserProfile?> _ownerProfile(String uid) {
    if (uid != _ownerKey || _ownerFuture == null) {
      _ownerKey = uid;
      _ownerFuture = SocialService()
          .profilesByIds([uid])
          .then((list) => list.isEmpty ? null : list.first)
          .catchError((_) => null);
    }
    return _ownerFuture!;
  }

  @override
  void initState() {
    super.initState();
    _tab = ProfileStatsScreen.tabs.contains(widget.initialTab)
        ? widget.initialTab
        : 'Follow';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<UserProfile>> _profilesFor(List<String> uids) {
    final key = (uids.toSet().toList()..sort()).join(',');
    if (key != _profilesKey || _profilesFuture == null) {
      _profilesKey = key;
      _profilesFuture = SocialService().profilesByIds(uids.toSet().toList());
    }
    return _profilesFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final targetUid = widget.uid ?? state.authUid ?? '';
    final isOwn = targetUid.isNotEmpty && targetUid == state.authUid;
    final firebaseReady = Firebase.apps.isNotEmpty && targetUid.isNotEmpty;
    final social = SocialService();
    final stats = ProfileStatsService();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(_tab, style: AppTheme.display(19)),
        centerTitle: true,
      ),
      body: ProBackground(
        child: Column(
          children: [
            _searchBar(),
            _tabBar(),
            const Divider(height: 1),
            Expanded(
              child: !firebaseReady
                  ? _empty(_tab, signedOut: true)
                  : StreamBuilder<Set<String>>(
                      stream: social.followingIdsStream(targetUid),
                      builder: (context, followingSnap) {
                        return StreamBuilder<Set<String>>(
                          stream: social.followerIdsStream(targetUid),
                          builder: (context, followerSnap) {
                            return StreamBuilder<List<VisitorRecord>>(
                              stream: stats.visitorsStream(targetUid),
                              builder: (context, visitorSnap) {
                                if (!isOwn &&
                                    (_tab == 'Sent' || _tab == 'Received')) {
                                  return _empty(_tab, privateGifts: true);
                                }
                                if (!isOwn &&
                                    (_tab == 'Fans' || _tab == 'Follow')) {
                                  return FutureBuilder<UserProfile?>(
                                    future: _ownerProfile(targetUid),
                                    builder: (context, ownerSnap) {
                                      if (ownerSnap.connectionState ==
                                          ConnectionState.waiting) {
                                        return const Center(
                                          child: CircularProgressIndicator(
                                            color: AppTheme.gold,
                                          ),
                                        );
                                      }
                                      final settings =
                                          ownerSnap.data?.settings ??
                                          const <String, dynamic>{};
                                      final hidden = _tab == 'Fans'
                                          ? settings['fansListVisible'] == false
                                          : settings['followListVisible'] ==
                                                false;
                                      if (hidden) {
                                        return _empty(_tab, privateList: true);
                                      }
                                      return _listBody(
                                        state,
                                        targetUid,
                                        isOwn,
                                        followingSnap.data ?? const <String>{},
                                        followerSnap.data ?? const <String>{},
                                        visitorSnap.data ??
                                            const <VisitorRecord>[],
                                      );
                                    },
                                  );
                                }
                                return _listBody(
                                  state,
                                  targetUid,
                                  isOwn,
                                  followingSnap.data ?? const <String>{},
                                  followerSnap.data ?? const <String>{},
                                  visitorSnap.data ?? const <VisitorRecord>[],
                                  loading:
                                      followingSnap.connectionState ==
                                          ConnectionState.waiting &&
                                      followerSnap.connectionState ==
                                          ConnectionState.waiting,
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listBody(
    AppState state,
    String targetUid,
    bool isOwn,
    Set<String> following,
    Set<String> followers,
    List<VisitorRecord> visitors, {
    bool loading = false,
  }) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.gold),
      );
    }
    final stats = ProfileStatsService();
    return StreamBuilder<List<GiftUserAggregate>>(
      stream: isOwn
          ? stats.giftUsersStream(targetUid, sent: _tab != 'Received')
          : const Stream.empty(),
      builder: (context, giftSnap) {
        final rows = _rowsFor(
          following: following,
          followers: followers,
          visitors: visitors,
          gifts: giftSnap.data ?? const <GiftUserAggregate>[],
        );
        if (rows.isEmpty) return _empty(_tab);
        return _list(state, rows);
      },
    );
  }

  List<_RowData> _rowsFor({
    required Set<String> following,
    required Set<String> followers,
    required List<VisitorRecord> visitors,
    required List<GiftUserAggregate> gifts,
  }) {
    switch (_tab) {
      case 'Fans':
        return followers.map((uid) => _RowData(uid)).toList();
      case 'Friends':
        return following
            .intersection(followers)
            .map((uid) => _RowData(uid))
            .toList();
      case 'Visitors':
        return visitors.map((v) => _RowData(v.uid, visitor: v)).toList();
      case 'Sent':
      case 'Received':
        return gifts.map((g) => _RowData(g.uid, gift: g)).toList();
      case 'Follow':
      default:
        return following.map((uid) => _RowData(uid)).toList();
    }
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _query = value.trim()),
        decoration: InputDecoration(
          hintText: 'Search name or ID',
          hintStyle: AppTheme.body(14, color: AppTheme.muted),
          prefixIcon: const Icon(Icons.search, color: AppTheme.muted),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                ),
          filled: true,
          fillColor: AppTheme.card2,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(999),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _tabBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: [
          for (final tab in ProfileStatsScreen.tabs)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => setState(() => _tab = tab),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    gradient: _tab == tab
                        ? const LinearGradient(
                            colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
                          )
                        : null,
                    color: _tab == tab ? null : AppTheme.card,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tab,
                    style: AppTheme.body(
                      14,
                      weight: FontWeight.w800,
                      color: _tab == tab ? Colors.white : AppTheme.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _list(AppState state, List<_RowData> rows) {
    return FutureBuilder<List<UserProfile>>(
      future: _profilesFor(rows.map((r) => r.uid).toList()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final byUid = {
          for (final profile in snapshot.data ?? const <UserProfile>[])
            profile.uid: profile,
        };
        final query = _query.toLowerCase();
        final visible = rows.where((row) {
          if (query.isEmpty) return true;
          final profile = byUid[row.uid];
          final name = (profile?.nickname ?? row.gift?.name ?? '')
              .toLowerCase();
          return name.contains(query) ||
              (profile?.zomeoId ?? '').contains(query) ||
              (profile?.country.toLowerCase().contains(query) ?? false);
        }).toList();
        if (visible.isEmpty) {
          return _empty(_tab, searching: _query.isNotEmpty);
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: 6),
          itemCount: visible.length,
          separatorBuilder: (_, _) =>
              const Divider(height: 1, indent: 84, endIndent: 16),
          itemBuilder: (context, index) {
            final row = visible[index];
            return _rowTile(state, row, byUid[row.uid]);
          },
        );
      },
    );
  }

  Widget _rowTile(AppState state, _RowData row, UserProfile? profile) {
    final name = profile?.nickname.trim().isNotEmpty == true
        ? profile!.nickname.trim()
        : (row.gift?.name ?? 'Mini Voice Party user');
    final user = AppUser(
      id: int.tryParse(profile?.zomeoId ?? '') ?? 0,
      uid: row.uid,
      name: name,
      level: profile?.level ?? 1,
      country: profile?.country ?? 'PK',
      bio: profile?.bio ?? '',
      avatarUrl: profile?.avatarUrl ?? '',
      avatarPreset: profile?.avatarPreset ?? '',
      equippedFrameId: profile?.equippedFrameId ?? '',
      vipTier: profile?.vipTier ?? 0,
      svipTier: profile?.svipTier ?? 0,
      goldenId: profile?.goldenId ?? false,
      zomeoId: profile?.zomeoId ?? '',
      tags: profile?.tags ?? const [],
    );
    final isMe = row.uid == state.authUid;
    final isFollowing = state.followingUids.contains(row.uid);
    return InkWell(
      onTap: profile == null
          ? null
          : () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    UserProfileScreen(userId: user.id, profile: profile),
              ),
            ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AvatarWidget(user: user, size: 54, ring: true, framed: true),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedName(name: name, size: 16, color: AppTheme.gold2),
                  const SizedBox(height: 4),
                  StreamBuilder<WalletModel?>(
                    stream: isMe
                        ? null
                        : state.economyService.walletStream(row.uid),
                    builder: (context, walletSnapshot) {
                      final wallet = walletSnapshot.data;
                      return Wrap(
                        spacing: 7,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          // Same shared tags as the profile screen:
                          // SVIP/VIP, sender LV, receiver heart,
                          // cumulative milestone badges, earned
                          // medals, family and every saved role tag.
                          ProfileTags(
                            level: isMe
                                ? state.senderLevel
                                : state.senderLevelForWallet(wallet),
                            charm: isMe
                                ? state.receiverLevel
                                : state.receiverLevelForWallet(wallet),
                            vipTier: isMe
                                ? state.vipTier
                                : (profile?.vipTier ?? 0),
                            svipTier: isMe
                                ? state.svipTier
                                : (profile?.svipTier ?? 0),
                            familyName: profile?.familyId == 'sweet-family'
                                ? 'Sweet Family'
                                : '',
                            tags: [
                              ...(profile?.tags ?? const <String>[]),
                              if (isMe && state.isGlobalManager)
                                'Global Manager',
                              if (isMe && state.isSuperAdmin) 'Super Admin',
                            ],
                            earnedMedals: isMe
                                ? state.earnedMedals
                                : state.earnedMedalsForWallet(
                                    wallet,
                                    familyJoined:
                                        (profile?.familyId ?? '').isNotEmpty,
                                    profileLevel: profile?.level ?? 1,
                                  ),
                            agencyId: profile?.agencyId ?? '',
                            bdId: profile?.bdId ?? '',
                            hostAgencyId: profile?.hostAgencyId ?? '',
                            compact: true,
                            alignment: WrapAlignment.start,
                          ),
                          if ((profile?.gender ?? '').trim().isNotEmpty)
                            BadgePill(
                              icon:
                                  profile!.gender.toLowerCase().startsWith('f')
                                  ? Icons.female
                                  : Icons.male,
                              label: profile.gender.trim(),
                              colors: const [
                                Color(0xFF7C6CF0),
                                Color(0xFF5B4BD6),
                              ],
                              compact: true,
                            ),
                          if ((profile?.ageYears ?? 0) > 0)
                            BadgePill(
                              icon: Icons.cake_outlined,
                              label: '${profile!.ageYears}',
                              colors: const [
                                Color(0xFF7C6CF0),
                                Color(0xFF5B4BD6),
                              ],
                              compact: true,
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FlagChip(country: profile?.country ?? 'PK'),
                              const SizedBox(width: 4),
                              Text(
                                (profile?.country ?? 'PK').toUpperCase(),
                                style: AppTheme.body(
                                  11,
                                  weight: FontWeight.w800,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  if (profile?.goldenId == true)
                    GoldenIdBadge(id: profile!.zomeoId, scale: 0.7)
                  else
                    Text(
                      'Mini Voice Party ID:${profile?.zomeoId.isNotEmpty == true ? profile!.zomeoId : '—'}',
                      style: AppTheme.body(12.5, color: AppTheme.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (row.gift != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFC94D), Color(0xFFFF9A1F)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CoinIcon(size: 15),
                        const SizedBox(width: 3),
                        Text(
                          state.formatCompact(row.gift!.totalCoins),
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${row.gift!.giftCount} gift${row.gift!.giftCount == 1 ? '' : 's'}',
                    style: AppTheme.body(11, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 6),
                ],
                if (row.visitor != null) ...[
                  if (row.visitor!.lastVisit != null)
                    Text(
                      _formatDate(row.visitor!.lastVisit!),
                      style: AppTheme.body(11.5, color: AppTheme.muted),
                    ),
                  Text(
                    '${row.visitor!.count} Time${row.visitor!.count == 1 ? '' : 's'}',
                    style: AppTheme.body(11.5, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 6),
                ],
                if (isMe)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'You',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: AppTheme.muted,
                      ),
                    ),
                  )
                else
                  _followButton(state, row.uid, isFollowing),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _followButton(AppState state, String uid, bool isFollowing) {
    final busy = _busyUids.contains(uid);
    return InkWell(
      onTap: busy
          ? null
          : () async {
              setState(() => _busyUids.add(uid));
              try {
                await state.toggleFollowUid(uid);
              } catch (_) {
                if (mounted) {
                  AppPopup.show(context, 'Follow update failed. Try again.');
                }
              } finally {
                if (mounted) setState(() => _busyUids.remove(uid));
              }
            },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: const BoxConstraints(minWidth: 76),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          gradient: isFollowing
              ? null
              : const LinearGradient(
                  colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
                ),
          color: isFollowing ? AppTheme.card : null,
          borderRadius: BorderRadius.circular(8),
          border: isFollowing
              ? Border.all(color: AppTheme.gold.withValues(alpha: 0.6))
              : null,
        ),
        child: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                isFollowing ? 'Followed' : 'Follow',
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w800,
                  color: isFollowing ? AppTheme.gold2 : Colors.white,
                ),
              ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    String two(int v) => '$v'.padLeft(2, '0');
    return '${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}';
  }

  Widget _empty(
    String tab, {
    bool signedOut = false,
    bool error = false,
    bool searching = false,
    bool privateGifts = false,
    bool privateList = false,
  }) {
    final (icon, title, subtitle) = switch (tab) {
      'Fans' => (
        Icons.favorite_border,
        'No fans yet',
        'When someone follows you, they will appear here.',
      ),
      'Friends' => (
        Icons.people_outline,
        'No friends yet',
        'A friend is someone who follows you and whom you follow back.',
      ),
      'Visitors' => (
        Icons.visibility_outlined,
        'No visitors yet',
        'People who view your profile will appear here.',
      ),
      'Sent' => (
        Icons.card_giftcard_outlined,
        'No gifts sent yet',
        'Send a gift in a room and the receiver will appear here.',
      ),
      'Received' => (
        Icons.redeem_outlined,
        'No gifts received yet',
        'People who send you a gift will appear here.',
      ),
      _ => (
        Icons.person_add_alt_outlined,
        'You are not following anyone yet',
        'Follow hosts in rooms.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.all(36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 56, color: AppTheme.gold),
          const SizedBox(height: 14),
          Text(
            signedOut
                ? 'Log in'
                : error
                ? 'Could not load the list'
                : searching
                ? 'No results found'
                : privateList
                ? 'This list is private'
                : privateGifts
                ? 'This gift list is private'
                : title,
            textAlign: TextAlign.center,
            style: AppTheme.display(17),
          ),
          const SizedBox(height: 6),
          Text(
            signedOut
                ? 'You need to log in to see your list.'
                : error
                ? 'Check your internet connection and try again.'
                : searching
                ? 'Search for another name or ID.'
                : privateList
                ? 'The owner has hidden this list in Privacy Settings.'
                : privateGifts
                ? 'Sent/Received is shown only on your own profile.'
                : subtitle,
            textAlign: TextAlign.center,
            style: AppTheme.body(13, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}
