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
      return all.where((r) => state.following.contains(r.hostId)).toList();
    }
    if (state.homeTab == 'New') {
      return all.where((r) => r.online < 700).toList();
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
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
                              child: Text(
                                t,
                                style: selected
                                    ? AppTheme.display(20)
                                    : AppTheme.body(
                                        16,
                                        weight: FontWeight.w600,
                                        color: AppTheme.muted,
                                      ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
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
                            margin: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                            height: 132,
                            decoration: BoxDecoration(
                              gradient: AppTheme.bannerGradient,
                              borderRadius: BorderRadius.circular(18),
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
                                  left: 18,
                                  top: 20,
                                  right: 84,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        banner['line1'] ?? '',
                                        style: AppTheme.body(
                                          13,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        banner['line2'] ?? '',
                                        style: AppTheme.display(
                                          26,
                                        ).copyWith(color: AppTheme.gold2),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  right: 16,
                                  top: 0,
                                  bottom: 0,
                                  child: Center(
                                    child: Container(
                                      width: 52,
                                      height: 52,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.goldGradient,
                                        shape: BoxShape.circle,
                                        boxShadow: AppTheme.cardShadow,
                                      ),
                                      child: Text(
                                        banner['go'] ?? 'GO',
                                        style: AppTheme.display(
                                          15,
                                        ).copyWith(color: AppTheme.darkText),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 18,
                                  bottom: 12,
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
                          padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
                          child: Row(
                            children: MockData.rankingCards.map((c) {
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
                                  width: 118,
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    10,
                                    12,
                                    10,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: _cardGradient(kind),
                                    borderRadius: BorderRadius.circular(16),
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
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                c['badge'] ?? '',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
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
                                                          state.users.length],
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
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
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
                                        gradient: isHot && selected
                                            ? AppTheme.goldGradient
                                            : null,
                                        color: isHot
                                            ? (selected
                                                  ? null
                                                  : AppTheme.champagne)
                                            : Colors.white,
                                        border: Border.all(
                                          color: selected
                                              ? AppTheme.gold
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
                                              color: selected
                                                  ? Colors.white
                                                  : AppTheme.orange,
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
                                          const SizedBox(width: 6),
                                          Text(
                                            name,
                                            style: AppTheme.body(
                                              13,
                                              weight: selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: isHot && selected
                                                  ? Colors.white
                                                  : isHot
                                                  ? AppTheme.darkGold
                                                  : selected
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
                        Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 2),
                          child: Center(
                            child: Text(
                              'Pull down to refresh',
                              style: AppTheme.body(12, color: AppTheme.muted),
                            ),
                          ),
                        ),
                        if (state.homeLoading)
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
                                      ? 'Follow hosts to see their rooms here.'
                                      : 'Try another country or tab.',
                                  style: AppTheme.body(
                                    13,
                                    color: AppTheme.muted,
                                  ),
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
                      borderRadius: BorderRadius.circular(28),
                      child: Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          shape: BoxShape.circle,
                          boxShadow: AppTheme.cardShadow,
                          border: Border.all(color: Colors.white, width: 2),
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
