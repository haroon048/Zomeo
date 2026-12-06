import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});
  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _amountCtrl = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final methods = ['JazzCash', 'Easypaisa', 'Bank transfer'];
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Withdraw')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['Withdraw', 'Records'].map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 18),
                  child: InkWell(
                    onTap: () => state.setWithdrawTab(t),
                    child: Column(
                      children: [
                        Text(t, style: AppTheme.body(14, weight: FontWeight.w700, color: state.withdrawTab == t ? AppTheme.gold : AppTheme.muted)),
                        Container(height: 2, width: 40, margin: const EdgeInsets.only(top: 4), color: state.withdrawTab == t ? AppTheme.gold : Colors.transparent),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: state.withdrawTab == 'Records'
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: state.withdrawals.map((w) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                        child: Material(color: Colors.transparent, child: ListTile(
                          title: Text('${state.formatNumber(w['amount'] as int)} beans', style: AppTheme.body(14, weight: FontWeight.w700)),
                          subtitle: Text('${w['method']} - ${w['date']}', style: AppTheme.body(12, color: AppTheme.muted)),
                          trailing: Chip(label: Text(w['status'] as String)),
                        )),
                      );
                    }).toList(),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(gradient: AppTheme.balanceGradient, borderRadius: BorderRadius.circular(20), boxShadow: AppTheme.cardShadow),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Available beans', style: AppTheme.body(12, color: AppTheme.gold2)),
                              Text(state.formatNumber(state.beans), style: AppTheme.display(30).copyWith(color: Colors.white)),
                              Text('Minimum withdrawal 1,000 beans. Demo rate: 1,000 beans = \$1.00.', style: AppTheme.body(12, color: Colors.white.withValues(alpha: 0.75))),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text('Amount in beans', style: AppTheme.body(12, color: AppTheme.muted)),
                        const SizedBox(height: 6),
                        TextField(controller: _amountCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(hintText: '1000', errorText: _error)),
                        const SizedBox(height: 16),
                        Text('Payout method', style: AppTheme.body(12, color: AppTheme.muted)),
                        const SizedBox(height: 6),
                        ...methods.asMap().entries.map((e) {
                          final selected = state.selectedWithdrawMethod == e.key;
                          return InkWell(
                            onTap: () => setState(() => state.selectedWithdrawMethod = e.key),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(color: AppTheme.card, border: Border.all(color: selected ? AppTheme.gold : AppTheme.line), borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                              child: Row(
                                children: [
                                  Expanded(child: Text(e.value, style: AppTheme.body(14, weight: FontWeight.w700))),
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: selected ? AppTheme.gold : AppTheme.line, width: 2)),
                                    child: selected ? Center(child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppTheme.gold, shape: BoxShape.circle))) : null,
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: GoldButton(
                            label: 'Request withdrawal',
                            onPressed: () {
                              final amount = int.tryParse(_amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                              if (amount < 1000) {
                                setState(() => _error = 'Minimum withdrawal is 1,000 beans.');
                                return;
                              }
                              if (amount > state.beans) {
                                setState(() => _error = 'You only have ${state.formatNumber(state.beans)} beans.');
                                return;
                              }
                              state.withdraw(amount, methods[state.selectedWithdrawMethod]);
                              setState(() => _error = null);
                              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal requested')));
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
