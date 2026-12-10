import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';

class FamilyRankingScreen extends StatelessWidget {
  const FamilyRankingScreen({super.key});

  static const List<Color> _medalColors = [
    Color(0xFFD9A514),
    Color(0xFF9AA0A6),
    Color(0xFFCD7F32),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final families = MockData.familyRanking;
    final podiumWidth = ((MediaQuery.sizeOf(context).width - 36) / 3).clamp(
      84.0,
      104.0,
    );
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFB71C1C), Color(0xFF7A0E18), Color(0xFF3D050A)],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Family Ranking This Month',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(
                          17,
                        ).copyWith(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.white),
                      onPressed: () => _searchFamilies(context, state),
                    ),
                    IconButton(
                      icon: const Icon(Icons.help, color: Colors.white),
                      onPressed: () => _infoDialog(
                        context,
                        'Family ranking',
                        'Families earn points from gifts, room activity and member participation. Rankings reset every month.',
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () => _rewardsSheet(context),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.emoji_events,
                              size: 14,
                              color: AppTheme.darkText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Rewards',
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w800,
                                color: AppTheme.darkText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [1, 0, 2].map((i) {
                  final f = families[i];
                  final isFirst = i == 0;
                  final user = state.users[(i + 2) % state.users.length];
                  return Container(
                    width: podiumWidth,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: EdgeInsets.fromLTRB(8, 14, 8, isFirst ? 26 : 14),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFFD54F),
                        width: isFirst ? 2 : 1.2,
                      ),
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
                                size: isFirst ? 56 : 46,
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
                        const SizedBox(height: 8),
                        Text(
                          f['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          state.formatNumber(f['score'] as int),
                          style: AppTheme.body(
                            11,
                            weight: FontWeight.w700,
                            color: const Color(0xFFFFD54F),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF4A060D),
                    border: Border(
                      top: BorderSide(color: Color(0xFFFFD54F), width: 2),
                    ),
                  ),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    itemCount: families.length - 3,
                    itemBuilder: (_, i) {
                      final f = families[i + 3];
                      final user = state.users[(i + 5) % state.users.length];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.10),
                          border: Border.all(
                            color: const Color(
                              0xFFFFD54F,
                            ).withValues(alpha: 0.55),
                          ),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            leading: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 24,
                                  child: Text(
                                    '${i + 4}',
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w800,
                                      color: const Color(0xFFFFD54F),
                                    ),
                                  ),
                                ),
                                AvatarWidget(user: user, size: 40),
                              ],
                            ),
                            title: Text(
                              f['name'] as String,
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            subtitle: Text(
                              '${f['members']} members',
                              style: AppTheme.body(12, color: Colors.white70),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on,
                                  size: 15,
                                  color: AppTheme.gold,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  state.formatNumber(f['score'] as int),
                                  style: AppTheme.body(
                                    13,
                                    weight: FontWeight.w800,
                                    color: const Color(0xFFFFD54F),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Container(
                color: const Color(0xFF8E1B1B),
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => _myFamilySheet(context, state),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5C0E0E),
                      foregroundColor: const Color(0xFFFFD54F),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      'Sweet Family  •  My Family',
                      style: AppTheme.body(
                        14,
                        weight: FontWeight.w800,
                        color: const Color(0xFFFFD54F),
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

  void _searchFamilies(BuildContext context, AppState state) {
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              final results = MockData.familyRanking
                  .where(
                    (family) => (family['name'] as String)
                        .toLowerCase()
                        .contains(query.trim().toLowerCase()),
                  )
                  .toList();
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Search families', style: AppTheme.display(20)),
                    const SizedBox(height: 14),
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Family name',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) => setSheetState(() => query = value),
                    ),
                    const SizedBox(height: 12),
                    if (results.isEmpty)
                      Text(
                        'No families found.',
                        style: AppTheme.body(14, color: AppTheme.muted),
                      )
                    else
                      for (final family in results)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            backgroundColor: AppTheme.champagne,
                            child: Icon(
                              Icons.family_restroom,
                              color: AppTheme.darkGold,
                            ),
                          ),
                          title: Text(
                            family['name'] as String,
                            style: AppTheme.body(15, weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${family['members']} members • ${state.formatNumber(family['score'] as int)} points',
                            style: AppTheme.body(12, color: AppTheme.muted),
                          ),
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            _infoDialog(
                              context,
                              family['name'] as String,
                              '${family['members']} members\n${state.formatNumber(family['score'] as int)} points this month',
                            );
                          },
                        ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _rewardsSheet(BuildContext context) {
    const rewards = [
      ['Rank 1', 'Gold family frame + 10,000 coins'],
      ['Rank 2', 'Silver family frame + 5,000 coins'],
      ['Rank 3', 'Bronze family frame + 2,500 coins'],
      ['Top 10', 'Family badge for one month'],
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Family rewards', style: AppTheme.display(20)),
              const SizedBox(height: 12),
              for (final reward in rewards)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.emoji_events, color: AppTheme.gold),
                  title: Text(
                    reward[0],
                    style: AppTheme.body(15, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    reward[1],
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _myFamilySheet(BuildContext context, AppState state) {
    final family = MockData.familyRanking.first;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Family', style: AppTheme.display(20)),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: AppTheme.champagne,
                  child: Icon(Icons.family_restroom, color: AppTheme.darkGold),
                ),
                title: Text(
                  family['name'] as String,
                  style: AppTheme.body(16, weight: FontWeight.w800),
                ),
                subtitle: Text(
                  'Rank 1 • ${family['members']} members • ${state.formatNumber(family['score'] as int)} points',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Keep sending gifts and joining family rooms to protect the top rank.',
                style: AppTheme.body(14, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _infoDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: Text(title, style: AppTheme.display(18)),
        content: Text(body, style: AppTheme.body(14, color: AppTheme.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close', style: TextStyle(color: AppTheme.gold)),
          ),
        ],
      ),
    );
  }
}
