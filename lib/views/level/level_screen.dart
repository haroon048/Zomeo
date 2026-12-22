import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class LevelScreen extends StatelessWidget {
  const LevelScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;
    final need = me.level * 100;
    final perks = [
      ['1-9', 'Bronze frame'],
      ['10-24', 'Silver frame, entry sound'],
      ['25-49', 'Gold frame, room banner'],
      ['50+', 'Champagne frame, custom room theme'],
    ];
    final badges = [
      {'icon': Icons.emoji_events, 'label': 'Top Gifter', 'earned': true},
      {'icon': Icons.mic, 'label': 'Voice Star', 'earned': true},
      {'icon': Icons.favorite, 'label': 'Fan Favorite', 'earned': false},
      {'icon': Icons.star, 'label': 'Room Legend', 'earned': false},
    ];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Level and badges'),
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: AppTheme.bannerGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppTheme.goldGradient,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Lv ${me.level}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${state.xp} / $need XP',
                            style: AppTheme.body(
                              14,
                              weight: FontWeight.w700,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (state.xp / need).clamp(0.0, 1.0),
                        backgroundColor: AppTheme.card.withValues(alpha: 0.4),
                        color: AppTheme.darkGold,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Send gifts and spend time in rooms to earn XP. Each coin spent on gifts gives 1 XP.',
                      style: AppTheme.body(12, color: AppTheme.darkText),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('Badges', style: AppTheme.display(16)),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.85,
                ),
                itemCount: badges.length,
                itemBuilder: (context, i) {
                  final b = badges[i];
                  final earned = b['earned'] as bool;
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.card,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: earned
                                  ? AppTheme.gold.withValues(alpha: 0.15)
                                  : AppTheme.card2,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              b['icon'] as IconData,
                              color: earned ? AppTheme.gold : AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            b['label'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              11,
                              weight: FontWeight.w600,
                              color: earned ? AppTheme.text : AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text('Perks', style: AppTheme.display(16)),
              const SizedBox(height: 6),
              ...perks.map(
                (p) => Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      leading: SizedBox(
                        width: 52,
                        child: Text(
                          'Lv ${p[0]}',
                          style: AppTheme.body(
                            13,
                            weight: FontWeight.w700,
                            color: AppTheme.darkGold,
                          ),
                        ),
                      ),
                      title: Text(p[1], style: AppTheme.body(14)),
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
}
