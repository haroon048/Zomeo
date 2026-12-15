import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/app_catalog.dart';
import '../../models/family_model.dart';
import '../../models/group_member.dart';
import '../../models/room_model.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/room_card.dart';
import '../rankings/family_ranking_screen.dart';
import '../rankings/rankings_screen.dart';
import '../room/create_room_screen.dart';
import '../search/search_screen.dart';
import '../wallet/wallet_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) context.read<AppState>().nextBanner();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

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
    if (state.homeTab == 'New') {
      return all;
    }
    return all;
  }

  void _onBannerGo(BuildContext context, PromoBanner banner) {
    if (banner.target == 'rankings') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const RankingsScreen()));
    } else {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const WalletScreen()));
    }
  }

  LinearGradient _cardGradient(String kind) {
    switch (kind) {
      case 'wealth':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6D28D9), Color(0xFFE84393)],
        );
      case 'charm':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE51B23), Color(0xFFFF7A2F)],
        );
      default:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1458), Color(0xFFB8860B)],
        );
    }
  }

  void _countryMenu(BuildContext context, AppState state) async {
    final selected = await showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(16, 220, 16, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      items: AppCatalog.countries.map((c) {
        final name = c.name;
        return PopupMenuItem<String>(
          value: name,
          child: Row(
            children: [
              if (c.isHot)
                const Icon(
                  Icons.local_fire_department,
                  size: 17,
                  color: AppTheme.orange,
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.dotColor,
                  ),
                ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    14,
                    weight: state.homeCountry == name
                        ? FontWeight.w800
                        : FontWeight.w600,
                    color: state.homeCountry == name
                        ? AppTheme.deepPurple
                        : AppTheme.text,
                  ),
                ),
              ),
              if (state.homeCountry == name)
                const Icon(Icons.check, size: 18, color: AppTheme.violet),
            ],
          ),
        );
      }).toList(),
    );
    if (selected != null) state.setHomeCountry(selected);
  }

  void _luckyBag(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ProIconBadge(
                icon: Icons.card_giftcard,
                size: 68,
                gradient: AppTheme.festiveGradient,
              ),
              const SizedBox(height: 14),
              Text('Lucky Bag', style: AppTheme.display(21)),
              const SizedBox(height: 5),
              Text(
                'Open your lucky bag. Coin rewards are not live yet.',
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Open for free',
                  onPressed: () {
                    state.claimLuckyBag();
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Lucky Bag opened')),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rankingCards(BuildContext context, AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: StreamBuilder<List<WalletModel>>(
              stream: state.economyService.rankingStream('totalGiftSent'),
              builder: (context, snapshot) {
                final top = snapshot.data?.firstOrNull;
                return _rankingCard(
                  kind: 'wealth',
                  title: 'Wealth',
                  badge: top == null ? 'RANKINGS' : 'TOP 1',
                  subtitle: snapshot.hasError
                      ? 'Could not load'
                      : !snapshot.hasData
                      ? 'Loading...'
                      : top == null
                      ? 'No gifts yet'
                      : '${top.nickname}\n${state.formatNumber(top.totalGiftSent)} coins sent',
                  icon: Icons.emoji_events,
                  onTap: () {
                    state.setRankTab('Wealth');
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
            child: StreamBuilder<List<WalletModel>>(
              stream: state.economyService.rankingStream('totalGiftReceived'),
              builder: (context, snapshot) {
                final top = snapshot.data?.firstOrNull;
                return _rankingCard(
                  kind: 'charm',
                  title: 'Charm',
                  badge: top == null ? 'RANKINGS' : 'TOP 1',
                  subtitle: snapshot.hasError
                      ? 'Could not load'
                      : !snapshot.hasData
                      ? 'Loading...'
                      : top == null
                      ? 'No gifts yet'
                      : '${top.nickname}\n${state.formatNumber(top.totalGiftReceived)} coins received',
                  icon: Icons.favorite,
                  onTap: () {
                    state.setRankTab('Charm');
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
                    final members = memberSnapshot.data;
                    return _rankingCard(
                      kind: 'family',
                      title: 'Family',
                      badge: 'FAMILY',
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
    required String kind,
    required String title,
    required String badge,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: 112 * textScale.clamp(1, 1.3),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient: _cardGradient(kind),
            borderRadius: radius,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 17, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.gold2,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            8.5,
                            weight: FontWeight.w800,
                            color: AppTheme.darkText,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.display(15.5, color: Colors.white),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  10.5,
                  weight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.88),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(AppState state) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.festiveGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.festiveRed.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['My', 'Popular', 'New', 'Video'].map((t) {
                  final selected = state.homeTab == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        onTap: () => state.setHomeTab(t),
                        borderRadius: BorderRadius.circular(999),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOut,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(
                                alpha: selected ? 0.9 : 0.32,
                              ),
                            ),
                            boxShadow: selected
                                ? AppTheme.cardShadow
                                : const [],
                          ),
                          child: Text(
                            t,
                            maxLines: 1,
                            style: selected
                                ? AppTheme.display(
                                    16,
                                    color: AppTheme.deepPurple,
                                  )
                                : AppTheme.body(
                                    15,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _headerIconButton(
            tooltip: 'Create room',
            icon: Icons.home_outlined,
            onPressed: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const CreateRoomSheet(),
            ),
          ),
          const SizedBox(width: 6),
          _headerIconButton(
            icon: Icons.search,
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
          ),
        ],
      ),
    );
  }

  Widget _headerIconButton({
    String? tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        shape: BoxShape.circle,
        boxShadow: AppTheme.cardShadow,
      ),
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 22, color: AppTheme.deepPurple),
        onPressed: onPressed,
      ),
    );
  }

  Widget _promoBanner(AppState state, PromoBanner banner) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: () => _onBannerGo(context, banner),
          borderRadius: BorderRadius.circular(24),
          child: Ink(
            height: 112 * textScale.clamp(1, 1.25),
            decoration: BoxDecoration(
              gradient: AppTheme.bannerGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.gold2, width: 1.5),
              boxShadow: AppTheme.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(23),
              child: Stack(
                children: [
                  Positioned(
                    right: -28,
                    top: -38,
                    child: Container(
                      width: 124,
                      height: 124,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.13),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 58,
                    bottom: -46,
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
                    child: Column(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  gradient: AppTheme.goldGradient,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: AppTheme.cardShadow,
                                ),
                                child: const Icon(
                                  Icons.inventory_2,
                                  size: 33,
                                  color: AppTheme.deepRed,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        banner.line1,
                                        maxLines: 1,
                                        style: AppTheme.display(
                                          17,
                                          color: const Color(0xFFFFE6A3),
                                        ).copyWith(fontStyle: FontStyle.italic),
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        banner.line2,
                                        maxLines: 1,
                                        style: AppTheme.display(
                                          27,
                                          color: const Color(0xFFFFD54F),
                                        ).copyWith(fontStyle: FontStyle.italic),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  gradient: AppTheme.brandGradient,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFFFD54F),
                                    width: 3,
                                  ),
                                  boxShadow: AppTheme.cardShadow,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    banner.goLabel,
                                    maxLines: 1,
                                    style: AppTheme.display(
                                      15,
                                      color: const Color(0xFFFFD54F),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 7),
                        Row(
                          children: List.generate(
                            AppCatalog.promoBanners.length,
                            (i) => AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              width: i == state.bannerIndex ? 17 : 6,
                              height: 6,
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                color: i == state.bannerIndex
                                    ? Colors.white
                                    : Colors.white.withValues(alpha: 0.45),
                                borderRadius: BorderRadius.circular(999),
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
      ),
    );
  }

  Widget _countryChips(AppState state) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: Row(
        children: [
          ...AppCatalog.countries.map((c) {
            final name = c.name;
            final selected = state.homeCountry == name;
            final label = name == 'Saudi Arabia' ? 'Saudi' : name;
            return Padding(
              padding: const EdgeInsets.only(right: 10),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  onTap: () => state.setHomeCountry(name),
                  borderRadius: BorderRadius.circular(999),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF14B8A6)
                            : const Color(0xFFE7E2D9),
                        width: selected ? 1.8 : 1.2,
                      ),
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x14000000),
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (c.isHot)
                          const _FlameIcon()
                        else
                          _FlagIcon(country: name),
                        const SizedBox(width: 8),
                        Text(
                          label,
                          maxLines: 1,
                          style: AppTheme.body(
                            15,
                            weight: FontWeight.w800,
                            color: const Color(0xFF2B2118),
                          ),
                        ),
                        if (name == 'Saudi Arabia') ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.keyboard_arrow_down,
                            size: 20,
                            color: Color(0xFF2B2118),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          Material(
            color: Colors.white,
            shape: const CircleBorder(
              side: BorderSide(color: Color(0xFFE7E2D9), width: 1.2),
            ),
            child: InkWell(
              onTap: () => _countryMenu(context, state),
              customBorder: const CircleBorder(),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.keyboard_arrow_down,
                  size: 22,
                  color: Color(0xFF2B2118),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _loadingRooms() {
    return [
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: ProLoading(label: 'Loading rooms…'),
      ),
      ...List.generate(
        3,
        (_) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
          child: ProCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: AppTheme.card2,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: 0.62,
                        child: _skeletonBar(height: 13),
                      ),
                      const SizedBox(height: 9),
                      FractionallySizedBox(
                        widthFactor: 0.42,
                        child: _skeletonBar(height: 11),
                      ),
                      const SizedBox(height: 9),
                      FractionallySizedBox(
                        widthFactor: 0.82,
                        child: _skeletonBar(height: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _skeletonBar({required double height}) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.card2,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final banner = AppCatalog
        .promoBanners[state.bannerIndex % AppCatalog.promoBanners.length];
    final rooms = _roomsForTab(state);
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        festive: true,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(state),
              Expanded(
                child: Stack(
                  children: [
                    RefreshIndicator(
                      color: AppTheme.violet,
                      backgroundColor: Colors.white,
                      onRefresh: () async {
                        await Future.delayed(const Duration(milliseconds: 600));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Refreshed')),
                          );
                        }
                      },
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          _promoBanner(state, banner),
                          _rankingCards(context, state),
                          _countryChips(state),
                          if (state.homeLoading || state.roomsLoading)
                            ..._loadingRooms()
                          else if (state.roomsError != null)
                            ProEmptyState(
                              compact: true,
                              icon: Icons.cloud_off_outlined,
                              title: 'Rooms could not load',
                              subtitle: state.roomsError!,
                            )
                          else if (rooms.isEmpty)
                            ProEmptyState(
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
                            )
                          else
                            ...rooms.map(
                              (r) => RoomCard(
                                room: r,
                                showVideoBadge: state.homeTab == 'Video',
                              ),
                            ),
                          const SizedBox(height: 92),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          onTap: () => _luckyBag(context, state),
                          borderRadius: BorderRadius.circular(20),
                          child: Ink(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: AppTheme.festiveGradient,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.75),
                                width: 1.6,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.festiveRed.withValues(
                                    alpha: 0.32,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 7),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.card_giftcard,
                              size: 29,
                              color: Colors.white,
                            ),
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
    );
  }
}

class _FlameIcon extends StatelessWidget {
  const _FlameIcon();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(22, 24), painter: _FlamePainter());
  }
}

class _FlamePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outer = Path()
      ..moveTo(w * 0.52, 0)
      ..quadraticBezierTo(w * 0.58, h * 0.3, w * 0.82, h * 0.48)
      ..quadraticBezierTo(w * 1.02, h * 0.72, w * 0.82, h * 0.9)
      ..quadraticBezierTo(w * 0.66, h * 1.02, w * 0.46, h * 0.98)
      ..quadraticBezierTo(w * 0.14, h * 0.92, w * 0.16, h * 0.62)
      ..quadraticBezierTo(w * 0.18, h * 0.42, w * 0.38, h * 0.28)
      ..quadraticBezierTo(w * 0.36, h * 0.48, w * 0.48, h * 0.52)
      ..quadraticBezierTo(w * 0.44, h * 0.26, w * 0.52, 0)
      ..close();
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFC94D), Color(0xFFFF7A2F), Color(0xFFE51B23)],
        ).createShader(Offset.zero & size),
    );
    final inner = Path()
      ..moveTo(w * 0.5, h * 0.46)
      ..quadraticBezierTo(w * 0.72, h * 0.64, w * 0.66, h * 0.84)
      ..quadraticBezierTo(w * 0.58, h * 0.97, w * 0.44, h * 0.94)
      ..quadraticBezierTo(w * 0.28, h * 0.88, w * 0.34, h * 0.68)
      ..quadraticBezierTo(w * 0.4, h * 0.56, w * 0.5, h * 0.46)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFFFFE082));
  }

  @override
  bool shouldRepaint(_FlamePainter old) => false;
}

class _FlagIcon extends StatelessWidget {
  final String country;
  const _FlagIcon({required this.country});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: CustomPaint(
        size: const Size(28, 20),
        painter: _FlagPainter(country),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  final String country;
  const _FlagPainter(this.country);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    void rect(double x, double y, double rw, double rh, Color color) {
      canvas.drawRect(
        Rect.fromLTWH(w * x, h * y, w * rw, h * rh),
        Paint()..color = color,
      );
    }

    switch (country) {
      case 'Pakistan':
        rect(0, 0, 1, 1, const Color(0xFF01411C));
        rect(0, 0, 0.25, 1, Colors.white);
        canvas.drawCircle(
          Offset(w * 0.64, h * 0.5),
          h * 0.3,
          Paint()..color = Colors.white,
        );
        canvas.drawCircle(
          Offset(w * 0.71, h * 0.44),
          h * 0.26,
          Paint()..color = const Color(0xFF01411C),
        );
        canvas.drawCircle(
          Offset(w * 0.8, h * 0.3),
          h * 0.09,
          Paint()..color = Colors.white,
        );
      case 'UAE':
        rect(0, 0, 1, 0.34, const Color(0xFF00732F));
        rect(0, 0.34, 1, 0.33, Colors.white);
        rect(0, 0.67, 1, 0.33, Colors.black);
        rect(0, 0, 0.3, 1, const Color(0xFFFF0000));
      case 'Saudi Arabia':
        rect(0, 0, 1, 1, const Color(0xFF165D31));
        final line = Paint()
          ..color = Colors.white
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(
          Offset(w * 0.22, h * 0.38),
          Offset(w * 0.78, h * 0.38),
          line,
        );
        canvas.drawLine(
          Offset(w * 0.3, h * 0.68),
          Offset(w * 0.72, h * 0.68),
          line,
        );
      case 'Afghanistan':
        rect(0, 0, 0.34, 1, Colors.black);
        rect(0.34, 0, 0.33, 1, const Color(0xFFD32011));
        rect(0.67, 0, 0.33, 1, const Color(0xFF007A36));
        canvas.drawCircle(
          Offset(w * 0.5, h * 0.5),
          h * 0.18,
          Paint()..color = Colors.white,
        );
      default:
        rect(0, 0, 1, 1, const Color(0xFF14B8A6));
    }
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_FlagPainter old) => old.country != country;
}
