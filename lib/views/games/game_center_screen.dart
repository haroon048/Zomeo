import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/app_catalog.dart';
import '../../models/game_model.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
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
      backgroundColor: const Color(0xFFF7F8FA),
      body: Column(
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
    );
  }

  Widget _header(BuildContext context, AppState state) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFC46B), Color(0xFFFF7A2F), Color(0xFFE51B23)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _balancePill(
                    Icons.monetization_on,
                    state.formatNumber(state.coins),
                    const Color(0xFFD9A514),
                  ),
                  const SizedBox(width: 8),
                  _balancePill(
                    Icons.diamond,
                    state.formatNumber(state.beans),
                    const Color(0xFFD42B2B),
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
                      width: 26,
                      height: 26,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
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
                      'Ludo is live — khelo!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(17),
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
                    label: const Text('Game chest'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.88),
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
                        child: Text(
                          state.formatNumber(state.beans),
                          style: AppTheme.display(
                            18,
                          ).copyWith(color: Colors.white),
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
                          style: AppTheme.body(9, weight: FontWeight.w800),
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
                          style: AppTheme.body(11, weight: FontWeight.w700),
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

  Widget _balancePill(IconData icon, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 4),
          Text(
            value,
            style: AppTheme.body(
              12,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabs(BuildContext context, AppState state) {
    Widget tab(String label, IconData icon, List<Color> colors) {
      final selected = state.gameTab == label;
      return Expanded(
        child: InkWell(
          onTap: () => state.setGameTab(label),
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: selected ? LinearGradient(colors: colors) : null,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(18),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (selected) ...[
                  Icon(icon, size: 22, color: AppTheme.darkText),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(16).copyWith(
                      color: selected ? AppTheme.darkText : AppTheme.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        tab('Game center', Icons.casino, const [
          Color(0xFFFFF59D),
          Color(0xFFFFECB3),
        ]),
        tab('Game room', Icons.sports_esports, const [
          Color(0xFFBBDEFB),
          Color(0xFFE3F2FD),
        ]),
      ],
    );
  }

  Widget _gameCenter(BuildContext context, AppState state) {
    final games = AppCatalog.games;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
      children: [
        Container(
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4FC3F7), Color(0xFF81D4FA), Color(0xFF4FC3F7)],
            ),
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0xFF0288D1), width: 2),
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
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: games.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 16,
            childAspectRatio: 0.80,
          ),
          itemBuilder: (context, i) => _gameCard(context, state, games[i]),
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
              ),
              padding: const EdgeInsets.fromLTRB(6, 42, 6, 8),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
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
                border: Border.all(color: const Color(0xFFFFD54F), width: 2.5),
              ),
              child: Icon(game.icon, size: 40, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              game.name,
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
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'See game rooms',
                  style: AppTheme.body(15, weight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gameRooms(BuildContext context, AppState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sports_esports, size: 56, color: AppTheme.gold),
            const SizedBox(height: 12),
            Text(
              'No game rooms yet',
              textAlign: TextAlign.center,
              style: AppTheme.display(16),
            ),
            const SizedBox(height: 4),
            Text(
              'Game rooms will appear here when games go live.',
              textAlign: TextAlign.center,
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
