import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';

class _Medal {
  final String name;
  final String description;
  final String progress;
  final IconData icon;
  final bool earned;

  const _Medal({
    required this.name,
    required this.description,
    required this.progress,
    required this.icon,
    required this.earned,
  });
}

class MedalGalleryScreen extends StatelessWidget {
  const MedalGalleryScreen({super.key});

  List<_Medal> _medals(AppState state) {
    final wallet = state.wallet;
    final profile = state.myProfile;
    final sent = wallet?.totalGiftSent ?? 0;
    final received = wallet?.totalGiftReceived ?? 0;
    final level = profile?.level ?? wallet?.level ?? 1;
    final storedLiveSeconds = state.hostDays.fold<int>(
      0,
      (sum, day) => sum + day.liveSeconds,
    );
    final liveSeconds = storedLiveSeconds + state.liveSessionSeconds;
    final liveHours = (liveSeconds / 3600).toStringAsFixed(1);
    return [
      _Medal(
        name: 'First Gift',
        description: 'Send your first gift',
        progress: sent > 0
            ? '${state.formatNumber(sent)} coins sent'
            : 'No gifts sent yet',
        icon: Icons.card_giftcard,
        earned: sent > 0,
      ),
      _Medal(
        name: 'Gift Receiver',
        description: 'Receive your first gift',
        progress: received > 0
            ? '${state.formatNumber(received)} coins received'
            : 'No gifts received yet',
        icon: Icons.redeem,
        earned: received > 0,
      ),
      _Medal(
        name: 'Generous Gifter',
        description: 'Send 1,000 coins in gifts',
        progress: '${state.formatNumber(sent)} / 1,000 coins sent',
        icon: Icons.emoji_events,
        earned: sent >= 1000,
      ),
      _Medal(
        name: 'Room Star',
        description: 'Receive a gift while hosting',
        progress: state.receivedGifts.isEmpty
            ? 'No host gifts yet'
            : '${state.receivedGifts.length} host gift(s) received',
        icon: Icons.star,
        earned: state.receivedGifts.isNotEmpty,
      ),
      _Medal(
        name: 'Voice Starter',
        description: 'Go live on mic for the first time',
        progress: liveSeconds > 0
            ? '$liveHours live hour(s) so far'
            : 'No live time yet',
        icon: Icons.mic,
        earned: liveSeconds > 0,
      ),
      _Medal(
        name: 'Voice King',
        description: 'Speak on mic for 10 hours',
        progress: '$liveHours / 10 live hours',
        icon: Icons.record_voice_over,
        earned: liveSeconds >= 10 * 3600,
      ),
      _Medal(
        name: 'Family Member',
        description: 'Join a family',
        progress: (profile?.familyId ?? '').isNotEmpty
            ? 'Family joined'
            : 'Not in a family yet',
        icon: Icons.family_restroom,
        earned: (profile?.familyId ?? '').isNotEmpty,
      ),
      _Medal(
        name: 'Social Star',
        description: 'Follow your first host',
        progress: state.followCount > 0
            ? 'Following ${state.followCount} host(s)'
            : 'Not following anyone yet',
        icon: Icons.people,
        earned: state.followCount > 0,
      ),
      _Medal(
        name: 'Collector',
        description: 'Own a store item',
        progress: state.ownedStoreItems.isEmpty
            ? 'No store items yet'
            : '${state.ownedStoreItems.length} item(s) owned',
        icon: Icons.shopping_bag,
        earned: state.ownedStoreItems.isNotEmpty,
      ),
      _Medal(
        name: 'Daily Check-in',
        description: 'Claim a daily reward',
        progress: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty
            ? 'Last check-in ${wallet!.lastDailyCheckInDate}'
            : 'No daily reward claimed yet',
        icon: Icons.wb_sunny,
        earned: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty,
      ),
      _Medal(
        name: 'Level Up',
        description: 'Reach level 5',
        progress: 'Level $level / 5',
        icon: Icons.trending_up,
        earned: level >= 5,
      ),
      _Medal(
        name: 'Bean Earner',
        description: 'Earn your first beans',
        progress: state.beans > 0
            ? '${state.formatNumber(state.beans)} beans earned'
            : 'No beans yet',
        icon: Icons.savings,
        earned: state.beans > 0,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final medals = _medals(state);
    final earned = medals.where((m) => m.earned).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Medal gallery')),
      body: ProBackground(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                '$earned of ${medals.length} medals earned',
                style: AppTheme.body(
                  14,
                  weight: FontWeight.w700,
                  color: AppTheme.gold2,
                ),
              ),
            ),
            if (state.wallet == null && state.myProfile == null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  'Sign in to see medals from your real activity.',
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.82,
                ),
                itemCount: medals.length,
                itemBuilder: (_, i) {
                  final m = medals[i];
                  final locked = !m.earned;
                  return InkWell(
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          locked
                              ? '${m.name}: ${m.description}. ${m.progress}.'
                              : '${m.name} earned: ${m.description}. ${m.progress}.',
                        ),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: locked
                              ? const [Color(0xFF3A3236), Color(0xFF211A1E)]
                              : const [Color(0xFF6E0D1E), Color(0xFF2B0B10)],
                        ),
                        border: Border.all(
                          color: locked
                              ? AppTheme.line
                              : const Color(0xFFFFD54F),
                          width: locked ? 1 : 1.6,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: locked
                            ? AppTheme.cardShadow
                            : [
                                BoxShadow(
                                  color: const Color(
                                    0xFFFFC107,
                                  ).withValues(alpha: 0.35),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PremiumHonorsBadge(
                              size: 68,
                              locked: locked,
                              icon: m.icon,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              m.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w800,
                                color: locked
                                    ? AppTheme.muted
                                    : const Color(0xFFFFE9A8),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              locked ? 'Locked' : 'Earned',
                              style: AppTheme.body(
                                11,
                                weight: FontWeight.w600,
                                color: locked
                                    ? AppTheme.muted
                                    : const Color(0xFFFFD54F),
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
          ],
        ),
      ),
    );
  }
}
