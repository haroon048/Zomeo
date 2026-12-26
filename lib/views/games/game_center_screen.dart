import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_catalog.dart';
import '../../models/game_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import 'bounty_football_screen.dart';
import 'ludo_screen.dart';

class GameCenterScreen extends StatefulWidget {
  const GameCenterScreen({super.key});
  @override
  State<GameCenterScreen> createState() => _GameCenterScreenState();
}

class _GameCenterScreenState extends State<GameCenterScreen> {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isCenter = state.gameTab == 'Game center';
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ProBackground(
        festive: true,
        child: Column(
          children: [
            _header(context, state),
            _tabs(context, state),
            Expanded(
              child: isCenter
                  ? _gameCenter(context, state)
                  : _gameRooms(context, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppState state) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppTheme.festiveGradient,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.festiveRed.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: _balancePill(
                      const CoinIcon(size: 18),
                      state.formatNumber(state.coins),
                      const Color(0xFFD9A514),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: _balancePill(
                      const Icon(
                        Icons.diamond,
                        size: 16,
                        color: Color(0xFFD42B2B),
                      ),
                      state.formatNumber(state.beans),
                      const Color(0xFFD42B2B),
                    ),
                  ),
                  const Spacer(),
                  InkWell(
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Games are being prepared. Game rewards are not live yet.',
                        ),
                      ),
                    ),
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.28),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        '?',
                        style: AppTheme.body(
                          14,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ludo is live — play now!',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(19, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Game rewards are not live yet.'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.inventory_2, size: 16),
                    label: const Text(
                      'Game chest',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.card.withValues(alpha: 0.88),
                      foregroundColor: AppTheme.deepRed,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 52,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFB388FF), Color(0xFF7B1FA2)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFFFD54F),
                            width: 2,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              state.formatNumber(state.beans),
                              maxLines: 1,
                              style: AppTheme.display(
                                18,
                              ).copyWith(color: Colors.white),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD54F),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Beans',
                          maxLines: 1,
                          style: AppTheme.body(10, weight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(
                                4,
                                (_) => const Icon(
                                  Icons.card_giftcard,
                                  size: 30,
                                  color: Color(0xFF8E24AA),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reward tiers coming soon',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            11.5,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _balancePill(Widget icon, String value, Color color) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 128, minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 4),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: AppTheme.body(
                  12.5,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs(BuildContext context, AppState state) {
    Widget tab(String label, IconData icon) {
      final selected = state.gameTab == label;
      return Expanded(
        child: InkWell(
          onTap: () => state.setGameTab(label),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            decoration: BoxDecoration(
              gradient: selected ? AppTheme.brandGradient : null,
              borderRadius: BorderRadius.circular(999),
              boxShadow: selected ? AppTheme.cardShadow : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : AppTheme.violet,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(
                      15,
                    ).copyWith(color: selected ? Colors.white : AppTheme.muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 2),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          tab('Game center', Icons.casino),
          tab('Game room', Icons.sports_esports),
        ],
      ),
    );
  }

  Widget _gameCenter(BuildContext context, AppState state) {
    final games = AppCatalog.games;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 88),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF4FC3F7), Color(0xFF81D4FA), Color(0xFF4FC3F7)],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.72),
              width: 1.5,
            ),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Row(
            children: [
              const Icon(Icons.casino, size: 34, color: Color(0xFF7B1FA2)),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RichText(
                    text: TextSpan(
                      style: AppTheme.display(34),
                      children: const [
                        TextSpan(
                          text: 'L',
                          style: TextStyle(color: Color(0xFFD42B2B)),
                        ),
                        TextSpan(
                          text: 'U',
                          style: TextStyle(color: Color(0xFF1565C0)),
                        ),
                        TextSpan(
                          text: 'D',
                          style: TextStyle(color: Color(0xFF22A06B)),
                        ),
                        TextSpan(
                          text: 'O',
                          style: TextStyle(color: Color(0xFFFF8A3D)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => LudoScreen(humanUser: state.me),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD54F),
                      foregroundColor: AppTheme.darkText,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Play',
                          style: AppTheme.body(15, weight: FontWeight.w800),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_circle_right, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final textScale = MediaQuery.textScalerOf(context).scale(1);
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: games.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 14,
                // Taller cells at large text scale / narrow widths so the
                // two-line game name never clips under the icon badge.
                childAspectRatio: textScale > 1.15 ? 0.70 : 0.80,
              ),
              itemBuilder: (context, i) => _gameCard(context, state, games[i]),
            );
          },
        ),
      ],
    );
  }

  Widget _gameCard(BuildContext context, AppState state, GameModel game) {
    return InkWell(
      onTap: () => _openGame(context, state, game),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            top: 24,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: game.colors,
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.72)),
                boxShadow: AppTheme.cardShadow,
              ),
              padding: const EdgeInsets.fromLTRB(6, 40, 6, 10),
              alignment: Alignment.bottomCenter,
              child: Text(
                game.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: 62,
              height: 62,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [game.colors.last, game.colors.first],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD54F), width: 2.5),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Icon(game.icon, size: 34, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _openGame(BuildContext context, AppState state, GameModel game) {
    if (game.name.toLowerCase() == 'bounty football') {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const BountyFootballScreen()));
      return;
    }
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: game.colors),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFFFD54F),
                    width: 2.5,
                  ),
                ),
                child: Icon(game.icon, size: 40, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                game.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.display(20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'This game is not live yet.',
                style: AppTheme.body(13, color: AppTheme.muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    state.setGameTab('Game room');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD54F),
                    foregroundColor: AppTheme.darkText,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: Text(
                    'See game rooms',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(15, weight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gameRooms(BuildContext context, AppState state) {
    return const ProEmptyState(
      icon: Icons.sports_esports,
      title: 'No game rooms yet',
      subtitle: 'Game rooms will appear here when games go live.',
    );
  }
}
