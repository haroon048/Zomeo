import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_user.dart';
import '../../models/room_model.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/vip_decor.dart';
import '../../models/relationship_model.dart';
import '../../models/user_profile.dart';
import '../../services/relationship_service.dart';
import '../../widgets/golden_id_badge.dart';
import '../../widgets/live_identity.dart';

class RankingsScreen extends StatelessWidget {
  const RankingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ProBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ProGradientHeader(
                title: 'Rankings',
                icon: Icons.emoji_events,
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  children: ['Wealth', 'Charm', 'CP', 'Hosts', 'Rooms'].map((
                    t,
                  ) {
                    final selected = state.rankTab == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () => state.setRankTab(t),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 40),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: selected ? AppTheme.brandGradient : null,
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              13,
                              weight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selected ? Colors.white : AppTheme.muted,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    const ProPill(label: 'All time', icon: Icons.schedule),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Daily, weekly and monthly boards are not live yet.',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          11.5,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _body(context, state)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppState state) {
    if (state.rankTab == 'CP') {
      return StreamBuilder<List<RelationshipRecord>>(
        stream: RelationshipService().cpRankingStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _empty('Rankings could not load.');
          if (!snapshot.hasData) return _loading();
          final couples = snapshot.data!;
          if (couples.isEmpty) return _empty('No CP couples yet.');
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            itemCount: couples.length,
            itemBuilder: (_, index) => _cpRow(context, index, couples[index]),
          );
        },
      );
    }
    if (state.rankTab == 'Rooms') {
      return StreamBuilder<List<RoomModel>>(
        stream: state.economyService.roomRankingStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _empty('Rankings could not load.');
          if (!snapshot.hasData) return _loading();
          final rooms = snapshot.data!;
          if (rooms.isEmpty) return _empty('No room gifts yet.');
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            itemCount: rooms.length,
            itemBuilder: (_, index) => _row(
              context,
              index,
              rooms[index].title,
              rooms[index].hostName,
              rooms[index].coins,
              imageUrl: rooms[index].coverUrl,
              uid: rooms[index].hostUid,
            ),
          );
        },
      );
    }
    final field = state.rankTab == 'Wealth'
        ? 'totalGiftSent'
        : 'totalGiftReceived';
    return StreamBuilder<List<WalletModel>>(
      stream: state.economyService.rankingStream(field),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _empty('Rankings could not load.');
        if (!snapshot.hasData) return _loading();
        final wallets = snapshot.data!;
        if (wallets.isEmpty) return _empty('No gifts yet.');
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          itemCount: wallets.length,
          itemBuilder: (_, index) {
            final wallet = wallets[index];
            final value = field == 'totalGiftSent'
                ? wallet.totalGiftSent
                : wallet.totalGiftReceived;
            return _row(
              context,
              index,
              wallet.nickname,
              '${wallet.country} • Lv ${field == 'totalGiftSent' ? state.senderLevelForWallet(wallet) : state.receiverLevelForWallet(wallet)}',
              value,
              vipTier: wallet.vipTier,
              uid: wallet.uid,
            );
          },
        );
      },
    );
  }

  Widget _cpRow(BuildContext context, int index, RelationshipRecord couple) {
    final top = index < 3;
    return ProCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: top ? AppTheme.goldGradient : null,
              color: top ? null : AppTheme.card2,
              shape: BoxShape.circle,
              border: Border.all(
                color: top ? Colors.white : AppTheme.line,
                width: 1.5,
              ),
            ),
            child: Text(
              '${index + 1}',
              style: AppTheme.display(
                16,
                color: top ? AppTheme.darkText : AppTheme.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _cpAvatar(
            couple.members.firstOrNull ?? '',
            frameIdOverride: 'cp-matching-frame',
          ),
          const SizedBox(width: 4),
          _cpAvatar(
            couple.members.length > 1 ? couple.members[1] : '',
            frameIdOverride: 'cp-matching-frame',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cpNames(couple),
                const SizedBox(height: 2),
                Text(
                  '${couple.daysAt(DateTime.now())} days together',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.favorite, color: AppTheme.pink, size: 20),
        ],
      ),
    );
  }

  /// Ranking avatar with the user's real frame: equipped frame
  /// first, then SVIP, then VIP, following the live profile so
  /// an equip/unequip shows here on every phone. The box gives
  /// the frame art its full space instead of cropping it into
  /// the old plain 44px circle.
  Widget _cpAvatar(String uid, {String? frameIdOverride}) {
    return SizedBox(
      width: 62,
      height: 56,
      child: Center(
        child: LiveProfileAvatar(
          uid: uid,
          fallback: AppUser(
            id: 0,
            uid: uid,
            name: 'Mini Voice Party user',
            level: 1,
            country: 'PK',
            bio: '',
          ),
          size: 38,
          framed: true,
          frameIdOverride: frameIdOverride,
        ),
      ),
    );
  }

  Widget _cpNames(RelationshipRecord couple) {
    final firstUid = couple.members.firstOrNull ?? '';
    final secondUid = couple.members.length > 1 ? couple.members[1] : '';
    return StreamBuilder<UserProfile?>(
      stream: RelationshipService().profileStream(firstUid),
      builder: (context, firstSnapshot) {
        return StreamBuilder<UserProfile?>(
          stream: RelationshipService().profileStream(secondUid),
          builder: (context, secondSnapshot) {
            final names = [
              if (firstSnapshot.data?.nickname.isNotEmpty == true)
                firstSnapshot.data!.nickname,
              if (secondSnapshot.data?.nickname.isNotEmpty == true)
                secondSnapshot.data!.nickname,
            ];
            return Text(
              names.isEmpty ? 'Loading…' : names.join(' & '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(15, weight: FontWeight.w800),
            );
          },
        );
      },
    );
  }

  Widget _loading() => const ProLoading(label: 'Loading rankings…');

  Widget _empty(String text) {
    return ProEmptyState(icon: Icons.emoji_events, title: text);
  }

  Widget _row(
    BuildContext context,
    int index,
    String name,
    String subtitle,
    int value, {
    int vipTier = 0,
    String uid = '',
    String imageUrl = '',
  }) {
    final state = context.read<AppState>();
    final top = index < 3;
    return ProCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: top ? AppTheme.goldGradient : null,
              color: top ? null : AppTheme.card2,
              shape: BoxShape.circle,
              border: Border.all(
                color: top ? Colors.white : AppTheme.line,
                width: 1.5,
              ),
              boxShadow: top ? AppTheme.cardShadow : null,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  '${index + 1}',
                  maxLines: 1,
                  style: AppTheme.display(
                    16,
                    color: top ? AppTheme.darkText : AppTheme.muted,
                  ),
                ),
              ),
            ),
          ),
          if (imageUrl.isNotEmpty || uid.isNotEmpty) ...[
            const SizedBox(width: 12),
            if (imageUrl.isNotEmpty)
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.gold2, width: 2),
                ),
                child: ClipOval(
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: AppTheme.card2,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.meeting_room,
                        color: AppTheme.gold2,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              )
            else
              _cpAvatar(uid),
          ],
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(15, weight: FontWeight.w800),
                      ),
                    ),
                    if (vipTier > 0) ...[
                      const SizedBox(width: 6),
                      VipBadge(tier: vipTier, scale: 0.9),
                    ],
                  ],
                ),
                if (uid.isNotEmpty)
                  StreamBuilder<UserProfile?>(
                    stream: RelationshipService().profileStream(uid),
                    builder: (_, snap) {
                      final prof = snap.data;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (prof != null && prof.goldenId)
                            GoldenIdBadge(id: prof.zomeoId, scale: 0.65),
                          // Same LV + heart + role identity as
                          // profile/room/chat, live from wallet.
                          LiveProfileTags(
                            uid: uid,
                            vipTier: prof?.vipTier ?? vipTier,
                            svipTier: prof?.svipTier ?? 0,
                            tags: prof?.tags ?? const [],
                            compact: true,
                            alignment: WrapAlignment.start,
                          ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            constraints: const BoxConstraints(maxWidth: 104),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.champagne,
              borderRadius: BorderRadius.circular(999),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                state.formatNumber(value),
                maxLines: 1,
                style: AppTheme.body(
                  14,
                  weight: FontWeight.w800,
                  color: AppTheme.darkGold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
