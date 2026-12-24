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
        asset: 'assets/cards/medal-first-gift.png',
        earned: sent > 0,
      ),
      _Medal(
        name: 'Gift Receiver',
        description: 'Receive your first gift',
        progress: received > 0
            ? '${state.formatNumber(received)} coins received'
            : 'No gifts received yet',
        asset: 'assets/cards/medal-gift-receiver.png',
        earned: received > 0,
      ),
      _Medal(
        name: 'Generous Gifter',
        description: 'Send 1,000 coins in gifts',
        progress: '${state.formatNumber(sent)} / 1,000 coins sent',
        asset: 'assets/cards/medal-generous-gifter.png',
        earned: sent >= 1000,
      ),
      _Medal(
        name: 'Room Star',
        description: 'Receive a gift while hosting',
        progress: state.receivedGifts.isEmpty
            ? 'No host gifts yet'
            : '${state.receivedGifts.length} host gift(s) received',
        asset: 'assets/cards/medal-room-star.png',
        earned: state.receivedGifts.isNotEmpty,
      ),
      _Medal(
        name: 'Voice Starter',
        description: 'Go live on mic for the first time',
        progress: liveSeconds > 0
            ? '$liveHours live hour(s) so far'
            : 'No live time yet',
        asset: 'assets/cards/medal-voice-starter.png',
        earned: liveSeconds > 0,
      ),
      _Medal(
        name: 'Voice King',
        description: 'Speak on mic for 10 hours',
        progress: '$liveHours / 10 live hours',
        asset: 'assets/cards/medal-voice-king.png',
        earned: liveSeconds >= 10 * 3600,
      ),
      _Medal(
        name: 'Family Member',
        description: 'Join a family',
        progress: (profile?.familyId ?? '').isNotEmpty
            ? 'Family joined'
            : 'Not in a family yet',
        asset: 'assets/cards/medal-family-member.png',
        earned: (profile?.familyId ?? '').isNotEmpty,
      ),
      _Medal(
        name: 'Social Star',
        description: 'Follow your first host',
        progress: state.followCount > 0
            ? 'Following ${state.followCount} host(s)'
            : 'Not following anyone yet',
        asset: 'assets/cards/medal-social-star.png',
        earned: state.followCount > 0,
      ),
      _Medal(
        name: 'Collector',
        description: 'Own a store item',
        progress: state.ownedStoreItems.isEmpty
            ? 'No store items yet'
            : '${state.ownedStoreItems.length} item(s) owned',
        asset: 'assets/cards/medal-collector.png',
        earned: state.ownedStoreItems.isNotEmpty,
      ),
      _Medal(
        name: 'Daily Check-in',
        description: 'Claim a daily reward',
        progress: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty
            ? 'Last check-in ${wallet!.lastDailyCheckInDate}'
            : 'No daily reward claimed yet',
        asset: 'assets/cards/medal-daily-check-in.png',
        earned: (wallet?.lastDailyCheckInDate ?? '').isNotEmpty,
      ),
      _Medal(
        name: 'Level Up',
        description: 'Reach level 5',
        progress: 'Level $level / 5',
        asset: 'assets/cards/medal-level-up.png',
        earned: level >= 5,
      ),
      _Medal(
        name: 'Bean Earner',
        description: 'Earn your first beans',
        progress: state.beans > 0
            ? '${state.formatNumber(state.beans)} beans earned'
            : 'No beans yet',
        asset: 'assets/cards/medal-bean-earner.png',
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
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFFFFD970)),
        title: const Text(
          'Medal gallery',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: Color(0xFFFFD970),
            shadows: [Shadow(color: Color(0xAA000000), blurRadius: 6)],
          ),
        ),
      ),
      body: ProBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                child: Text(
                  '$earned of ${medals.length} medals earned',
                  style: const TextStyle(
                    fontFamily: 'serif',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFFD970),
                    shadows: [Shadow(color: Color(0xAA000000), blurRadius: 5)],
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
              const SizedBox(height: 2),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: GridView.builder(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 20),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 14,
                            // Artwork is 440x524; cell height leaves exact
                            // room for the gold name + ornament below it.
                            childAspectRatio: 0.68,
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
                          borderRadius: BorderRadius.circular(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              AspectRatio(
                                aspectRatio: 440 / 524,
                                child: _MedalArtwork(
                                  asset: m.asset,
                                  locked: locked,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  m.name,
                                  maxLines: 1,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'serif',
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: locked
                                        ? const Color(0xFFD8B45E)
                                        : const Color(0xFFFFD970),
                                    shadows: const [
                                      Shadow(
                                        color: Color(0xCC000000),
                                        blurRadius: 5,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 3),
                              const _GoldOrnament(),
                            ],
                          ),
                        );
                      },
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

class _MedalArtwork extends StatelessWidget {
  final String asset;
  final bool locked;

  const _MedalArtwork({required this.asset, required this.locked});

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      asset,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
    if (!locked) return image;
    return ColorFiltered(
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
        0.72,
        0,
      ]),
      child: image,
    );
  }
}

class _GoldOrnament extends StatelessWidget {
  const _GoldOrnament();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 22, height: 1, color: const Color(0x99E8B923)),
        const SizedBox(width: 4),
        Transform.rotate(
          angle: 0.785398,
          child: Container(width: 5, height: 5, color: const Color(0xFFE8B923)),
        ),
        const SizedBox(width: 4),
        Container(width: 22, height: 1, color: const Color(0x99E8B923)),
      ],
    );
  }
}
