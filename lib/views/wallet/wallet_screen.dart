import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../models/salary_plan.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import 'feedback_screen.dart';
import 'transactions_screen.dart';
import 'withdraw_screen.dart';

class WalletScreen extends StatefulWidget {
  final int initialTab;
  const WalletScreen({super.key, this.initialTab = 0});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  late int _tab = widget.initialTab;
  int _selectedPack = 0;

  // Dollar Coin Reward Sheet: deposit + commission coins,
  // 1 Dollar = 40,000 Coins. Recharge itself is not live.
  static final _packs = <(int, String)>[
    for (final r in DepositReward.sheet)
      (r.totalCoins, '\$${r.depositUsd} • ${r.vipReward}'),
  ];
  static const _exchanges = <int>[50, 100, 500, 1000, 10000, 50000];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await context.read<AppState>().ensureWalletNow();
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorText('Testing coins could not be added', error),
            ),
          ),
        );
      }
    });
  }

  void _honest(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final gold = _tab == 0;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: Column(
          children: [
            _header(state, gold),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: gold ? _goldBody(state) : _diamondBody(state),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(AppState state, bool gold) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gold
              ? const [Color(0xFF4A060D), Color(0xFF7A0E18), Color(0xFF9A7408)]
              : const [Color(0xFF2B0B10), Color(0xFF5C0E18), Color(0xFF7A4A1E)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned(
              right: -6,
              bottom: 0,
              child: CustomPaint(
                size: const Size(190, 130),
                painter: _ChestPainter(gold: gold),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppTheme.champagne,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _tabPill('Gold', Icons.monetization_on, 0),
                                _tabPill('Diamond', Icons.diamond, 1),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              gold ? Icons.monetization_on : Icons.diamond,
                              size: 16,
                              color: gold
                                  ? AppTheme.gold2
                                  : const Color(0xFF8FC7FF),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              gold ? 'Gold balance' : 'Diamond balance',
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w700,
                                color: AppTheme.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.formatNumber(gold ? state.coins : state.beans),
                          style: AppTheme.display(40, color: AppTheme.text),
                        ),
                        if (!gold)
                          Text(
                            'Diamonds are your gift earnings (beans) • '
                            '${DollarMath.usdFromBeans(state.beans)} salary value.',
                            style: AppTheme.body(
                              11.5,
                              weight: FontWeight.w600,
                              color: AppTheme.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabPill(String label, IconData icon, int index) {
    final selected = _tab == index;
    return GestureDetector(
      onTap: () => setState(() => _tab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.card2 : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected
                  ? (index == 0
                        ? const Color(0xFFE8A00C)
                        : const Color(0xFF2196F3))
                  : const Color(0xFF8A6D3B),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTheme.body(
                14,
                weight: FontWeight.w800,
                color: selected ? AppTheme.selection : AppTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _goldBody(AppState state) {
    final claimedToday =
        state.wallet?.lastDailyCheckInDate ==
        EconomyCatalog.pktDateKey(DateTime.now().toUtc());
    return [
      GestureDetector(
        onTap: () => _honest(
          'Recharge Bonus',
          'Bonus offers will start when real recharge goes live. '
              'Right now no payment is taken and no bonus coins are added.',
        ),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF4A2C00), Color(0xFF8A5A00), Color(0xFF4A2C00)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFFD76A), width: 1.4),
          ),
          child: Row(
            children: [
              const SizedBox(width: 14),
              const Icon(
                Icons.card_giftcard,
                color: Color(0xFFFFD76A),
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Recharge Bonus',
                  style: AppTheme.display(22, color: const Color(0xFFFFE9A8)),
                ),
              ),
              Container(
                margin: const EdgeInsets.only(right: 14),
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
                  ),
                ),
                child: Text(
                  'GO',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      _serviceRow(
        Icons.support_agent,
        'Gold balance service',
        () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const FeedbackScreen())),
      ),
      const SizedBox(height: 16),
      Text(
        'Dollar Coin Reward Sheet • 1 Dollar = 40,000 Coins',
        textAlign: TextAlign.center,
        style: AppTheme.body(12.5, color: AppTheme.muted),
      ),
      const SizedBox(height: 10),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _packs.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.55,
        ),
        itemBuilder: (context, i) {
          final selected = _selectedPack == i;
          return GestureDetector(
            onTap: () => setState(() => _selectedPack = i),
            child: Container(
              decoration: BoxDecoration(
                color: selected ? AppTheme.card2 : AppTheme.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? AppTheme.selection : AppTheme.line,
                  width: selected ? 1.6 : 1,
                ),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.monetization_on,
                          size: 16,
                          color: Color(0xFFE8A00C),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          state.formatNumber(_packs[i].$1),
                          style: AppTheme.body(16, weight: FontWeight.w900),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _packs[i].$2,
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 18),
      _bigButton('Recharge', () {
        _honest(
          'Recharge is not live yet',
          'Real payment is not connected yet, so no money will be taken '
              'and no coins will be added. Testing coins are already in '
              'your wallet, and daily check-in gives '
              '+${EconomyCatalog.dailyRewardCoins} coins.',
        );
      }),
      const SizedBox(height: 12),
      _serviceRow(
        Icons.calendar_today,
        claimedToday
            ? 'Daily check-in claimed'
            : 'Daily check-in  +${EconomyCatalog.dailyRewardCoins} coins',
        claimedToday
            ? null
            : () async {
                try {
                  await state.claimDailyReward();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Daily reward claimed')),
                  );
                } catch (error) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        friendlyErrorText(
                          'Daily reward could not be claimed',
                          error,
                        ),
                      ),
                    ),
                  );
                }
              },
      ),
      const SizedBox(height: 10),
      _linksRow(state),
    ];
  }

  List<Widget> _diamondBody(AppState state) {
    return [
      for (final amount in _exchanges) ...[
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.45)),
          ),
          child: Row(
            children: [
              const Icon(Icons.diamond, color: Color(0xFF42A5F5), size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  state.formatNumber(amount),
                  style: AppTheme.body(18, weight: FontWeight.w900),
                ),
              ),
              _exchangeButton(
                Icons.monetization_on,
                state.formatNumber(amount),
                const Color(0xFFE8A00C),
                () => _exchange(state, amount),
              ),
              const SizedBox(width: 8),
              _exchangeButton(
                Icons.monetization_on,
                state.formatNumber((amount * 1.05).round()),
                const Color(0xFFE65100),
                () => _exchange(state, amount),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
      Text(
        'Note: Diamond exchange will open when real recharge and payout '
        'are live. Your diamonds stay safe in your wallet.',
        style: AppTheme.body(12, color: AppTheme.muted),
      ),
      const SizedBox(height: 12),
      _serviceRow(
        Icons.account_balance_wallet_outlined,
        'Withdraw diamonds',
        () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const WithdrawScreen())),
      ),
      const SizedBox(height: 10),
      _linksRow(state),
    ];
  }

  void _exchange(AppState state, int amount) {
    if (state.beans < amount) {
      _honest(
        'Not enough diamonds',
        'You have ${state.formatNumber(state.beans)} diamonds. '
            'Receive gifts in rooms to earn more.',
      );
    } else {
      _honest(
        'Exchange is not live yet',
        'Diamond to gold exchange will open with real recharge. '
            'No diamonds were deducted.',
      );
    }
  }

  Widget _exchangeButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 2),
              Text(label, style: AppTheme.body(14, weight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 3),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF5B9BD5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'Recharge',
              style: AppTheme.body(
                10.5,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _serviceRow(IconData icon, String label, VoidCallback? onTap) {
    return Material(
      color: AppTheme.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.line),
          ),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.gold2, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.body(14.5, weight: FontWeight.w700),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppTheme.muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bigButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF7A45), Color(0xFFFFB03A)],
          ),
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF8A3D).withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Text(
          label,
          style: AppTheme.body(
            17,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _linksRow(AppState state) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: 340,
        child: Row(
          children: [
            Text(
              'Any questions?',
              style: AppTheme.body(12.5, color: AppTheme.muted),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const FeedbackScreen())),
              icon: const Icon(Icons.support_agent, size: 16),
              label: const Text('Contact us'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TransactionsScreen()),
              ),
              child: const Text('History'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChestPainter extends CustomPainter {
  final bool gold;
  const _ChestPainter({required this.gold});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final body = gold ? const Color(0xFF8A5A00) : const Color(0xFF35506B);
    final trim = gold ? const Color(0xFFFFD76A) : const Color(0xFFB3E5FC);
    final gem = gold ? const Color(0xFFFFC400) : const Color(0xFF4FC3F7);
    // glow
    canvas.drawCircle(
      Offset(w * 0.55, h * 0.55),
      w * 0.42,
      Paint()
        ..shader =
            RadialGradient(
              colors: [gem.withValues(alpha: 0.45), gem.withValues(alpha: 0)],
            ).createShader(
              Rect.fromCircle(
                center: Offset(w * 0.55, h * 0.55),
                radius: w * 0.42,
              ),
            ),
    );
    // lid (open arc)
    final lid = Path()
      ..moveTo(w * 0.18, h * 0.52)
      ..quadraticBezierTo(w * 0.55, h * 0.02, w * 0.92, h * 0.52)
      ..lineTo(w * 0.92, h * 0.60)
      ..quadraticBezierTo(w * 0.55, h * 0.16, w * 0.18, h * 0.60)
      ..close();
    canvas.drawPath(lid, Paint()..color = body);
    canvas.drawPath(
      lid,
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // treasure mound
    for (var i = 0; i < 14; i++) {
      final x = w * (0.28 + 0.045 * i);
      final y = h * (0.52 - 0.10 * math.sin(i / 13 * math.pi));
      canvas.drawCircle(Offset(x, y), 9, Paint()..color = gem);
      canvas.drawCircle(
        Offset(x - 3, y - 3),
        3,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
    // box
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.56, w * 0.76, h * 0.40),
      const Radius.circular(10),
    );
    canvas.drawRRect(box, Paint()..color = body);
    canvas.drawRRect(
      box,
      Paint()
        ..color = trim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // bands + lock
    for (final fx in [0.30, 0.78]) {
      canvas.drawRect(
        Rect.fromLTWH(w * fx, h * 0.56, w * 0.07, h * 0.40),
        Paint()..color = trim.withValues(alpha: 0.85),
      );
    }
    canvas.drawCircle(Offset(w * 0.54, h * 0.68), 13, Paint()..color = trim);
    canvas.drawCircle(Offset(w * 0.54, h * 0.68), 6, Paint()..color = body);
    // sparkles
    final spark = Paint()..color = Colors.white.withValues(alpha: 0.9);
    for (final p in [
      Offset(w * 0.22, h * 0.24),
      Offset(w * 0.86, h * 0.18),
      Offset(w * 0.66, h * 0.34),
    ]) {
      canvas.drawCircle(p, 2.4, spark);
    }
  }

  @override
  bool shouldRepaint(_ChestPainter old) => old.gold != gold;
}
