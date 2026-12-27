import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_localization.dart';
import '../../models/salary_plan.dart';
import '../../providers/app_state.dart';
import '../../services/diamond_exchange_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import 'withdraw_screen.dart';
import '../../widgets/app_popup.dart';

/// Diamond Exchange, exact on the client design (Dec 26, 2026):
/// red-gold screen, "2 Diamond = 1 Coin" pill, the user's
/// diamond balance on top, exact tiers 1,000 = 500 up to
/// 1,000,000 = 500,000 with a blue Exchange button on every row,
/// and a Withdraw option below all tiers. Exchanging is real:
/// diamonds leave the wallet and coins are added to the balance.
class DiamondExchangeScreen extends StatefulWidget {
  const DiamondExchangeScreen({super.key});

  @override
  State<DiamondExchangeScreen> createState() => _DiamondExchangeScreenState();
}

class _DiamondExchangeScreenState extends State<DiamondExchangeScreen> {
  final _service = DiamondExchangeService();
  int _busyTier = 0;
  String? _exchangeKey;
  String? _exchangeIntent;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: SafeArea(
          child: Column(
            children: [
              _header(context),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  children: [
                    Center(child: _ratePill()),
                    const SizedBox(height: 12),
                    _balanceCard(state),
                    const SizedBox(height: 14),
                    for (final diamonds in DiamondExchangeService.tiers) ...[
                      _tierRow(state, diamonds),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 4),
                    _withdrawButton(context),
                    const SizedBox(height: 18),
                    _history(state),
                    const SizedBox(height: 14),
                    Text(
                      'FAST  •  SECURE  •  INSTANT EXCHANGE',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        11,
                        weight: FontWeight.w700,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _history(AppState state) {
    final entries = state.ledgerEntries
        .where((e) => e.type == 'diamond_exchange')
        .take(10)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Exchange History', style: AppTheme.display(16)),
        const SizedBox(height: 8),
        if (entries.isEmpty)
          Text(
            'No diamond exchanges yet.',
            style: AppTheme.body(13, color: AppTheme.muted),
          )
        else
          for (final entry in entries)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const _DiamondIcon(size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${state.formatNumber(-entry.amountBeans)} diamonds '
                      'exchanged',
                      style: AppTheme.body(13, weight: FontWeight.w700),
                    ),
                  ),
                  const CoinIcon(size: 18),
                  const SizedBox(width: 4),
                  Text(
                    '+${state.formatNumber(entry.amountCoins)}',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w900,
                      color: AppTheme.gold2,
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.35),
                border: Border.all(color: AppTheme.gold, width: 1.4),
              ),
              child: const Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.gold2,
                size: 18,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'Diamond Exchange'.tr,
              textAlign: TextAlign.center,
              style: AppTheme.display(27, color: AppTheme.gold2),
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _ratePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _DiamondIcon(size: 20),
          const SizedBox(width: 6),
          Text(
            '2 Diamond = ',
            style: AppTheme.body(
              15,
              weight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
          const CoinIcon(size: 20),
          const SizedBox(width: 5),
          Text(
            '1 Coin',
            style: AppTheme.body(
              15,
              weight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
        ],
      ),
    );
  }

  Widget _balanceCard(AppState state) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A060D), Color(0xFF7A0E18), Color(0xFF4A060D)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.75)),
      ),
      child: Row(
        children: [
          const _DiamondIcon(size: 34),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Diamonds'.tr,
                  style: AppTheme.body(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
                Text(
                  state.formatNumber(state.beans),
                  style: AppTheme.display(24, color: AppTheme.text),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CoinIcon(size: 18),
                  const SizedBox(width: 4),
                  Text(
                    state.formatNumber(state.coins),
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w900,
                      color: AppTheme.gold2,
                    ),
                  ),
                ],
              ),
              Text(
                '${DollarMath.usdFromBeans(state.beans)} • '
                '20,000 Diamond = \$1',
                style: AppTheme.body(
                  11,
                  weight: FontWeight.w600,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tierRow(AppState state, int diamonds) {
    final coins = DiamondExchangeService.coinsFor(diamonds);
    final enough = state.beans >= diamonds;
    final busy = _busyTier == diamonds;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3D060C), Color(0xFF5C0A12), Color(0xFF2B0509)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: enough
              ? AppTheme.gold.withValues(alpha: 0.85)
              : AppTheme.line.withValues(alpha: 0.6),
          width: 1.2,
        ),
        boxShadow: enough
            ? [
                BoxShadow(
                  color: AppTheme.gold.withValues(alpha: 0.18),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          const _DiamondIcon(size: 40),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.formatNumber(diamonds),
                    style: AppTheme.display(22, color: AppTheme.text),
                  ),
                  const SizedBox(width: 8),
                  Text('=', style: AppTheme.display(20, color: AppTheme.muted)),
                  const SizedBox(width: 8),
                  const CoinIcon(size: 34),
                  const SizedBox(width: 6),
                  Text(
                    state.formatNumber(coins),
                    style: AppTheme.display(22, color: AppTheme.gold2),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: _busyTier != 0 ? null : () => _confirm(state, diamonds),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: enough
                      ? const [Color(0xFF42A5F5), Color(0xFF1565C0)]
                      : const [Color(0xFF546E7A), Color(0xFF37474F)],
                ),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              child: Text(
                busy ? '...' : 'Exchange'.tr,
                style: AppTheme.body(
                  14.5,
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

  Widget _withdrawButton(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const WithdrawScreen())),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          gradient: AppTheme.goldGradient,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.gold2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              color: AppTheme.darkText,
              size: 22,
            ),
            const SizedBox(width: 8),
            Text(
              'Withdraw'.tr,
              style: AppTheme.display(18, color: AppTheme.darkText),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm(AppState state, int diamonds) async {
    final profile = state.myProfile;
    if (profile == null) {
      _snack('Sign in first.');
      return;
    }
    final error = DiamondExchangeService.exchangeError(diamonds, state.beans);
    if (error != null) {
      _snack(error);
      return;
    }
    final coins = DiamondExchangeService.coinsFor(diamonds);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Diamond Exchange'.tr),
        content: Text(
          'Exchange ${state.formatNumber(diamonds)} diamonds for '
          '${state.formatNumber(coins)} coins? The coins will be '
          'added to your balance.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('Exchange'.tr),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final intent = '${profile.uid}|$diamonds';
    if (_exchangeIntent != intent) {
      _exchangeIntent = intent;
      _exchangeKey =
          'diamond_exchange_${profile.uid}_'
          '${DateTime.now().microsecondsSinceEpoch}';
    }
    setState(() => _busyTier = diamonds);
    try {
      final added = await _service.exchange(
        profile: profile,
        diamonds: diamonds,
        idempotencyKey: _exchangeKey,
      );
      _exchangeKey = null;
      _exchangeIntent = null;
      if (!mounted) return;
      _snack(
        '${state.formatNumber(added)} coins have been added to your balance.',
      );
    } catch (error) {
      if (!mounted) return;
      _snack(friendlyErrorText('Exchange could not be completed', error));
    } finally {
      if (mounted) setState(() => _busyTier = 0);
    }
  }

  void _snack(String text) {
    AppPopup.show(context, text);
  }
}

class _DiamondIcon extends StatelessWidget {
  final double size;
  const _DiamondIcon({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF42A5F5).withValues(alpha: 0.55),
            blurRadius: size * 0.45,
          ),
        ],
      ),
      child: Icon(Icons.diamond, size: size, color: const Color(0xFF64B5F6)),
    );
  }
}
