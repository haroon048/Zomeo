import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class RechargeScreen extends StatefulWidget {
  const RechargeScreen({super.key});
  @override
  State<RechargeScreen> createState() => _RechargeScreenState();
}

class _RechargeScreenState extends State<RechargeScreen> {
  String? _error;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final packs = MockData.packs();
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Recharge')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Choose a coin pack. Payments are simulated in this prototype.', style: AppTheme.body(12, color: AppTheme.muted)),
            const SizedBox(height: 12),
            ...packs.asMap().entries.map((e) {
              final selected = state.selectedPack == e.key;
              return InkWell(
                onTap: () => setState(() => state.selectedPack = e.key),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: selected ? AppTheme.card2 : AppTheme.card, border: Border.all(color: selected ? AppTheme.gold : AppTheme.line), borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                  child: Row(
                    children: [
                      Container(width: 36, height: 36, decoration: BoxDecoration(color: AppTheme.gold.withOpacity(0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.monetization_on, size: 22, color: AppTheme.gold)),
                      const SizedBox(width: 12),
                      Expanded(child: Text('${state.formatNumber(e.value.coins)} coins', style: AppTheme.body(14, weight: FontWeight.w700))),
                      Text('\$${e.value.price.toStringAsFixed(2)}', style: AppTheme.body(14, weight: FontWeight.w700)),
                      const SizedBox(width: 8),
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
            Text('Payment method', style: AppTheme.body(12, color: AppTheme.muted)),
            const SizedBox(height: 6),
            ...MockData.paymentMethods.asMap().entries.map((e) {
              final selected = state.selectedPayment == e.key;
              return InkWell(
                onTap: () => setState(() => state.selectedPayment = e.key),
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
            if (_error != null) Text(_error!, style: AppTheme.body(12, color: AppTheme.err)),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: GoldButton(label: 'Pay', onPressed: () => _confirm(context, state))),
          ],
        ),
      ),
    );
  }

  void _confirm(BuildContext context, AppState state) {
    final pack = MockData.packs()[state.selectedPack];
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Confirm payment', style: AppTheme.display(16)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: Text('${state.formatNumber(pack.coins)} coins', style: AppTheme.body(14, weight: FontWeight.w700))),
                Text('\$${pack.price.toStringAsFixed(2)}', style: AppTheme.body(14, weight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Text('Method: ${MockData.paymentMethods[state.selectedPayment]}. This is a simulated payment. No money moves.', style: AppTheme.body(12, color: AppTheme.muted)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Pay \$${pack.price.toStringAsFixed(2)}',
                onPressed: () async {
                  Navigator.of(context).pop();
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) => const AlertDialog(backgroundColor: AppTheme.card, content: Column(mainAxisSize: MainAxisSize.min, children: [CircularProgressIndicator(color: AppTheme.gold), SizedBox(height: 12), Text('Processing...', style: TextStyle(color: AppTheme.muted))])),
                  );
                  await Future.delayed(const Duration(milliseconds: 1300));
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  state.recharge(state.selectedPack);
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      backgroundColor: AppTheme.card,
                      title: const Text('Payment complete'),
                      content: Text('${state.formatNumber(pack.coins)} coins were added to your wallet.'),
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            Navigator.of(context).pop();
                          },
                          child: const Text('Done', style: TextStyle(color: AppTheme.gold)),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: GoldButton(label: 'Cancel', ghost: true, onPressed: () => Navigator.of(context).pop())),
          ],
        ),
      ),
    );
  }
}
