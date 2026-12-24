import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_catalog.dart';
import '../../models/family_model.dart';
import '../../models/group_member.dart';
import '../../models/room_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/ranking_card.dart';
import '../../widgets/room_card.dart';
import '../../widgets/vip_decor.dart';
import '../../models/relationship_model.dart';
import '../../services/relationship_service.dart';
import '../messages/notifications_screen.dart';
import '../rankings/family_ranking_screen.dart';
import '../rankings/rankings_screen.dart';
import '../room/create_room_screen.dart';
import '../search/search_screen.dart';
import '../vip/vip_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _flagCountries = [
    'Pakistan',
    'India',
    'Saudi Arabia',
    'UAE',
    'USA',
    'UK',
    'Turkey',
    'Bangladesh',
  ];

  List<RoomModel> _roomsForTab(AppState state) {
    final all = state.homeRoomList();
    if (state.homeTab == 'My') {
      return all
          .where(
            (r) =>
                r.hostUid == state.authUid ||
                state.followingUids.contains(r.hostUid),
          )
          .toList();
    }
    return all;
  }

  void _openSearch() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SearchScreen()));
  }

  Widget _header(AppState state) {
    final name = state.myProfile?.nickname.isNotEmpty == true
        ? state.myProfile!.nickname
        : state.me.name;
    final nameColors =
        SvipDecor.nameColors(state.svipTier) ?? AppTheme.goldGradient.colors;
    final nameGradient = LinearGradient(colors: nameColors);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 14, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _headerFrame(state),
          const SizedBox(width: 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome back',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w800,
                      color: AppTheme.champagne,
                    ),
                  ),
                  const SizedBox(height: 1),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ShaderMask(
                      key: const ValueKey('home-header-name-gradient'),
                      shaderCallback: (bounds) =>
                          nameGradient.createShader(bounds),
                      child: Text(
                        name.toUpperCase(),
                        maxLines: 1,
                        style: AppTheme.display(
                          38,
                          color: Colors.white,
                        ).copyWith(letterSpacing: 0.5, height: 1.02),
                      ),
                    ),
                  ),
                  Container(
                    height: 2,
                    margin: const EdgeInsets.only(top: 3, right: 10),
                    decoration: BoxDecoration(
                      gradient: nameGradient,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: nameColors.last.withValues(alpha: 0.55),
                          blurRadius: 7,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Padding(padding: const EdgeInsets.only(top: 2), child: _bell(state)),
        ],
      ),
    );
  }

  // Exact supplied gold crown/wings frame (header_advance preview).
  // The artwork was measured pixel by pixel: after cropping its
  // transparent margins it is 1326x849 and the ring hole is a
  // 358px circle centred at (663, 580) in that crop. The profile
  // picture is placed on that exact centre at the hole diameter,
  // slightly under the ring's inner edge, so the face sits inside
  // the frame with the gold ring clean around it -- never over the
  // wings/crown and never cut by the ring.
  Widget _headerFrame(AppState state) {
    const frameWidth = 148.0;
    const frameHeight = frameWidth * 849 / 1326;
    const holeDiameter = frameWidth * 358 / 1326;
    const holeCenterX = frameWidth * 663 / 1326;
    const holeCenterY = frameHeight * 580 / 849;
    final svipTier = state.svipTier;
    return SizedBox(
      width: frameWidth,
      height: frameHeight + 13,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (SvipDecor.isValid(svipTier))
            // An SVIP account gets that exact level's supplied
            // frame on Home, whole and uncropped in profile fit,
            // with the DP centred in its measured hole. The
            // generic header frame is only for non-SVIP accounts.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Center(
                child: SvipFrameOverlay(
                  key: const ValueKey('home-header-svip-frame'),
                  tier: svipTier,
                  size: 58,
                  profileMode: true,
                  child: AvatarWidget(user: state.me, size: 58),
                ),
              ),
            )
          else ...[
            Positioned(
              left: holeCenterX - holeDiameter / 2,
              top: holeCenterY - holeDiameter / 2,
              child: AvatarWidget(user: state.me, size: holeDiameter),
            ),
            Image.asset(
              'assets/theme/home-header-gold-frame.png',
              key: const ValueKey('home-header-gold-frame'),
              width: frameWidth,
              height: frameHeight,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.high,
            ),
          ],
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(child: _svipPill(state)),
          ),
        ],
      ),
    );
  }

  Widget _svipPill(AppState state) {
    final radius = BorderRadius.circular(999);
    final tierColors =
        SvipDecor.nameColors(state.svipTier) ?? AppTheme.goldGradient.colors;
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const VipScreen(svip: true))),
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: tierColors),
            borderRadius: radius,
            border: Border.all(
              color: tierColors.first.withValues(alpha: 0.85),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: tierColors.last.withValues(alpha: 0.5),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            state.svipTier > 0 ? 'SVIP ${state.svipTier}' : 'SVIP',
            style: AppTheme.display(13, color: const Color(0xFF4A0E16)),
          ),
        ),
      ),
    );
  }

  Widget _bell(AppState state) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: const Color(0xFF2B0B10).withValues(alpha: 0.72),
          shape: CircleBorder(
            side: BorderSide(color: AppTheme.gold2, width: 1.8),
          ),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 46,
              height: 46,
              child: Icon(Icons.notifications, size: 25, color: AppTheme.gold2),
            ),
          ),
        ),
        if (state.unreadNotifications > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.festiveRed,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppTheme.gold2, width: 1.2),
              ),
              child: Text(
                state.unreadNotifications > 99
                    ? '99+'
                    : '${state.unreadNotifications}',
                style: AppTheme.body(
                  9,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _searchBar() {
    final radius = BorderRadius.circular(999);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: _openSearch,
          borderRadius: radius,
          child: Ink(
            height: 52,
            padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
            decoration: BoxDecoration(
              color: const Color(0xFF24060C).withValues(alpha: 0.82),
              borderRadius: radius,
              border: Border.all(color: AppTheme.gold2, width: 1.8),
            ),
            child: Row(
              children: [
                const Icon(Icons.search, size: 21, color: AppTheme.gold2),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Search rooms, users...',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      14.5,
                      weight: FontWeight.w600,
                      color: AppTheme.champagne.withValues(alpha: 0.85),
                    ),
                  ),
                ),
                Container(
                  width: 70,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    borderRadius: radius,
                    border: Border.all(color: AppTheme.champagne),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold2.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Text(
                    'Go',
                    style: AppTheme.display(18, color: const Color(0xFF4A0E16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs(AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: MediaQuery.sizeOf(context).width - 32,
          child: Row(
            children: [
              for (final tab in ['My', 'Popular', 'New'])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      onTap: () => state.setHomeTab(tab),
                      borderRadius: BorderRadius.circular(999),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          gradient: state.homeTab == tab
                              ? AppTheme.festiveGradient
                              : null,
                          color: state.homeTab == tab
                              ? null
                              : Colors.black.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppTheme.gold.withValues(
                              alpha: state.homeTab == tab ? 0.95 : 0.45,
                            ),
                          ),
                        ),
                        child: Text(
                          tab,
                          style: AppTheme.body(
                            13.5,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              Material(
                color: Colors.black.withValues(alpha: 0.4),
                shape: CircleBorder(
                  side: BorderSide(
                    color: AppTheme.gold.withValues(alpha: 0.65),
                    width: 1.2,
                  ),
                ),
                child: InkWell(
                  onTap: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const CreateRoomSheet(),
                  ),
                  customBorder: const CircleBorder(),
                  child: const Tooltip(
                    message: 'Create room',
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Icon(
                        Icons.add_home_outlined,
                        size: 20,
                        color: AppTheme.gold2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rankingCards(AppState state) {
    final rooms = [...state.homeRoomList()]
      ..sort((a, b) => b.coins.compareTo(a.coins));
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: RankingCard(
              title: 'Room ranking',
              asset: RankingCard.roomAsset,
              emptyText: 'No rooms yet',
              entries: rooms
                  .take(3)
                  .map(
                    (room) => RankingEntry(
                      name: room.title,
                      detail: '${state.formatNumber(room.coins)} coins',
                      imageUrl: room.coverUrl,
                      uids: [room.hostUid],
                    ),
                  )
                  .toList(),
              onTap: () {
                state.setRankTab('Rooms');
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RankingsScreen()),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StreamBuilder<List<RelationshipRecord>>(
              stream: RelationshipService().cpRankingStream(),
              builder: (context, snapshot) {
                final couples = snapshot.data ?? const <RelationshipRecord>[];
                return RankingCard(
                  title: 'CP ranking',
                  asset: RankingCard.cpAsset,
                  emptyText: snapshot.hasError
                      ? 'Could not load'
                      : !snapshot.hasData
                      ? 'Loading...'
                      : 'No CP yet',
                  entries: couples
                      .take(3)
                      .map(
                        (couple) => RankingEntry(
                          detail: '${couple.daysAt(DateTime.now())} days',
                          uids: couple.members.take(2).toList(),
                        ),
                      )
                      .toList(),
                  onTap: () {
                    state.setRankTab('CP');
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RankingsScreen()),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StreamBuilder<FamilyModel?>(
              stream: state.phase2Service.familyStream(),
              builder: (context, familySnapshot) {
                final family = familySnapshot.data;
                return StreamBuilder<List<GroupMember>>(
                  stream: state.phase2Service.familyMembersStream(),
                  builder: (context, memberSnapshot) {
                    final members =
                        memberSnapshot.data ?? const <GroupMember>[];
                    return RankingCard(
                      title: 'Family ranking',
                      asset: RankingCard.familyAsset,
                      emptyText: familySnapshot.hasError
                          ? 'Could not load'
                          : !familySnapshot.hasData
                          ? 'Loading...'
                          : family == null
                          ? 'No family yet'
                          : 'No members yet',
                      entries: family == null
                          ? const []
                          : members
                                .take(3)
                                .map(
                                  (member) => RankingEntry(
                                    name: member.nickname,
                                    detail:
                                        '${family.name} • ${member.checkInCount} check-ins',
                                    imageUrl: member.avatarUrl,
                                    uids: [member.uid],
                                  ),
                                )
                                .toList(),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FamilyRankingScreen(),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _globalRoomHeader(AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          const Text('🌍', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Global Room',
              style: AppTheme.display(21, color: Colors.white),
            ),
          ),
          InkWell(
            onTap: () => state.setHomeCountry('Hot'),
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'See All',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w800,
                      color: AppTheme.gold2,
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    size: 17,
                    color: AppTheme.gold2,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _flags(AppState state) {
    final byName = {for (final c in AppCatalog.countries) c.name: c};
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 12),
      child: Row(
        children: [
          for (final name in _flagCountries)
            if (byName[name] != null)
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: InkWell(
                  onTap: () => state.setHomeCountry(
                    state.homeCountry == name ? 'Hot' : name,
                  ),
                  borderRadius: BorderRadius.circular(999),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black.withValues(alpha: 0.35),
                          border: Border.all(
                            color: state.homeCountry == name
                                ? AppTheme.gold2
                                : AppTheme.gold.withValues(alpha: 0.55),
                            width: state.homeCountry == name ? 2.4 : 1.4,
                          ),
                          boxShadow: state.homeCountry == name
                              ? [
                                  BoxShadow(
                                    color: AppTheme.gold2.withValues(
                                      alpha: 0.5,
                                    ),
                                    blurRadius: 14,
                                  ),
                                ]
                              : const [],
                        ),
                        child: Text(
                          byName[name]!.flag,
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        name == 'Saudi Arabia' ? 'Saudi Arabia' : name,
                        maxLines: 1,
                        style: AppTheme.body(
                          10.5,
                          weight: FontWeight.w700,
                          color: state.homeCountry == name
                              ? AppTheme.gold2
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  Widget _panelNotice(AppState state) {
    final config = state.appConfig;
    final title = config.bannerTitle.isNotEmpty
        ? config.bannerTitle
        : 'Announcement';
    final body = [
      config.bannerText,
      config.notice,
    ].where((text) => text.isNotEmpty).join('\n');
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.goldGradient,
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.campaign_outlined,
            color: AppTheme.darkText,
            size: 26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.display(16, color: AppTheme.darkText),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: AppTheme.body(13.5, color: AppTheme.darkText),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final rooms = _roomsForTab(state);
    final loading = state.homeLoading || state.roomsLoading;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        festive: true,
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: AppTheme.gold2,
            backgroundColor: AppTheme.card,
            onRefresh: () async {
              state.startBackendSync();
              await Future.delayed(const Duration(milliseconds: 600));
              if (mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Refreshed')));
              }
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _header(state)),
                SliverToBoxAdapter(child: _searchBar()),
                SliverToBoxAdapter(child: _tabs(state)),
                if (state.appConfig.hasBanner)
                  SliverToBoxAdapter(child: _panelNotice(state)),
                SliverToBoxAdapter(child: _rankingCards(state)),
                SliverToBoxAdapter(child: _globalRoomHeader(state)),
                SliverToBoxAdapter(child: _flags(state)),
                if (loading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
                      child: ProLoading(label: 'Loading rooms…'),
                    ),
                  )
                else if (state.roomsError != null)
                  SliverToBoxAdapter(
                    child: ProEmptyState(
                      compact: true,
                      icon: Icons.cloud_off_outlined,
                      title: 'Rooms could not load',
                      subtitle: state.roomsError!,
                    ),
                  )
                else if (rooms.isEmpty)
                  SliverToBoxAdapter(
                    child: ProEmptyState(
                      compact: true,
                      icon: Icons.mic_none_outlined,
                      title: 'No rooms here yet',
                      subtitle: state.homeTab == 'My'
                          ? 'Follow hosts or create your first room.'
                          : 'No live rooms yet. Create the first room.',
                      action: GoldButton(
                        label: 'Create room',
                        onPressed: () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => const CreateRoomSheet(),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverGrid(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            mainAxisExtent: 196,
                          ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) =>
                            RoomCard(room: rooms[index], grid: true),
                        childCount: rooms.length,
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 92)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
