import 'dart:async';
import 'dart:math' as math;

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

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  Timer? _rotateTimer;
  late final AnimationController _fx;
  int _rotateIndex = 0;

  @override
  void initState() {
    super.initState();
    _fx = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) context.read<AppState>().nextBanner();
    });
    _rotateTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (mounted) setState(() => _rotateIndex = (_rotateIndex + 1) % 4);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _rotateTimer?.cancel();
    _fx.dispose();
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
          colors: [Color(0xFF7A4A00), Color(0xFFB8860B), Color(0xFF5C3200)],
        );
      case 'charm':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFC4002B), Color(0xFFE51B23), Color(0xFF8F0018)],
        );
      case 'cp':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD81B8C), Color(0xFF9B1B9E), Color(0xFF6D0F6E)],
        );
      case 'room':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B7A43), Color(0xFF12A15C), Color(0xFF065C30)],
        );
      case 'lucky':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF7B2FF7), Color(0xFF9D4EDD), Color(0xFF5A189A)],
        );
      default:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB4001E), Color(0xFFE51B23), Color(0xFF7A0012)],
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

  Widget _rotatingCard(BuildContext context, AppState state) {
    final kinds = ['wealth', 'charm', 'room', 'lucky'];
    final kind = kinds[_rotateIndex % kinds.length];
    Widget card;
    if (kind == 'room') {
      final rooms = [...state.homeRoomList()]
        ..sort((a, b) => b.coins.compareTo(a.coins));
      final top = rooms.firstOrNull;
      card = _rankingCard(
        kind: 'room',
        title: 'Room',
        badge: top == null ? 'ROOMS' : 'TOP 1',
        subtitle: top == null
            ? 'No rooms yet'
            : '${top.title}\n${state.formatNumber(top.coins)} gift coins',
        icon: Icons.meeting_room,
        onTap: () {
          state.setRankTab('Rooms');
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const RankingsScreen()));
        },
      );
    } else {
      final field = kind == 'wealth' ? 'totalGiftSent' : 'totalGiftReceived';
      card = StreamBuilder<List<WalletModel>>(
        stream: state.economyService.rankingStream(field),
        builder: (context, snapshot) {
          final top = snapshot.data?.firstOrNull;
          final title = kind == 'wealth'
              ? 'Wealth'
              : kind == 'charm'
              ? 'Charm'
              : 'Lucky gift';
          return _rankingCard(
            kind: kind,
            title: title,
            badge: top == null ? 'RANKINGS' : 'TOP 1',
            subtitle: snapshot.hasError
                ? 'Could not load'
                : !snapshot.hasData
                ? 'Loading...'
                : top == null
                ? 'No gifts yet'
                : '${top.nickname}\n${state.formatNumber(kind == 'wealth' ? top.totalGiftSent : top.totalGiftReceived)} coins ${kind == 'wealth' ? 'sent' : 'received'}',
            icon: kind == 'wealth'
                ? Icons.emoji_events
                : kind == 'charm'
                ? Icons.favorite
                : Icons.card_giftcard,
            onTap: () {
              state.setRankTab(kind == 'wealth' ? 'Wealth' : 'Charm');
              Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const RankingsScreen()));
            },
          );
        },
      );
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 550),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(anim),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(kind), child: card),
    );
  }

  Widget _rankingCards(BuildContext context, AppState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: _rotatingCard(context, state)),
          const SizedBox(width: 8),
          Expanded(
            child: _rankingCard(
              kind: 'cp',
              title: 'CP',
              badge: 'TOP 1',
              subtitle: 'CP rankings\ncoming soon',
              icon: Icons.favorite,
              onTap: () {
                state.setRankTab('CP');
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RankingsScreen()),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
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
                      badge: 'TOP 1',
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
    final radius = BorderRadius.circular(16);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: SizedBox(
          height: 128 * textScale.clamp(1, 1.3),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(child: CustomPaint(painter: _WingPainter())),
              Positioned(
                left: 9,
                right: 9,
                top: 4,
                bottom: 0,
                child: Ink(
                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
                  decoration: BoxDecoration(
                    gradient: _cardGradient(kind),
                    borderRadius: radius,
                    border: Border.all(color: AppTheme.gold2, width: 2),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTheme.display(13.5, color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Icon(icon, size: 20, color: AppTheme.deepRed),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.gold2,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badge,
                          maxLines: 1,
                          style: AppTheme.body(
                            8,
                            weight: FontWeight.w800,
                            color: AppTheme.darkText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          9.5,
                          weight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                      ),
                    ],
                  ),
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
                children: ['My', 'Popular', 'New'].map((t) {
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
                  if (state.animationsOn)
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _fx,
                        builder: (_, __) {
                          final x = -1.4 + 2.8 * ((_fx.value * 3) % 1);
                          return Transform.translate(
                            offset: Offset(x * 220, 0),
                            child: Transform.rotate(
                              angle: 0.45,
                              child: Center(
                                child: Container(
                                  width: 76,
                                  height: 260,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.white.withValues(alpha: 0),
                                        Colors.white.withValues(alpha: 0.55),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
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

  /// Banner/notice set from the Global Manager Panel. Shown only
  /// while the panel has it switched on with some text.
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
                        // Real refresh: resubscribe the live room/profile
                        // streams instead of only showing a spinner.
                        state.startBackendSync();
                        await Future.delayed(const Duration(milliseconds: 600));
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Refreshed')),
                          );
                        }
                      },
                      // Builder list: only visible room cards are
                      // built, instead of every room at once on open.
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount:
                            (state.appConfig.hasBanner ? 1 : 0) +
                            3 +
                            (state.homeLoading || state.roomsLoading
                                ? _loadingRooms().length
                                : rooms.isEmpty || state.roomsError != null
                                ? 1
                                : rooms.length) +
                            1,
                        itemBuilder: (context, index) {
                          var i = index;
                          if (state.appConfig.hasBanner) {
                            if (i == 0) return _panelNotice(state);
                            i--;
                          }
                          if (i == 0) return _promoBanner(state, banner);
                          if (i == 1) return _rankingCards(context, state);
                          if (i == 2) return _countryChips(state);
                          i -= 3;
                          if (state.homeLoading || state.roomsLoading) {
                            final loading = _loadingRooms();
                            if (i < loading.length) return loading[i];
                            return const SizedBox(height: 92);
                          }
                          if (state.roomsError != null) {
                            if (i == 0) {
                              return ProEmptyState(
                                compact: true,
                                icon: Icons.cloud_off_outlined,
                                title: 'Rooms could not load',
                                subtitle: state.roomsError!,
                              );
                            }
                            return const SizedBox(height: 92);
                          }
                          if (rooms.isEmpty) {
                            if (i == 0) {
                              return ProEmptyState(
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
                              );
                            }
                            return const SizedBox(height: 92);
                          }
                          if (i < rooms.length) {
                            return RoomCard(room: rooms[i]);
                          }
                          return const SizedBox(height: 92);
                        },
                      ),
                    ),
                    if (state.animationsOn)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: AnimatedBuilder(
                            animation: _fx,
                            builder: (_, __) => CustomPaint(
                              painter: PremiumBalloonPainter(_fx.value),
                            ),
                          ),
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

class _WingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFE082), Color(0xFFD4A017), Color(0xFFFFC94D)],
      ).createShader(Offset.zero & size);
    for (final dir in [-1.0, 1.0]) {
      final cx = size.width / 2;
      for (var i = 0; i < 3; i++) {
        final y = size.height * (0.34 + i * 0.13);
        final len = size.width * (0.42 - i * 0.04);
        final path = Path()
          ..moveTo(cx + dir * 26, y)
          ..quadraticBezierTo(
            cx + dir * len * 0.72,
            y - 13 + i * 4,
            cx + dir * len,
            y + 3 + i * 5,
          )
          ..quadraticBezierTo(
            cx + dir * len * 0.66,
            y + 10 + i * 3,
            cx + dir * 26,
            y + 11,
          )
          ..close();
        canvas.drawPath(path, gold);
      }
    }
  }

  @override
  bool shouldRepaint(_WingPainter old) => false;
}

/// Premium metallic balloons drifting over the home screen.
///
/// Mature luxury look for an earning platform: glossy gold, champagne,
/// ruby, emerald and sapphire balloons with radial-gradient sheen, rim
/// light, curling ribbons, twinkling sparkles and elegant metallic
/// confetti. Motion is slow and smooth, with depth parallax and soft
/// fade in/out so nothing pops at the edges.
class PremiumBalloonPainter extends CustomPainter {
  final double t;
  const PremiumBalloonPainter(this.t);

  // Metallic palettes: [specular, light, base, deep, edge].
  static const _palettes = <List<Color>>[
    // Imperial gold
    [
      Color(0xFFFFF6D8),
      Color(0xFFFFD34D),
      Color(0xFFE8A317),
      Color(0xFFB97A0E),
      Color(0xFF7A4E04),
    ],
    // Champagne
    [
      Color(0xFFFFFBF0),
      Color(0xFFF7E3BC),
      Color(0xFFE8C88A),
      Color(0xFFBE9450),
      Color(0xFF8A6830),
    ],
    // Ruby
    [
      Color(0xFFFFE3E8),
      Color(0xFFE85D8A),
      Color(0xFFA4133C),
      Color(0xFF7E0C2E),
      Color(0xFF4E0619),
    ],
    // Emerald
    [
      Color(0xFFE0FFF2),
      Color(0xFF3ECF97),
      Color(0xFF0B8A5F),
      Color(0xFF066647),
      Color(0xFF033D2A),
    ],
    // Sapphire
    [
      Color(0xFFE3F0FF),
      Color(0xFF5B93E6),
      Color(0xFF174EA6),
      Color(0xFF123E85),
      Color(0xFF0A2654),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    _paintConfetti(canvas, size);
    // Far layer first (small, soft), then near layer (large, glossy).
    for (var i = 0; i < 11; i++) {
      _paintBalloon(canvas, size, i);
    }
    _paintSparkles(canvas, size);
  }

  void _paintBalloon(Canvas canvas, Size size, int i) {
    final seed = (i * 0.6180339887) % 1.0;
    final drift = (t + seed) % 1.0;
    final far = i % 3 == 0;
    final sway = math.sin(t * 4 * math.pi + i * 1.93) * (far ? 7 : 13);
    final x = size.width * (0.06 + ((seed * 7.31) % 0.88)) + sway;
    final y = size.height * (1.10 - drift * 1.26);
    final r = (far ? 15.0 : 22.0) + (i % 4) * (far ? 2.0 : 3.6);
    // Soft fade at the top and bottom edges of the journey.
    final fade = math.min(1.0, math.min(drift, 1 - drift) * 7);
    final alpha = (far ? 0.55 : 0.95) * fade;
    if (alpha <= 0.01) return;
    final palette = _palettes[i % _palettes.length];
    final tilt = math.sin(t * 4 * math.pi + i * 1.93 + 0.6) * 0.05;

    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(tilt);
    if (far) {
      canvas.saveLayer(
        Rect.fromCircle(center: Offset.zero, radius: r * 2.4),
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }

    final body = _balloonPath(r);
    final bounds = Rect.fromCenter(
      center: Offset(0, -r * 0.08),
      width: r * 1.72,
      height: r * 2.2,
    );
    // Soft drop shadow for depth.
    canvas.drawPath(
      body.shift(Offset(r * 0.10, r * 0.16)),
      Paint()
        ..color = palette[4].withValues(alpha: 0.28 * alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.22),
    );
    // Glossy metallic body: radial gradient lit from the upper left.
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.38, -0.48),
          radius: 1.02,
          colors: [
            palette[0].withValues(alpha: alpha),
            palette[1].withValues(alpha: alpha),
            palette[2].withValues(alpha: alpha),
            palette[3].withValues(alpha: alpha),
            palette[4].withValues(alpha: alpha),
          ],
          stops: const [0, 0.16, 0.42, 0.8, 1],
        ).createShader(bounds),
    );
    canvas.save();
    canvas.clipPath(body);
    // Vertical sheen band, like light wrapping a foil balloon.
    canvas.drawRect(
      Rect.fromLTWH(-r * 0.62, -r * 1.2, r * 0.34, r * 2.4),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.38 * alpha),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(-r * 0.62, -r * 1.2, r * 0.34, r * 2.4)),
    );
    // Foil panel seams curving from crown to knot.
    for (var k = -2; k <= 2; k++) {
      if (k == 0) continue;
      final seam = Path()
        ..moveTo(k * r * 0.14, -r * 1.08)
        ..quadraticBezierTo(k * r * 0.52, -r * 0.1, k * r * 0.1, r * 0.98);
      canvas.drawPath(
        seam,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = (k.isOdd ? Colors.white : palette[4]).withValues(
            alpha: (k.isOdd ? 0.16 : 0.12) * alpha,
          ),
      );
    }
    // Specular highlight.
    canvas.save();
    canvas.translate(-r * 0.34, -r * 0.52);
    canvas.rotate(-0.5);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 0.42, height: r * 0.78),
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                Colors.white.withValues(alpha: 0.95 * alpha),
                Colors.white.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCenter(
                center: Offset.zero,
                width: r * 0.42,
                height: r * 0.78,
              ),
            ),
    );
    canvas.restore();
    // Bounce light along the lower right rim.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(r * 0.42, r * 0.52),
        width: r * 0.9,
        height: r * 0.7,
      ),
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                palette[1].withValues(alpha: 0.55 * alpha),
                palette[1].withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCenter(
                center: Offset(r * 0.42, r * 0.52),
                width: r * 0.9,
                height: r * 0.7,
              ),
            ),
    );
    canvas.restore();
    // Rim light edge.
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.85 * alpha),
            palette[1].withValues(alpha: 0.25 * alpha),
            palette[4].withValues(alpha: 0.7 * alpha),
          ],
        ).createShader(bounds),
    );
    // Knot with a gold collar.
    final knot = Path()
      ..moveTo(-r * 0.16, r * 0.98)
      ..lineTo(r * 0.16, r * 0.98)
      ..lineTo(r * 0.07, r * 1.22)
      ..lineTo(-r * 0.07, r * 1.22)
      ..close();
    canvas.drawPath(
      knot,
      Paint()
        ..shader = LinearGradient(
          colors: [
            palette[3].withValues(alpha: alpha),
            palette[1].withValues(alpha: alpha),
            palette[4].withValues(alpha: alpha),
          ],
        ).createShader(Rect.fromLTWH(-r * 0.16, r * 0.98, r * 0.32, r * 0.24)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(0, r * 1.0),
          width: r * 0.4,
          height: r * 0.13,
        ),
        Radius.circular(r * 0.06),
      ),
      Paint()
        ..shader =
            const LinearGradient(
              colors: [Color(0xFF8A6830), Color(0xFFFFE082), Color(0xFF8A6830)],
            ).createShader(
              Rect.fromCenter(
                center: Offset(0, r * 1.0),
                width: r * 0.4,
                height: r * 0.13,
              ),
            ),
    );
    _paintRibbon(canvas, r, palette, alpha, i);
    if (far) canvas.restore();
    canvas.restore();
  }

  Path _balloonPath(double r) {
    return Path()
      ..moveTo(0, -r * 1.12)
      ..cubicTo(r * 0.78, -r * 1.12, r * 0.9, -r * 0.42, r * 0.82, r * 0.12)
      ..cubicTo(r * 0.72, r * 0.72, r * 0.34, r * 0.98, 0, r * 1.02)
      ..cubicTo(-r * 0.34, r * 0.98, -r * 0.72, r * 0.72, -r * 0.82, r * 0.12)
      ..cubicTo(-r * 0.9, -r * 0.42, -r * 0.78, -r * 1.12, 0, -r * 1.12)
      ..close();
  }

  /// Elegant curling ribbon under the knot, gently waving.
  void _paintRibbon(
    Canvas canvas,
    double r,
    List<Color> palette,
    double alpha,
    int i,
  ) {
    final wave = math.sin(t * 4 * math.pi + i * 2.4);
    final ribbon = Path()..moveTo(0, r * 1.22);
    ribbon.cubicTo(
      r * (0.55 + wave * 0.12),
      r * 1.55,
      -r * (0.5 - wave * 0.12),
      r * 1.95,
      r * 0.28,
      r * 2.45,
    );
    ribbon.cubicTo(r * 0.75, r * 2.85, r * 0.1, r * 3.15, -r * 0.22, r * 3.35);
    final bounds = Rect.fromLTWH(-r * 0.8, r * 1.2, r * 1.6, r * 2.3);
    canvas.drawPath(
      ribbon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.22
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette[1].withValues(alpha: alpha),
            palette[2].withValues(alpha: 0.85 * alpha),
            palette[3].withValues(alpha: 0.35 * alpha),
          ],
        ).createShader(bounds),
    );
    // Thin bright edge down the ribbon centre.
    canvas.drawPath(
      ribbon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.045
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.5 * alpha),
    );
  }

  /// Small metallic confetti pieces, slowly tumbling.
  void _paintConfetti(Canvas canvas, Size size) {
    for (var i = 0; i < 16; i++) {
      final seed = (i * 0.7548776662) % 1.0;
      final drift = (t + seed) % 1.0;
      final x =
          size.width * (0.04 + ((seed * 9.17) % 0.92)) +
          math.sin(t * 4 * math.pi + i * 2.1) * 10;
      final y = size.height * (1.06 - drift * 1.18);
      final fade = math.min(1.0, math.min(drift, 1 - drift) * 8);
      final palette = _palettes[(i * 2 + 1) % _palettes.length];
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(t * 2 * math.pi * (i.isEven ? 1 : -1) + i * 1.3);
      final w = 7.0 + (i % 3) * 2.0;
      final flip = 0.35 + 0.65 * math.sin(t * 6 * math.pi + i).abs();
      if (i % 4 == 3) {
        // Diamond piece.
        final diamond = Path()
          ..moveTo(0, -w * 0.7)
          ..lineTo(w * 0.5 * flip, 0)
          ..lineTo(0, w * 0.7)
          ..lineTo(-w * 0.5 * flip, 0)
          ..close();
        canvas.drawPath(
          diamond,
          Paint()
            ..shader = LinearGradient(
              colors: [
                palette[1].withValues(alpha: 0.9 * fade),
                palette[3].withValues(alpha: 0.9 * fade),
              ],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: w)),
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: w,
              height: w * 0.42 * flip,
            ),
            const Radius.circular(1.5),
          ),
          Paint()
            ..shader = LinearGradient(
              colors: [
                palette[0].withValues(alpha: 0.95 * fade),
                palette[2].withValues(alpha: 0.95 * fade),
                palette[4].withValues(alpha: 0.95 * fade),
              ],
            ).createShader(Rect.fromCircle(center: Offset.zero, radius: w)),
        );
      }
      canvas.restore();
    }
  }

  /// Twinkling four-point sparkles.
  void _paintSparkles(Canvas canvas, Size size) {
    for (var i = 0; i < 18; i++) {
      final seed = (i * 0.3819660112) % 1.0;
      final drift = (t + seed) % 1.0;
      final x = size.width * (0.03 + ((seed * 11.31) % 0.94));
      final y = size.height * (1.04 - drift * 1.14);
      final twinkle = 0.5 + 0.5 * math.sin(t * 8 * math.pi + i * 2.7);
      final fade = math.min(1.0, math.min(drift, 1 - drift) * 8);
      final s = (3.0 + (i % 3) * 1.6) * (0.6 + twinkle * 0.7);
      final gold = i % 3 != 2;
      final color = (gold ? const Color(0xFFFFD968) : Colors.white).withValues(
        alpha: (0.25 + twinkle * 0.65) * fade,
      );
      final star = Path()
        ..moveTo(0, -s)
        ..quadraticBezierTo(s * 0.14, -s * 0.14, s, 0)
        ..quadraticBezierTo(s * 0.14, s * 0.14, 0, s)
        ..quadraticBezierTo(-s * 0.14, s * 0.14, -s, 0)
        ..quadraticBezierTo(-s * 0.14, -s * 0.14, 0, -s)
        ..close();
      canvas.save();
      canvas.translate(x, y);
      canvas.drawPath(
        star,
        Paint()
          ..color = color
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6),
      );
      canvas.drawCircle(
        Offset.zero,
        s * 0.16,
        Paint()..color = Colors.white.withValues(alpha: 0.9 * fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(PremiumBalloonPainter old) => old.t != t;
}
