import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../profile/user_profile_screen.dart';
import '../room/room_screen.dart';

class RankingsScreen extends StatelessWidget {
  const RankingsScreen({super.key});

  static const List<Color> _medalColors = [
    Color(0xFFD9A514),
    Color(0xFF9AA0A6),
    Color(0xFFCD7F32),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final factor =
        {'Daily': 0.15, 'Weekly': 1.0, 'Monthly': 4.2}[state.rankPeriod] ?? 1.0;
    final values = {
      'Wealth': [
        982400,
        745300,
        610800,
        498200,
        377900,
        301500,
        254000,
        198600,
        150300,
        121900,
      ],
      'Charm': [
        1120000,
        940000,
        805000,
        690000,
        540000,
        430000,
        350000,
        281000,
        226000,
        183000,
      ],
      'CP': [
        860000,
        720000,
        610000,
        498000,
        402000,
        330000,
        264000,
        205000,
        164000,
        129000,
      ],
      'Hosts': [
        1450000,
        1210000,
        980000,
        812000,
        640000,
        512000,
        401000,
        333000,
        270000,
        211000,
      ],
      'Rooms': [320000, 284000, 251000, 199000, 171000, 140000, 118000, 96000],
    }[state.rankTab]!;
    final podiumOrder = [1, 0, 2];
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text('Rankings', style: AppTheme.display(22)),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(
                children: ['Wealth', 'Charm', 'CP', 'Hosts', 'Rooms'].map((t) {
                  final selected = state.rankTab == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      onTap: () => state.setRankTab(t),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected ? AppTheme.goldGradient : null,
                          color: selected ? null : Colors.white,
                          border: Border.all(
                            color: selected
                                ? Colors.transparent
                                : AppTheme.line,
                          ),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: selected ? AppTheme.cardShadow : null,
                        ),
                        child: Text(
                          t,
                          style: AppTheme.body(
                            13,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? AppTheme.darkText
                                : AppTheme.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(
                children: ['Daily', 'Weekly', 'Monthly'].map((p) {
                  final selected = state.rankPeriod == p;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => state.setRankPeriod(p),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.champagne : Colors.white,
                          border: Border.all(
                            color: selected ? AppTheme.gold : AppTheme.line,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          p,
                          style: AppTheme.body(
                            12,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? AppTheme.darkGold
                                : AppTheme.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            if (state.rankPeriod == 'Weekly')
              Container(
                margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.emoji_events, color: AppTheme.darkText),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weekly ranking rewards',
                            style: AppTheme.body(
                              14,
                              weight: FontWeight.w800,
                              color: AppTheme.darkText,
                            ),
                          ),
                          Text(
                            'Climb the leaderboard and claim 500 coins.',
                            style: AppTheme.body(12, color: AppTheme.darkText),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: state.weeklyRankingRewardClaimed
                          ? null
                          : () {
                              state.claimWeeklyRankingReward();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Weekly reward claimed: +500 coins',
                                  ),
                                ),
                              );
                            },
                      child: Text(
                        state.weeklyRankingRewardClaimed ? 'Claimed' : 'Claim',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: podiumOrder.map((i) {
                  final isFirst = i == 0;
                  final v = values[i];
                  String name;
                  dynamic user;
                  if (state.rankTab == 'Rooms') {
                    final r = MockData.rooms()[i];
                    name = r.title;
                    user = state.userById(r.hostId);
                  } else if (state.rankTab == 'CP') {
                    final u = state.users[i % state.users.length];
                    final partner = state.users[(i + 5) % state.users.length];
                    name = '${u.name} + ${partner.name}';
                    user = u;
                  } else {
                    final u = state
                        .users[(i + (state.rankTab == 'Hosts' ? 1 : 0)) % 12];
                    name = u.name;
                    user = u;
                  }
                  return Expanded(
                    child: InkWell(
                      onTap: () {
                        if (state.rankTab == 'Rooms') {
                          final r = MockData.rooms()[i];
                          state.enterRoom(r.id);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RoomScreen(),
                            ),
                          );
                        } else {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  UserProfileScreen(userId: user.id),
                            ),
                          );
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        padding: EdgeInsets.fromLTRB(
                          4,
                          14,
                          4,
                          isFirst ? 24 : 14,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(
                            color: isFirst ? AppTheme.gold : AppTheme.line,
                            width: isFirst ? 1.5 : 1,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Column(
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _medalColors[i],
                                      width: 2.5,
                                    ),
                                  ),
                                  child: AvatarWidget(
                                    user: user,
                                    size: isFirst ? 58 : 46,
                                  ),
                                ),
                                Positioned(
                                  bottom: -2,
                                  child: Container(
                                    width: 22,
                                    height: 22,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _medalColors[i],
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      '${i + 1}',
                                      style: AppTheme.body(
                                        11,
                                        weight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(13, weight: FontWeight.w800),
                            ),
                            Text(
                              state.formatNumber((v * factor).round()),
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w700,
                                color: AppTheme.darkGold,
                              ),
                            ),
                            Text(
                              '#${i + 1}',
                              style: AppTheme.body(12, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: values.length - 3,
                itemBuilder: (_, i) =>
                    _rowFor(context, state, values, factor, i + 3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rowFor(
    BuildContext context,
    AppState state,
    List<int> values,
    double factor,
    int i,
  ) {
    final v = values[i];
    if (state.rankTab == 'Rooms') {
      final room = MockData.rooms()[i];
      return _rankRow(
        context,
        room.title,
        'ID ${room.id}',
        v,
        factor,
        state.userById(room.hostId),
        () {
          state.enterRoom(room.id);
          Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
        },
        i + 1,
      );
    }
    if (state.rankTab == 'CP') {
      final user = state.users[i % state.users.length];
      final partner = state.users[(i + 5) % state.users.length];
      return _rankRow(
        context,
        '${user.name} + ${partner.name}',
        'CP relation',
        v,
        factor,
        user,
        () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => UserProfileScreen(userId: user.id)),
        ),
        i + 1,
      );
    }
    final user = state.users[(i + (state.rankTab == 'Hosts' ? 1 : 0)) % 12];
    return _rankRow(
      context,
      user.name,
      'Lv ${user.level}',
      v,
      factor,
      user,
      () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => UserProfileScreen(userId: user.id)),
      ),
      i + 1,
    );
  }

  Widget _rankRow(
    BuildContext context,
    String name,
    String sub,
    int value,
    double factor,
    dynamic user,
    VoidCallback? onTap,
    int rank,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 22,
                child: Text(
                  '$rank',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w800,
                    color: AppTheme.muted,
                  ),
                ),
              ),
              AvatarWidget(user: user, size: 40),
            ],
          ),
          title: Text(name, style: AppTheme.body(14, weight: FontWeight.w700)),
          subtitle: Text(sub, style: AppTheme.body(12, color: AppTheme.muted)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.monetization_on, size: 15, color: AppTheme.gold),
              const SizedBox(width: 4),
              Text(
                context.read<AppState>().formatNumber((value * factor).round()),
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w800,
                  color: AppTheme.darkGold,
                ),
              ),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
