import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../models/room_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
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

  void _onBannerGo(BuildContext context, AppState state) {
    if (state.bannerIndex == 0) {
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
      case 'gift':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF9B5CFF), Color(0xFF7B5CFF)],
        );
      case 'charm':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD42B2B), Color(0xFFFF8A3D)],
        );
      case 'game':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4A90E2), Color(0xFF7B5CFF)],
        );
      case 'cp':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE84393), Color(0xFFFF6B9D)],
        );
      default:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB8860B), Color(0xFFD42B2B)],
        );
    }
  }

  void _countryMenu(BuildContext context, AppState state) async {
    final selected = await showMenu<String>(
      context: context,
      position: const RelativeRect.fromLTRB(200, 220, 16, 100),
      items: MockData.countries.map((c) {
        final name = c['name'] as String;
        return PopupMenuItem<String>(
          value: name,
          child: Row(
            children: [
              if (c['flame'] == true)
                const Icon(
                  Icons.local_fire_department,
                  size: 16,
                  color: AppTheme.orange,
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(c['dot'] as int),
                  ),
                ),
              const SizedBox(width: 8),
              Text(
                name,
                style: AppTheme.body(
                  14,
                  weight: state.homeCountry == name
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                shape: BoxShape.circle,
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Icon(
                Icons.card_giftcard,
                size: 36,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 12),
            Text('Lucky Bag', style: AppTheme.display(20)),
            const SizedBox(height: 4),
            Text(
              'Open your daily lucky bag for free coins.',
              style: AppTheme.body(13, color: AppTheme.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  state.coins += 20;
                  state.addTransaction('Lucky Bag', 20);
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Lucky Bag opened: +20 coins'),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: AppTheme.darkText,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'Open for free',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final banner =
        MockData.promoBanners[state.bannerIndex % MockData.promoBanners.length];
    final rooms = _roomsForTab(state);
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: AppTheme.festiveGradient,
              ),
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 8),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['My', 'Popular', 'New', 'Video'].map((t) {
                          final selected = state.homeTab == t;
                          return Padding(
                            padding: const EdgeInsets.only(right: 18),
                            child: InkWell(
                              onTap: () => state.setHomeTab(t),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    t,
                                    style: selected
                                        ? AppTheme.display(21)
                                        : AppTheme.body(
                                            16,
                                            weight: FontWeight.w600,
                                            color: const Color(0xFF5B3A29),
                                          ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    width: selected ? 28 : 0,
                                    height: 3,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF20C4D8),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Create room',
                    icon: const Icon(Icons.home_outlined, color: AppTheme.text),
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const CreateRoomSheet(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search, color: AppTheme.text),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SearchScreen()),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  RefreshIndicator(
                    color: AppTheme.gold,
                    onRefresh: () async {
                      await Future.delayed(const Duration(milliseconds: 600));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Refreshed')),
                        );
                      }
                    },
                    child: ListView(
                      children: [
                        InkWell(
                          onTap: () => _onBannerGo(context, state),
                          child: Container(
                            margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                            height: 104,
                            decoration: BoxDecoration(
                              gradient: AppTheme.bannerGradient,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.gold2,
                                width: 1.6,
                              ),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Positioned(
                                  right: -24,
                                  top: -30,
                                  child: Container(
                                    width: 120,
                                    height: 120,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 52,
                                  bottom: -38,
                                  child: Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white.withValues(
                                        alpha: 0.10,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 92,
                                  top: 14,
                                  right: 82,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        banner['line1'] ?? '',
                                        style: AppTheme.display(19).copyWith(
                                          color: const Color(0xFFFFE6A3),
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        banner['line2'] ?? '',
                                        style: AppTheme.display(30).copyWith(
                                          color: const Color(0xFFFFD54F),
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  left: 16,
                                  top: 18,
                                  child: Container(
                                    width: 62,
                                    height: 62,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      gradient: AppTheme.goldGradient,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.inventory_2,
                                      size: 38,
                                      color: AppTheme.deepRed,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 16,
                                  top: 0,
                                  bottom: 0,
                                  child: Center(
                                    child: Container(
                                      width: 58,
                                      height: 58,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF8E24AA),
                                            Color(0xFF5E35B1),
                                          ],
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: const Color(0xFFFFD54F),
                                          width: 3,
                                        ),
                                        boxShadow: AppTheme.cardShadow,
                                      ),
                                      child: Text(
                                        banner['go'] ?? 'GO',
                                        style: AppTheme.display(15).copyWith(
                                          color: const Color(0xFFFFD54F),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 18,
                                  bottom: 8,
                                  child: Row(
                                    children: List.generate(
                                      MockData.promoBanners.length,
                                      (i) => Container(
                                        width: i == state.bannerIndex ? 16 : 6,
                                        height: 6,
                                        margin: const EdgeInsets.only(right: 4),
                                        decoration: BoxDecoration(
                                          color: i == state.bannerIndex
                                              ? Colors.white
                                              : Colors.white.withValues(
                                                  alpha: 0.45,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(12, 6, 4, 2),
                          child: Row(
                            children:
                                [
                                  MockData.rankingCards[state.bannerIndex % 3],
                                  MockData.rankingCards[3],
                                  MockData.rankingCards[4],
                                ].map((c) {
                                  final kind = c['kind'] ?? '';
                                  return InkWell(
                                    onTap: () {
                                      if (kind == 'charm')
                                        state.setRankTab('Charm');
                                      if (kind == 'cp') state.setRankTab('CP');
                                      if (kind == 'gift' || kind == 'game')
                                        state.setRankTab('Wealth');
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => kind == 'family'
                                              ? const FamilyRankingScreen()
                                              : const RankingsScreen(),
                                        ),
                                      );
                                    },
                                    child: Container(
                                      width:
                                          (MediaQuery.sizeOf(context).width -
                                              40) /
                                          3,
                                      margin: const EdgeInsets.only(right: 8),
                                      padding: const EdgeInsets.fromLTRB(
                                        6,
                                        8,
                                        6,
                                        8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: _cardGradient(kind),
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(12),
                                              bottom: Radius.circular(22),
                                            ),
                                        border: Border.all(
                                          color: const Color(0xFFFFD54F),
                                          width: 2,
                                        ),
                                        boxShadow: AppTheme.cardShadow,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.emoji_events,
                                                size: 18,
                                                color: AppTheme.gold2,
                                              ),
                                              const Spacer(),
                                              Flexible(
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.gold2,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    c['badge'] ?? '',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: AppTheme.body(
                                                      9,
                                                      weight: FontWeight.w800,
                                                      color: AppTheme.darkText,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          SizedBox(
                                            height: 24,
                                            width: 58,
                                            child: Stack(
                                              children: [
                                                for (int i = 0; i < 3; i++)
                                                  Positioned(
                                                    left: i * 17.0,
                                                    child: AvatarWidget(
                                                      user:
                                                          state.users[(i + 1) %
                                                              state
                                                                  .users
                                                                  .length],
                                                      size: 24,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            c['title'] ?? '',
                                            style: AppTheme.display(
                                              16,
                                            ).copyWith(color: Colors.white),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                        ),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                          child: Row(
                            children: [
                              ...MockData.countries.map((c) {
                                final name = c['name'] as String;
                                final selected = state.homeCountry == name;
                                final isHot = c['flame'] == true;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: InkWell(
                                    onTap: () => state.setHomeCountry(name),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: null,
                                        color: Colors.white,
                                        border: Border.all(
                                          color: selected
                                              ? const Color(0xFF20C4D8)
                                              : AppTheme.line,
                                          width: selected ? 1.5 : 1,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        boxShadow: selected
                                            ? AppTheme.cardShadow
                                            : null,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (isHot)
                                            Icon(
                                              Icons.local_fire_department,
                                              size: 15,
                                              color: AppTheme.orange,
                                            )
                                          else
                                            Text(
                                              const {
                                                    'Pakistan': '🇵🇰',
                                                    'UAE': '🇦🇪',
                                                    'Saudi Arabia': '🇸🇦',
                                                    'Afghanistan': '🇦🇫',
                                                  }[name] ??
                                                  '🌍',
                                              style: const TextStyle(
                                                fontSize: 14,
                                              ),
                                            ),
                                          const SizedBox(width: 6),
                                          Text(
                                            name,
                                            style: AppTheme.body(
                                              13,
                                              weight: selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: selected
                                                  ? AppTheme.text
                                                  : AppTheme.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              InkWell(
                                onTap: () => _countryMenu(context, state),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    border: Border.all(color: AppTheme.line),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 18,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (state.homeLoading || state.roomsLoading)
                          ...List.generate(
                            3,
                            (_) => Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 5,
                              ),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppTheme.card,
                                border: Border.all(color: AppTheme.line),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: AppTheme.card2,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          width: 140,
                                          height: 12,
                                          decoration: BoxDecoration(
                                            color: AppTheme.card2,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          width: 90,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: AppTheme.card2,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          width: 180,
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: AppTheme.card2,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else if (state.roomsError != null)
                          Padding(
                            padding: const EdgeInsets.all(36),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.cloud_off,
                                  size: 56,
                                  color: AppTheme.gold,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Rooms could not load',
                                  style: AppTheme.display(16),
                                ),
                                Text(
                                  state.roomsError!,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.body(
                                    13,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (rooms.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(36),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.mic,
                                  size: 56,
                                  color: AppTheme.gold,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No rooms here yet',
                                  style: AppTheme.display(16),
                                ),
                                Text(
                                  state.homeTab == 'My'
                                      ? 'Follow hosts or create your first room.'
                                      : 'No live rooms yet. Create the first room.',
                                  style: AppTheme.body(
                                    13,
                                    color: AppTheme.muted,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton(
                                  onPressed: () => showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => const CreateRoomSheet(),
                                  ),
                                  child: const Text('Create room'),
                                ),
                              ],
                            ),
                          )
                        else
                          ...rooms.map(
                            (r) => RoomCard(
                              room: r,
                              showVideoBadge: state.homeTab == 'Video',
                            ),
                          ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: InkWell(
                      onTap: () => _luckyBag(context, state),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 58,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD54F), Color(0xFFD92323)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppTheme.cardShadow,
                          border: Border.all(
                            color: const Color(0xFFFFD54F),
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.card_giftcard,
                          size: 28,
                          color: AppTheme.darkText,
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
    );
  }
}
