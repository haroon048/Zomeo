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
      ['1-9', 'Bronze frame', 1, 9],
      ['10-24', 'Silver frame, entry sound', 10, 24],
      ['25-49', 'Gold frame, room banner', 25, 49],
      ['50+', 'Champagne frame, custom room theme', 50, 9999],
    ];
    final badges = [
      ['Top Gifter', 'assets/cards/level-badge-top-gifter.jpg', true],
      ['Voice Star', 'assets/cards/level-badge-voice-star.jpg', true],
      ['Fan Favorite', 'assets/cards/level-badge-fan-favorite.jpg', false],
      ['Room Legend', 'assets/cards/level-badge-room-legend.jpg', false],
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
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF5C060F),
                      Color(0xFF9E0B1D),
                      Color(0xFF4A060D),
                    ],
                  ),
                  border: Border.all(
                    color: AppTheme.gold2.withValues(alpha: 0.85),
                    width: 1.3,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.gold.withValues(alpha: 0.28),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                    ...AppTheme.cardShadow,
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: AppTheme.goldGradient,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.gold.withValues(alpha: 0.45),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: Text(
                            'Lv ${me.level}',
                            style: const TextStyle(
                              fontFamily: AppTheme.displayFont,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${state.xp} / $need XP',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              15,
                              weight: FontWeight.w800,
                              color: AppTheme.champagne,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.workspace_premium,
                          color: AppTheme.gold2,
                          size: 26,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: need == 0
                            ? 0
                            : (state.xp / need).clamp(0.0, 1.0),
                        backgroundColor: Colors.black.withValues(alpha: 0.45),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.gold2,
                        ),
                        minHeight: 9,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Send gifts and spend time in rooms to earn XP. Each coin spent on gifts gives 1 XP.',
                      style: AppTheme.body(12.5, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    color: AppTheme.gold2,
                    size: 21,
                  ),
                  const SizedBox(width: 7),
                  Text('Badges', style: AppTheme.display(18)),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 304 / 560,
                ),
                itemCount: badges.length,
                itemBuilder: (context, i) {
                  final label = badges[i][0] as String;
                  final asset = badges[i][1] as String;
                  final earned = badges[i][2] as bool;
                  return Semantics(
                    label: '$label badge${earned ? '' : ', locked'}',
                    image: true,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: (earned
                                    ? AppTheme.gold
                                    : Colors.black)
                                .withValues(alpha: earned ? 0.38 : 0.35),
                            blurRadius: earned ? 16 : 8,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Opacity(
                              opacity: earned ? 1 : 0.52,
                              child: Image.asset(asset, fit: BoxFit.cover),
                            ),
                            if (!earned)
                              Positioned(
                                right: 5,
                                bottom: 5,
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: AppTheme.goldGradient,
                                    border: Border.all(
                                      color: AppTheme.champagne,
                                      width: 1,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.lock,
                                    size: 14,
                                    color: AppTheme.darkText,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Icon(
                    Icons.card_giftcard,
                    color: AppTheme.gold2,
                    size: 21,
                  ),
                  const SizedBox(width: 7),
                  Text('Perks', style: AppTheme.display(18)),
                ],
              ),
              const SizedBox(height: 10),
              ...perks.map((p) {
                final active =
                    me.level >= (p[2] as int) && me.level <= (p[3] as int);
                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 15,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: active
                          ? const [Color(0xFF6D0814), Color(0xFF3D1016)]
                          : const [Color(0xFF2B0B10), Color(0xFF22070C)],
                    ),
                    border: Border.all(
                      color: AppTheme.gold.withValues(
                        alpha: active ? 0.9 : 0.38,
                      ),
                      width: active ? 1.3 : 1,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 72,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: active
                              ? AppTheme.goldGradient
                              : const LinearGradient(
                                  colors: [
                                    Color(0xFF4A2A10),
                                    Color(0xFF2B0B10),
                                  ],
                                ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Lv ${p[0]}',
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTheme.bodyFont,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: active
                                ? AppTheme.darkText
                                : AppTheme.gold2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          p[1] as String,
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w700,
                            color: active ? AppTheme.text : AppTheme.muted,
                          ),
                        ),
                      ),
                      if (active)
                        const Icon(
                          Icons.check_circle,
                          color: AppTheme.gold2,
                          size: 21,
                        ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
