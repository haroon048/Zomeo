import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import 'recharge_screen.dart';
import 'transactions_screen.dart';
import 'withdraw_screen.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final packs = MockData.packs();
    final preview = state.transactions.take(3).toList();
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
              child: Stack(
                children: [
                  Positioned(
                    top: -24,
                    right: -12,
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.gold.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Balance',
                        style: AppTheme.body(12, color: AppTheme.gold2),
                      ),
                      Text(
                        '14',
                        style: AppTheme.display(
                          34,
                        ).copyWith(color: AppTheme.gold2),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _balanceChip(
                            'Coins',
                            state.formatNumber(state.coins),
                          ),
                          const SizedBox(width: 10),
                          _balanceChip(
                            'Beans',
                            state.formatNumber(state.beans),
                          ),
                        ],
                      ),
                    ],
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
            Text('Gold Bean coupons', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            ...[
              ['welcome-beans', 'Welcome coupon', 100],
              ['host-beans', 'Host bonus coupon', 250],
              ['weekend-beans', 'Weekend coupon', 500],
            ].map((coupon) {
              final id = coupon[0] as String;
              final claimed = state.claimedCoupons.contains(id);
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.champagne,
                  border: Border.all(color: AppTheme.gold),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.confirmation_number,
                      color: AppTheme.darkGold,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            coupon[1] as String,
                            style: AppTheme.body(14, weight: FontWeight.w800),
                          ),
                          Text(
                            '+${coupon[2]} Gold Beans',
                            style: AppTheme.body(12, color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ),
                    GoldButton(
                      label: claimed ? 'Claimed' : 'Claim',
                      small: true,
                      ghost: claimed,
                      onPressed: claimed
                          ? null
                          : () {
                              state.claimGoldBeanCoupon(id, coupon[2] as int);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Coupon claimed: +${coupon[2]} beans',
                                  ),
                                ),
                              );
                            },
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 18),
            Text('Coin packs', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            ...packs.asMap().entries.map((e) {
              return InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RechargeScreen()),
                ),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.gold.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.monetization_on,
                          color: AppTheme.gold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '${state.formatNumber(e.value.coins)} coins',
                          style: AppTheme.body(14, weight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '\$${e.value.price.toStringAsFixed(2)}',
                        style: AppTheme.body(
                          14,
                          weight: FontWeight.w700,
                          color: AppTheme.gold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 10),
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
            ...preview.map((t) {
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
              );
            }),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.list, color: AppTheme.gold),
                  ),
                  title: Text(
                    'Transaction history',
                    style: AppTheme.body(14, weight: FontWeight.w600),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppTheme.muted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TransactionsScreen(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(14),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.card_giftcard,
                      color: AppTheme.gold,
                    ),
                  ),
                  title: Text(
                    'Gift records',
                    style: AppTheme.body(14, weight: FontWeight.w600),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: AppTheme.muted,
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TransactionsScreen(giftsOnly: true),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _balanceChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTheme.body(
              11,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          Text(
            value,
            style: AppTheme.body(
              15,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
