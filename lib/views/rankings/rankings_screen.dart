import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/room_model.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class RankingsScreen extends StatelessWidget {
  const RankingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text('Rankings', style: AppTheme.display(22)),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(
                children: ['Wealth', 'Charm', 'CP', 'Hosts', 'Rooms'].map((t) {
                  final selected = state.rankTab == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: InkWell(
                      onTap: () => state.setRankTab(t),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected ? AppTheme.goldGradient : null,
                          color: selected ? null : Colors.white,
                          border: Border.all(
                            color: selected
                                ? Colors.transparent
                                : AppTheme.line,
                          ),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          t,
                          style: AppTheme.body(
                            13,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? AppTheme.darkText
                                : AppTheme.muted,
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.champagne,
                      border: Border.all(color: AppTheme.gold),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'All time',
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w800,
                        color: AppTheme.darkGold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Daily, weekly and monthly boards are not live yet.',
                      style: AppTheme.body(11, color: AppTheme.muted),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(child: _body(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, AppState state) {
    if (state.rankTab == 'CP') {
      return _empty('CP rankings are not live yet.');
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
            padding: const EdgeInsets.all(16),
            itemCount: rooms.length,
            itemBuilder: (_, index) => _row(
              context,
              index,
              rooms[index].title,
              rooms[index].hostName,
              rooms[index].coins,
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
          padding: const EdgeInsets.all(16),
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
              '${wallet.country} • Lv ${wallet.level}',
              value,
            );
          },
        );
      },
    );
  }

  Widget _loading() =>
      const Center(child: CircularProgressIndicator(color: AppTheme.gold));

  Widget _empty(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events, size: 56, color: AppTheme.gold),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTheme.display(16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    int index,
    String name,
    String subtitle,
    int value,
  ) {
    final state = context.read<AppState>();
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: index < 3 ? AppTheme.gold : AppTheme.card2,
            child: Text(
              '${index + 1}',
              style: AppTheme.body(13, weight: FontWeight.w800),
            ),
          ),
          title: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(14, weight: FontWeight.w700),
          ),
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          trailing: Text(
            state.formatNumber(value),
            style: AppTheme.body(
              14,
              weight: FontWeight.w800,
              color: AppTheme.darkGold,
            ),
          ),
        ),
      ),
    );
  }
}
