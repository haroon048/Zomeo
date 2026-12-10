import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class RechargeScreen extends StatelessWidget {
  const RechargeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Recharge'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.monetization_on, size: 64, color: AppTheme.gold),
            const SizedBox(height: 16),
            Text('Recharge coming soon', style: AppTheme.display(20)),
            const SizedBox(height: 8),
            Text(
              'Coin recharge is not live yet. Payment orders are disabled until a payment gateway, identity checks and Play Store policy review are complete. No payment will be taken and no coins will be added from this screen.',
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
