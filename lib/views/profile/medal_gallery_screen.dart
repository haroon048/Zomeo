import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class _Medal {
  final String name;
  final String description;
  final String progress;
  final String asset;
  final bool earned;

  const _Medal({
    required this.name,
    required this.description,
    required this.progress,
    required this.asset,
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
        asset: 'assets/cards/medal-first-gift.jpg',
        earned: sent > 0,
      ),
      _Medal(
        name: 'Gift Receiver',
        description: 'Receive your first gift',
        progress: received > 0
            ? '${state.formatNumber(received)} coins received'
            : 'No gifts received yet',
        asset: 'assets/cards/medal-gift-receiver.jpg',
        earned: received > 0,
      ),
      _Medal(
        name: 'Generous Gifter',
        description: 'Send 1,000 coins in gifts',
        progress: '${state.formatNumber(sent)} / 1,000 coins sent',
        asset: 'assets/cards/medal-generous-gifter.jpg',
        earned: sent >= 1000,
      ),
      _Medal(
        name: 'Room Star',
        description: 'Receive a gift while hosting',
        progress: state.receivedGifts.isEmpty
            ? 'No host gifts yet'
            : '${state.receivedGifts.length} host gift(s) received',
        asset: 'assets/cards/medal-room-star.jpg',
        earned: state.receivedGifts.isNotEmpty,
      ),
      _Medal(
        name: 'Voice Starter',
        description: 'Go live on mic for the first time',
        progress: liveSeconds > 0
            ? '$liveHours live hour(s) so far'
            : 'No live time yet',
        asset: 'assets/cards/medal-voice-starter.jpg',
        earned: liveSeconds > 0,
      ),
      _Medal(
        name: 'Voice King',
        description: 'Speak on mic for 10 hours',
        progress: '$liveHours / 10 live hours',
        asset: 'assets/cards/medal-voice-king.jpg',
        earned: liveSeconds >= 10 * 3600,
      ),
      _Medal(
        name: 'Family Member',
        description: 'Join a family',
        progress: (profile?.familyId ?? '').isNotEmpty
            ? 'Family joined'
            : 'Not in a family yet',
        asset: 'assets/cards/medal-family-member.jpg',
        earned: (profile?.familyId ?? '').isNotEmpty,
      ),
      _Medal(
        name: 'Social Star',
        description: 'Follow your first host',
        progress: state.followCount > 0
            ? 'Following ${state.followCount} host(s)'
            : 'Not following anyone yet',
        asset: 'assets/cards/medal-social-star.jpg',
        earned: state.followCount > 0,
      ),
      _Medal(
        name: 'Collector',
        description: 'Own a store item',
        progress: state.ownedStoreItems.isEmpty
            ? 'No store items yet'
            : '${state.ownedStoreItems.length} item(s) owned',
        asset: 'assets/cards/medal-collector.jpg',
        earned: state.ownedStoreItems.isNotEmpty,
      ),
      _Medal(
        name: 'Daily Check-in',
        description: 'Claim a daily reward',
        progress: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty
            ? 'Last check-in ${wallet!.lastDailyCheckInDate}'
            : 'No daily reward claimed yet',
        asset: 'assets/cards/medal-daily-check-in.jpg',
        earned: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty,
      ),
      _Medal(
        name: 'Level Up',
        description: 'Reach level 5',
        progress: 'Level $level / 5',
        asset: 'assets/cards/medal-level-up.jpg',
        earned: level >= 5,
      ),
      _Medal(
        name: 'Bean Earner',
        description: 'Earn your first beans',
        progress: state.beans > 0
            ? '${state.formatNumber(state.beans)} beans earned'
            : 'No beans yet',
        asset: 'assets/cards/medal-bean-earner.jpg',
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
                  childAspectRatio: 0.78,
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
                            _MedalArtwork(asset: m.asset, locked: locked),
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

class _MedalArtwork extends StatelessWidget {
  final String asset;
  final bool locked;

  const _MedalArtwork({required this.asset, required this.locked});

  @override
  Widget build(BuildContext context) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.asset(
        asset,
        width: 76,
        height: 84,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: locked
                  ? AppTheme.line
                  : const Color(0xFFFFD54F).withValues(alpha: 0.85),
              width: locked ? 1 : 1.4,
            ),
            boxShadow: locked
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFFFFC107).withValues(alpha: 0.45),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: locked
              ? ColorFiltered(
                  colorFilter: const ColorFilter.matrix(<double>[
                    0.2126,
                    0.7152,
                    0.0722,
                    0,
                    0,
                    0.2126,
                    0.7152,
                    0.0722,
                    0,
                    0,
                    0.2126,
                    0.7152,
                    0.0722,
                    0,
                    0,
                    0,
                    0,
                    0,
                    0.55,
                    0,
                  ]),
                  child: image,
                )
              : image,
        ),
        if (locked)
          Positioned(
            right: -6,
            bottom: -6,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF6E0D1E), Color(0xFF2B0B10)],
                ),
                border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
              ),
              child: const Icon(Icons.lock, size: 14, color: Color(0xFFFFE9A8)),
            ),
          ),
      ],
    );
  }
}
