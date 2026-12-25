import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/salary_plan.dart';
import '../../models/withdrawal_request.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/gold_button.dart';

class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _amountCtrl = TextEditingController();
  final _digitsCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  String _method = WithdrawalRequest.methods.first;
  bool _sending = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _digitsCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Withdraw', style: AppTheme.display(20)),
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: AppTheme.balanceGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${state.formatNumber(state.beans)} beans • '
                    '${DollarMath.usdFromBeans(state.beans)}',
                    style: AppTheme.display(26).copyWith(color: Colors.white),
                  ),
                  Text(
                    'Withdrawal payout is not live yet. You can submit a '
                    'request for review; no money is sent and beans are not '
                    'deducted until trusted payout setup is complete.',
                    style: AppTheme.body(13, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Request withdrawal', style: AppTheme.display(16)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: WithdrawalRequest.methods.map((method) {
                return ChoiceChip(
                  label: Text(method),
                  selected: _method == method,
                  selectedColor: AppTheme.selection,
                  onSelected: (_) => setState(() => _method = method),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Beans amount',
                hintText: 'Minimum 1000 beans',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _digitsCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Account last 4 digits only',
                hintText: 'Do not enter full account number',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Account title'),
            ),
            const SizedBox(height: 16),
            GoldButton(
              label: _sending ? 'Sending...' : 'Submit request',
              onPressed: _sending ? null : () => _submit(state),
            ),
            const SizedBox(height: 22),
            Text('Your requests', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            if (state.myProfile == null)
              Text(
                'Sign in to see withdrawal requests.',
                style: AppTheme.body(13, color: AppTheme.muted),
              )
            else
              StreamBuilder<List<WithdrawalRequest>>(
                stream: state.phase5Service.myWithdrawalsStream(
                  state.myProfile!.uid,
                ),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text(
                      'Requests could not load.',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppTheme.gold),
                    );
                  }
                  if (snapshot.data!.isEmpty) {
                    return Text(
                      'No withdrawal requests yet.',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    );
                  }
                  return Column(
                    children: snapshot.data!
                        .map(
                          (item) => Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.card,
                              border: Border.all(color: AppTheme.line),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.beansAmount} beans • ${item.method} '
                                    '••••${item.accountLastDigits}',
                                    style: AppTheme.body(
                                      13,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  item.status,
                                  style: AppTheme.body(
                                    12,
                                    color: AppTheme.muted,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(AppState state) async {
    final profile = state.myProfile;
    if (profile == null) {
      _snack('Sign in first.');
      return;
    }
    final amount = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    final error = WithdrawalRequest.validate(
      beansAmount: amount,
      availableBeans: state.beans,
      method: _method,
      accountLastDigits: _digitsCtrl.text,
      accountTitle: _titleCtrl.text,
    );
    if (error != null) {
      _snack(error);
      return;
    }
    setState(() => _sending = true);
    try {
      await state.phase5Service.createWithdrawal(
        profile: profile,
        beansAmount: amount,
        method: _method,
        accountLastDigits: _digitsCtrl.text,
        accountTitle: _titleCtrl.text,
      );
      _amountCtrl.clear();
      _digitsCtrl.clear();
      _snack('Withdrawal request submitted for review. No payout sent yet.');
    } catch (_) {
      _snack('Request could not send. Check internet and Firestore rules.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}
