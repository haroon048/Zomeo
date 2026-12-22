import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_catalog.dart';
import '../../models/family_model.dart';
import '../../models/group_member.dart';
import '../../models/room_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/room_card.dart';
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.gold2, width: 2),
                ),
                child: AvatarWidget(user: state.me, size: 46),
              ),
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppTheme.festiveGradient,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.gold2, width: 1.4),
                  ),
                  child: const Icon(Icons.star, size: 11, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppLogo(size: 22),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Hi, $name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(19, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                Text(
                  'Welcome back',
                  style: AppTheme.body(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppTheme.champagne,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: FittedBox(fit: BoxFit.scaleDown, child: _svipBanner(state)),
          ),
          const SizedBox(width: 8),
          _bell(state),
        ],
      ),
    );
  }

  Widget _svipBanner(AppState state) {
    final radius = BorderRadius.circular(999);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const VipScreen(svip: true))),
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8E1220), Color(0xFFE51B23), Color(0xFFFF7A2F)],
            ),
            borderRadius: radius,
            border: Border.all(color: AppTheme.gold2, width: 1.4),
            boxShadow: [
              BoxShadow(
                color: AppTheme.festiveRed.withValues(alpha: 0.45),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.workspace_premium,
                size: 24,
                color: AppTheme.gold2,
              ),
              const SizedBox(width: 6),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.svipTier > 0 ? 'SVIP ${state.svipTier}' : 'SVIP',
                    style: AppTheme.display(16, color: AppTheme.gold2),
                  ),
                  Text(
                    'Exclusive Privileges',
                    style: AppTheme.body(
                      9,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              const Icon(Icons.chevron_right, size: 18, color: Colors.white),
            ],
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
          color: Colors.black.withValues(alpha: 0.35),
          shape: CircleBorder(
            side: BorderSide(
              color: AppTheme.gold.withValues(alpha: 0.7),
              width: 1.3,
            ),
          ),
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            customBorder: const CircleBorder(),
            child: const SizedBox(
              width: 42,
              height: 42,
              child: Icon(
                Icons.notifications_none,
                size: 22,
                color: AppTheme.gold2,
              ),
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
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: _openSearch,
          borderRadius: radius,
          child: Ink(
            height: 48,
            padding: const EdgeInsets.fromLTRB(16, 5, 5, 5),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: radius,
              border: Border.all(
                color: AppTheme.gold.withValues(alpha: 0.65),
                width: 1.2,
              ),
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
                  width: 62,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppTheme.festiveGradient,
                    borderRadius: radius,
                    border: Border.all(
                      color: AppTheme.gold2.withValues(alpha: 0.85),
                    ),
                  ),
                  child: Text(
                    'Go',
                    style: AppTheme.display(16, color: Colors.white),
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
    final topRoom = rooms.firstOrNull;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: _rankingCard(
              title: 'Room ranking',
              subtitle: topRoom == null
                  ? 'No rooms yet'
                  : '${topRoom.title}\n${state.formatNumber(topRoom.coins)} gift coins',
              icon: Icons.meeting_room,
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
            child: _rankingCard(
              title: 'CP ranking',
              subtitle: 'CP rankings\nTop couples',
              icon: Icons.favorite,
              onTap: () {
                state.setRankTab('CP');
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RankingsScreen()),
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
                    final members = memberSnapshot.data;
                    return _rankingCard(
                      title: 'Family ranking',
                      subtitle: familySnapshot.hasError
                          ? 'Could not load'
                          : !familySnapshot.hasData
                          ? 'Loading...'
                          : family == null
                          ? 'No family yet'
                          : '${family.name}\n${members?.length ?? 0} members',
                      icon: Icons.family_restroom,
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

  Widget _rankingCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final radius = BorderRadius.circular(16);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: 180,
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF5C0E18), Color(0xFFB4001E), Color(0xFF3D060D)],
            ),
            borderRadius: radius,
            border: Border.all(color: AppTheme.gold2, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: AppTheme.festiveRed.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  maxLines: 1,
                  style: AppTheme.display(14, color: AppTheme.gold2),
                ),
              ),
              const SizedBox(height: 8),
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: -22,
                    bottom: -6,
                    child: _rankCircle('TOP 3', 30),
                  ),
                  Positioned(
                    right: -22,
                    bottom: -6,
                    child: _rankCircle('TOP 2', 30),
                  ),
                  Container(
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const RadialGradient(
                        colors: [Color(0xFF7A0E18), Color(0xFF2B0B10)],
                      ),
                      border: Border.all(color: AppTheme.gold2, width: 2.4),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.gold2.withValues(alpha: 0.55),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Icon(icon, size: 27, color: AppTheme.gold2),
                  ),
                  const Positioned(
                    top: -13,
                    child: Icon(
                      Icons.workspace_premium,
                      size: 20,
                      color: AppTheme.gold2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'TOP 1',
                  style: AppTheme.body(
                    9,
                    weight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTheme.body(
                    10,
                    weight: FontWeight.w700,
                    color: Colors.white.withValues(alpha: 0.94),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rankCircle(String label, double size) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF2B0B10),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.8),
              width: 1.6,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: AppTheme.body(
              7,
              weight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
        ),
      ],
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
