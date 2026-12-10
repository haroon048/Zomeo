import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../profile/user_profile_screen.dart';
import '../rankings/family_ranking_screen.dart';
import '../room/room_screen.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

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
  static const List<List<Object>> _members = [
    [13, 'Leader', 98240],
    [1, 'Admin', 76400],
    [7, 'Admin', 61150],
    [5, 'Elite', 48900],
    [14, 'Elite', 37250],
    [3, 'Member', 21800],
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final colors = _backgrounds[state.familyBgIndex % _backgrounds.length];
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Family / Clan', style: AppTheme.display(20)),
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
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 62,
                      height: 62,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.gold2, width: 2),
                      ),
                      child: const Icon(
                        Icons.shield,
                        size: 34,
                        color: AppTheme.gold2,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sweet Family',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.display(
                              24,
                            ).copyWith(color: Colors.white),
                          ),
                          Text(
                            'Clan Lv 8  •  Rank #1 this month',
                            style: AppTheme.body(
                              12,
                              weight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                          Text(
                            state.familyJoined
                                ? 'You are a member'
                                : 'You have not joined yet',
                            style: AppTheme.body(
                              12,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _stat(state, '128', 'Members'),
                    _stat(
                      state,
                      state.formatCompact(state.familyPoints),
                      'Points',
                    ),
                    _stat(state, '36', 'Online'),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Weekly clan goal',
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: 0.72,
                    minHeight: 9,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation(AppTheme.gold2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '72% complete — gifts and room activity add clan points.',
                  style: AppTheme.body(
                    11,
                    color: Colors.white.withValues(alpha: 0.88),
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
                  label: state.familyCheckedIn
                      ? 'Checked in'
                      : 'Daily check-in',
                  onPressed: state.familyJoined && !state.familyCheckedIn
                      ? () {
                          state.checkInFamily();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Clan check-in complete: +100 points',
                              ),
                            ),
                          );
                        }
                      : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GoldButton(
                  label: state.clanSummoned ? 'Summon sent' : 'Clan summon',
                  ghost: true,
                  onPressed: state.familyJoined && !state.clanSummoned
                      ? () {
                          state.summonClan();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Clan summon saved locally. Push delivery needs backend.',
                              ),
                            ),
                          );
                        }
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GoldButton(
                  label: 'Family room',
                  ghost: true,
                  onPressed: () {
                    state.enterRoom('615626');
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RoomScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GoldButton(
                  label: state.familyJoined ? 'Leave family' : 'Join family',
                  ghost: true,
                  onPressed: () => state.toggleFamilyMembership(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text('Clan page background', style: AppTheme.display(16)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _backgroundNames.asMap().entries.map((entry) {
                final selected = state.familyBgIndex == entry.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: selected,
                    selectedColor: AppTheme.gold2,
                    backgroundColor: AppTheme.card,
                    side: BorderSide(
                      color: selected ? AppTheme.gold : AppTheme.line,
                    ),
                    onSelected: (_) => state.setFamilyBackground(entry.key),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card,
              border: Border.all(color: AppTheme.line),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.campaign, color: AppTheme.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Clan announcement',
                        style: AppTheme.body(14, weight: FontWeight.w800),
                      ),
                      Text(
                        'Family night every Friday at 9 PM. Be kind, support hosts, and keep the room clean.',
                        style: AppTheme.body(12, color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Top clan members', style: AppTheme.display(16)),
          const SizedBox(height: 8),
          ..._members.asMap().entries.map((entry) {
            final id = entry.value[0] as int;
            final user = state.userById(id);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppTheme.card,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: AvatarWidget(user: user, size: 42),
                  title: Text(
                    user.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(14, weight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${entry.value[1]}  •  Lv ${user.level}',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  trailing: Text(
                    state.formatNumber(entry.value[2] as int),
                    style: AppTheme.body(
                      12,
                      weight: FontWeight.w800,
                      color: AppTheme.darkGold,
                    ),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => UserProfileScreen(userId: id),
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _stat(AppState state, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.display(18).copyWith(color: Colors.white),
          ),
          Text(
            label,
            style: AppTheme.body(
              11,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
