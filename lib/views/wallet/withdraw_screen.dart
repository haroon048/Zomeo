import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class WithdrawScreen extends StatelessWidget {
  const WithdrawScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Withdraw'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.account_balance_wallet,
              size: 64,
              color: AppTheme.gold,
            ),
            const SizedBox(height: 16),
            Text('Withdraw coming soon', style: AppTheme.display(20)),
            const SizedBox(height: 8),
            Text(
              'Withdrawals are not live yet. Your beans stay in your wallet until payout approval and payment setup are complete.',
              textAlign: TextAlign.center,
              style: AppTheme.body(14, color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            Text(
              'Coins: ${state.formatNumber(state.coins)}  •  Beans: ${state.formatNumber(state.beans)}',
              style: AppTheme.body(14, weight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}
