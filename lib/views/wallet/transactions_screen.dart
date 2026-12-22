import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/chip_row.dart';

class TransactionsScreen extends StatelessWidget {
  final bool giftsOnly;
  const TransactionsScreen({super.key, this.giftsOnly = false});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final list = state.transactions.where((t) {
      if (giftsOnly) return t.type.startsWith('gift');
      final f = state.transactionFilter;
      if (f == 'All') return true;
      if (f == 'Gifts') return t.type.startsWith('gift');
      if (f == 'Store') return t.type == 'store';
      if (f == 'Rewards') return t.type == 'daily' || t.type == 'welcome';
      return true;
    }).toList();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(giftsOnly ? 'Gift records' : 'Transactions'),
      ),
      body: ProBackground(
        child: Column(
          children: [
            if (!giftsOnly)
              ChipRow(
                items: const ['All', 'Gifts', 'Store', 'Rewards'],
                selected: state.transactionFilter,
                onSelected: (v) => state.setTransactionFilter(v),
              ),
            Expanded(
              child: list.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(36),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.list,
                            size: 56,
                            color: AppTheme.gold,
                          ),
                          const SizedBox(height: 12),
                          Text('No transactions', style: AppTheme.display(16)),
                          Text(
                            'Nothing matches this filter yet.',
                            style: AppTheme.body(13, color: AppTheme.muted),
                          ),
                        ],
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: list
                          .map(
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
                                  leading: giftsOnly
                                      ? Container(
                                          width: 36,
                                          height: 36,
                                          decoration: BoxDecoration(
                                            color: AppTheme.gold.withValues(
                                              alpha: 0.12,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.card_giftcard,
                                            color: AppTheme.gold,
                                          ),
                                        )
                                      : null,
                                  title: Text(
                                    t.label,
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    t.date,
                                    style: AppTheme.body(
                                      12,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                  trailing: Text(
                                    '${t.amount > 0 ? '+' : ''}${state.formatNumber(t.amount)}',
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w700,
                                      color: t.amount > 0
                                          ? AppTheme.ok
                                          : AppTheme.text,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
