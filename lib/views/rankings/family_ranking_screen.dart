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
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8E1B1B), Color(0xFF5C0E0E), Color(0xFFF6F3FA)],
            stops: [0.0, 0.55, 0.55],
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
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        'Family Ranking This Month',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(17).copyWith(color: Colors.white),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.white),
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Search families'))),
                    ),
                    IconButton(
                      icon: const Icon(Icons.help_outline, color: Colors.white),
                      onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Families earn points from gifts and activity.'))),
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
                      onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Top families win gold frames and coins'))),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.emoji_events, size: 14, color: AppTheme.darkText),
                            const SizedBox(width: 4),
                            Text('Rewards', style: AppTheme.body(12, weight: FontWeight.w800, color: AppTheme.darkText)),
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
                    width: 104,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: EdgeInsets.fromLTRB(8, 14, 8, isFirst ? 26 : 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: isFirst
                            ? [const Color(0xFFF5D76E), const Color(0xFFD9A514)]
                            : [const Color(0xFFFFF3C4), const Color(0xFFE8B923)],
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      border: Border.all(color: AppTheme.gold2, width: 1.5),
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
                                border: Border.all(color: _medalColors[i], width: 2.5),
                              ),
                              child: AvatarWidget(user: user, size: isFirst ? 56 : 46),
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
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                child: Text('${i + 1}', style: AppTheme.body(11, weight: FontWeight.w800, color: Colors.white)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          f['name'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(12, weight: FontWeight.w800),
                        ),
                        Text(
                          state.formatNumber(f['score'] as int),
                          style: AppTheme.body(11, weight: FontWeight.w700, color: AppTheme.darkGold),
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
                    color: AppTheme.bg,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    itemCount: families.length - 3,
                    itemBuilder: (_, i) {
                      final f = families[i + 3];
                      final user = state.users[(i + 5) % state.users.length];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(14)),
                        child: ListTile(
                          leading: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 24,
                                child: Text('${i + 4}', style: AppTheme.body(14, weight: FontWeight.w800, color: AppTheme.muted)),
                              ),
                              AvatarWidget(user: user, size: 40),
                            ],
                          ),
                          title: Text(f['name'] as String, style: AppTheme.body(14, weight: FontWeight.w700)),
                          subtitle: Text('${f['members']} members', style: AppTheme.body(12, color: AppTheme.muted)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.monetization_on, size: 15, color: AppTheme.gold),
                              const SizedBox(width: 4),
                              Text(state.formatNumber(f['score'] as int), style: AppTheme.body(13, weight: FontWeight.w800, color: AppTheme.darkGold)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Container(
                color: AppTheme.bg,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sweet Family: rank 1 this month'))),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.gold,
                      foregroundColor: AppTheme.darkText,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('My Family', style: AppTheme.body(14, weight: FontWeight.w800, color: AppTheme.darkText)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
