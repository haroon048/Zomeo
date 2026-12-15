import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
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
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Wallet'),
      ),
      body: ProBackground(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontal = constraints.maxWidth > 672
                ? (constraints.maxWidth - 640) / 2
                : AppTheme.pagePadding;
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(horizontal, 10, horizontal, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProCard(
                    gradient: AppTheme.brandGradient,
                    padding: EdgeInsets.zero,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      child: Stack(
                        children: [
                          Positioned(
                            top: -46,
                            right: -30,
                            child: _glowOrb(140, AppTheme.gold2),
                          ),
                          Positioned(
                            bottom: -58,
                            left: -24,
                            child: _glowOrb(130, AppTheme.pink),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 38,
                                      height: 38,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.goldGradient,
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.gold.withValues(
                                              alpha: 0.4,
                                            ),
                                            blurRadius: 10,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.monetization_on,
                                        color: AppTheme.darkText,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Coins',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.body(
                                          13,
                                          weight: FontWeight.w800,
                                          color: Colors.white.withValues(
                                            alpha: 0.85,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    state.formatNumber(state.coins),
                                    maxLines: 1,
                                    style: AppTheme.display(
                                      38,
                                      color: AppTheme.gold2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    _balanceChip(
                                      'Beans',
                                      state.formatNumber(state.beans),
                                    ),
                                    _balanceChip(
                                      'Gift sent',
                                      state.formatNumber(
                                        state.wallet?.totalGiftSent ?? 0,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (state.walletError != null) ...[
                    const SizedBox(height: 12),
                    ProCard(
                      color: const Color(0xFFFFF1F1),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppTheme.err,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              state.walletError!,
                              style: AppTheme.body(
                                12.5,
                                weight: FontWeight.w600,
                                color: AppTheme.err,
                              ).copyWith(height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ProCard(
                    color: AppTheme.champagne,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        const ProIconBadge(
                          icon: Icons.calendar_today,
                          size: 46,
                          gradient: AppTheme.goldGradient,
                          iconColor: AppTheme.darkText,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Daily check-in',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  15,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '+${EconomyCatalog.dailyRewardCoins} coins daily',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  12.5,
                                  weight: FontWeight.w600,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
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
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: GoldButton(
                          label: 'Recharge',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const RechargeScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GoldButton(
                          label: 'Withdraw',
                          ghost: true,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const WithdrawScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  ProSectionHeader(
                    title: 'Recent transactions',
                    trailing: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TransactionsScreen(),
                        ),
                      ),
                      child: const Text('See all'),
                    ),
                  ),
                  if (preview.isEmpty)
                    const ProEmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No wallet activity yet.',
                      compact: true,
                    )
                  else
                    ...preview.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ProCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                          child: Row(
                            children: [
                              ProIconBadge(
                                icon: t.amount > 0
                                    ? Icons.arrow_downward
                                    : t.amount < 0
                                    ? Icons.arrow_upward
                                    : Icons.receipt_long_outlined,
                                size: 42,
                                gradient: t.amount > 0
                                    ? const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [AppTheme.mint, AppTheme.ok],
                                      )
                                    : AppTheme.goldGradient,
                                iconColor: t.amount > 0
                                    ? Colors.white
                                    : AppTheme.darkText,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.body(
                                        14.5,
                                        weight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 1),
                                    Text(
                                      t.date,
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
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 104,
                                ),
                                child: Text(
                                  '${t.amount > 0 ? '+' : ''}${state.formatNumber(t.amount)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: AppTheme.body(
                                    14.5,
                                    weight: FontWeight.w800,
                                    color: t.amount > 0
                                        ? AppTheme.ok
                                        : AppTheme.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _glowOrb(double size, Color color) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.32), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }

  Widget _balanceChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Text(
        '$label $value',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTheme.body(12, weight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}
