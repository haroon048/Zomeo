import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/economy_catalog.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import 'recharge_screen.dart';
import 'transactions_screen.dart';
import 'withdraw_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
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
          SnackBar(content: Text('Testing coins could not be added: $error')),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final preview = state.transactions.take(5).toList();
    final claimedToday =
        state.wallet?.lastDailyCheckInDate ==
        EconomyCatalog.pktDateKey(DateTime.now().toUtc());
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Wallet'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppTheme.balanceGradient,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Coins',
                    style: AppTheme.body(12, color: AppTheme.gold2),
                  ),
                  Text(
                    state.formatNumber(state.coins),
                    style: AppTheme.display(34).copyWith(color: AppTheme.gold2),
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        _balanceChip('Beans', state.formatNumber(state.beans)),
                        const SizedBox(width: 10),
                        _balanceChip(
                          'Gift sent',
                          state.formatNumber(state.wallet?.totalGiftSent ?? 0),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (state.walletError != null) ...[
              const SizedBox(height: 10),
              Text(
                state.walletError!,
                style: AppTheme.body(12, color: AppTheme.err),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.champagne,
                border: Border.all(color: AppTheme.gold),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, color: AppTheme.darkGold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily check-in',
                          style: AppTheme.body(14, weight: FontWeight.w800),
                        ),
                        Text(
                          '+${EconomyCatalog.dailyRewardCoins} coins daily',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  GoldButton(
                    label: claimedToday ? 'Claimed' : 'Claim',
                    small: true,
                    ghost: claimedToday,
                    onPressed: claimedToday
                        ? null
                        : () async {
                            try {
                              await state.claimDailyReward();
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Daily reward claimed'),
                                ),
                              );
                            } catch (error) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    error.toString().replaceFirst(
                                      'EconomyException: ',
                                      '',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GoldButton(
                    label: 'Recharge',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RechargeScreen()),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GoldButton(
                    label: 'Withdraw',
                    ghost: true,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const WithdrawScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recent transactions',
                    style: AppTheme.display(16),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TransactionsScreen(),
                    ),
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(
                      color: AppTheme.gold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (preview.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No wallet activity yet.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              )
            else
              ...preview.map(
                (t) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ListTile(
                      title: Text(
                        t.label,
                        style: AppTheme.body(14, weight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        t.date,
                        style: AppTheme.body(12, color: AppTheme.muted),
                      ),
                      trailing: Text(
                        '${t.amount > 0 ? '+' : ''}${state.formatNumber(t.amount)}',
                        style: AppTheme.body(
                          14,
                          weight: FontWeight.w700,
                          color: t.amount > 0 ? AppTheme.ok : AppTheme.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _balanceChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label $value',
        style: AppTheme.body(12, weight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}
