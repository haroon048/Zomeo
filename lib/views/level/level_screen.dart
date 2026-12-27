import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';

class LevelScreen extends StatelessWidget {
  const LevelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final perks = [
      ['1-9', 'Bronze frame', 1, 9],
      ['10-24', 'Silver frame, entry sound', 10, 24],
      ['25-49', 'Gold frame, room banner', 25, 49],
      ['50+', 'Champagne frame, custom room theme', 50, 9999],
    ];
    // Milestone badges unlock automatically from the same
    // Sending/Receiving levels above; panel threshold changes
    // therefore move these unlocks too. Nothing is hardcoded
    // as earned.
    final badges = [
      [
        'Top Gifter',
        'assets/cards/level-badge-top-gifter.jpg',
        state.senderLevel >= 10,
        'Sending Lv 10',
      ],
      [
        'Voice Star',
        'assets/cards/level-badge-voice-star.jpg',
        state.receiverLevel >= 10,
        'Receiving Lv 10',
      ],
      [
        'Fan Favorite',
        'assets/cards/level-badge-fan-favorite.jpg',
        state.receiverLevel >= 25,
        'Receiving Lv 25',
      ],
      [
        'Room Legend',
        'assets/cards/level-badge-room-legend.jpg',
        state.senderLevel >= 50 && state.receiverLevel >= 50,
        'Sending + Receiving Lv 50',
      ],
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
        child: !state.ownWalletReady
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Level loading...',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            : SingleChildScrollView(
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
                          _levelProgress(
                            state: state,
                            receiving: false,
                            title: 'Sending level',
                            level: state.senderLevel,
                            coins: state.effectiveTotalGiftSent,
                            icon: Icons.card_giftcard,
                          ),
                          const SizedBox(height: 18),
                          _levelProgress(
                            state: state,
                            receiving: true,
                            title: 'Receiving level',
                            level: state.receiverLevel,
                            coins: state.effectiveTotalGiftReceived,
                            icon: Icons.favorite,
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
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 0.46,
                          ),
                      itemCount: badges.length,
                      itemBuilder: (context, i) {
                        final label = badges[i][0] as String;
                        final asset = badges[i][1] as String;
                        final earned = badges[i][2] as bool;
                        final requirement = badges[i][3] as String;
                        return Column(
                          children: [
                            Expanded(
                              child: Semantics(
                                label:
                                    '$label badge${earned ? '' : ', locked'}, $requirement',
                                image: true,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  child: MilestoneBadgeMotion(
                                    enabled: earned,
                                    seed: i,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        boxShadow: [
                                          BoxShadow(
                                            color:
                                                (earned
                                                        ? AppTheme.gold
                                                        : Colors.black)
                                                    .withValues(
                                                      alpha: earned
                                                          ? 0.38
                                                          : 0.35,
                                                    ),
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
                                              child: Image.asset(
                                                asset,
                                                fit: BoxFit.cover,
                                              ),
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
                                                    gradient:
                                                        AppTheme.goldGradient,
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
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              earned ? 'Earned' : requirement,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                10.5,
                                weight: FontWeight.w700,
                                color: earned ? AppTheme.gold2 : AppTheme.muted,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 22),
                    _milestoneSection(
                      receiving: false,
                      title: 'Sending milestone badges',
                      currentLevel: state.senderLevel,
                    ),
                    const SizedBox(height: 22),
                    _milestoneSection(
                      receiving: true,
                      title: 'Receiving milestone badges',
                      currentLevel: state.receiverLevel,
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
                          state.senderLevel >= (p[2] as int) &&
                          state.senderLevel <= (p[3] as int);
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
                                  color: active
                                      ? AppTheme.text
                                      : AppTheme.muted,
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

  Widget _milestoneSection({
    required bool receiving,
    required String title,
    required int currentLevel,
  }) {
    final currentMilestone = MilestoneLevelBadge.milestoneForLevel(
      currentLevel,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              receiving ? Icons.favorite : Icons.card_giftcard,
              color: AppTheme.gold2,
              size: 21,
            ),
            const SizedBox(width: 7),
            Expanded(child: Text(title, style: AppTheme.display(18))),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          currentMilestone == 0
              ? 'Reach Lv 10 to unlock the first badge automatically.'
              : 'Earned badges stay on your profile together. Latest: LV$currentMilestone.',
          style: AppTheme.body(12.5, color: AppTheme.muted),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 10,
            childAspectRatio: 0.78,
          ),
          itemCount: MilestoneLevelBadge.milestones.length,
          itemBuilder: (context, i) {
            final milestone = MilestoneLevelBadge.milestones[i];
            final earned = currentLevel >= milestone;
            final current = milestone == currentMilestone;
            return Column(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: current
                            ? AppTheme.gold2
                            : AppTheme.gold.withValues(
                                alpha: earned ? 0.65 : 0.25,
                              ),
                        width: current ? 1.6 : 1,
                      ),
                      boxShadow: earned
                          ? [
                              BoxShadow(
                                color: AppTheme.gold.withValues(alpha: 0.28),
                                blurRadius: 14,
                              ),
                            ]
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: MilestoneLevelBadge(
                        receiving: receiving,
                        level: milestone,
                        size: 76,
                        locked: !earned,
                        // Only the current badge plays its moving
                        // video; earned/locked grid badges show
                        // the exact poster artwork.
                        playMoving: current,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  current
                      ? 'Current'
                      : earned
                      ? 'Earned'
                      : 'Lv $milestone',
                  style: AppTheme.body(
                    10.5,
                    weight: FontWeight.w700,
                    color: earned ? AppTheme.gold2 : AppTheme.muted,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _levelProgress({
    required AppState state,
    required bool receiving,
    required String title,
    required int level,
    required int coins,
    required IconData icon,
  }) {
    final current = level <= 0
        ? 0
        : state.appConfig.levelThreshold(receiving: receiving, level: level);
    final isMax = level >= 70;
    final next = isMax
        ? current
        : state.appConfig.levelThreshold(
            receiving: receiving,
            level: level + 1,
          );
    final progress = isMax || next <= current
        ? 1.0
        : ((coins - current) / (next - current)).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: AppTheme.gold2, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                state.ownWalletReady ? '$title  Lv $level' : '$title  Lv --',
                style: AppTheme.body(
                  15,
                  weight: FontWeight.w800,
                  color: AppTheme.champagne,
                ),
              ),
            ),
            Text(
              !state.ownWalletReady
                  ? 'Loading...'
                  : isMax
                  ? '${state.formatNumber(coins)} coins'
                  : '${state.formatNumber(coins)} / ${state.formatNumber(next)} coins',
              style: AppTheme.body(
                12.5,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.black.withValues(alpha: 0.45),
            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold2),
            minHeight: 9,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          !state.ownWalletReady
              ? 'Loading your level...'
              : isMax
              ? 'Maximum level reached.'
              : '${state.formatNumber((next - coins).clamp(0, next))} more ${receiving ? 'received' : 'sent'} gift coins for Lv ${level + 1} badge.',
          style: AppTheme.body(12.5, color: AppTheme.muted),
        ),
      ],
    );
  }
}
