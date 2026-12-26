import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_localization.dart';
import '../../models/salary_plan.dart';
import '../../models/user_profile.dart';
import '../../models/withdrawal_request.dart';
import '../../providers/app_state.dart';
import '../../services/diamond_exchange_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/gold_button.dart';

/// Withdraw diamonds through a Coin Seller account
/// (client voice, Dec 26, 2026): rate 20,000 Diamond = $1,
/// the Coin Seller accounts show inside Withdraw and the user
/// selects one. Diamonds are held on submit; the Coin Seller
/// approves after paying the user, or rejects and the diamonds
/// return. In-app payout is not live yet.
class WithdrawScreen extends StatefulWidget {
  const WithdrawScreen({super.key});

  @override
  State<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends State<WithdrawScreen> {
  final _amountCtrl = TextEditingController();
  final _digitsCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _exchange = DiamondExchangeService();
  String _method = WithdrawalRequest.methods.first;
  bool _sending = false;
  UserProfile? _coinSeller;
  late final Future<List<UserProfile>> _sellersFuture = _exchange
      .coinSellerAccounts();

  @override
  void dispose() {
    _amountCtrl.dispose();
    _digitsCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  int get _amount =>
      int.tryParse(_amountCtrl.text.replaceAll(',', '').trim()) ?? 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Withdraw'.tr, style: AppTheme.display(20)),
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
                border: Border.all(color: AppTheme.gold.withValues(alpha: 0.7)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.diamond,
                        color: Color(0xFF64B5F6),
                        size: 26,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${state.formatNumber(state.beans)} diamonds • '
                          '${DollarMath.usdFromBeans(state.beans)}',
                          style: AppTheme.display(
                            24,
                          ).copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '20,000 Diamond = \$1',
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w900,
                      color: AppTheme.gold2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select a Coin Seller account below. Your diamonds '
                    'are held when you submit; the Coin Seller pays '
                    'you and approves, or rejects and the diamonds '
                    'return to your wallet. In-app payout is not live '
                    'yet, so no money is sent inside the app.',
                    style: AppTheme.body(13, color: Colors.white70),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Coin Seller'.tr, style: AppTheme.display(16)),
            const SizedBox(height: 10),
            _coinSellerAccounts(state),
            const SizedBox(height: 18),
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
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Diamonds amount',
                hintText: 'Minimum ${WithdrawalRequest.minimumBeans} diamonds',
                suffixText: _amount > 0
                    ? '= ${DollarMath.usdFromBeans(_amount)}'
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _digitsCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
                                    '${state.formatNumber(item.beansAmount)} '
                                    'diamonds • '
                                    '${DollarMath.usdFromBeans(item.beansAmount)}'
                                    '${item.coinSellerName.isEmpty ? '' : ' • Coin Seller ${item.coinSellerName}'}'
                                    '\n${item.method} '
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

  Widget _coinSellerAccounts(AppState state) {
    return FutureBuilder<List<UserProfile>>(
      future: _sellersFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.gold),
          );
        }
        final sellers = (snapshot.data ?? const <UserProfile>[])
            .where((seller) => seller.uid != state.myProfile?.uid)
            .toList();
        if (snapshot.hasError || sellers.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card,
              border: Border.all(color: AppTheme.line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'No Coin Seller account is available yet. A Coin '
              'Seller account appears here when the Global Manager '
              'gives an ID the Coin Seller tag.',
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          );
        }
        return Column(
          children: sellers.map((seller) {
            final selected = _coinSeller?.uid == seller.uid;
            return GestureDetector(
              onTap: () => setState(() => _coinSeller = seller),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: selected ? AppTheme.card2 : AppTheme.card,
                  border: Border.all(
                    color: selected ? AppTheme.selection : AppTheme.line,
                    width: selected ? 1.6 : 1,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.card2,
                      backgroundImage: seller.avatarUrl.isEmpty
                          ? null
                          : NetworkImage(seller.avatarUrl),
                      child: seller.avatarUrl.isEmpty
                          ? const Icon(
                              Icons.storefront_outlined,
                              color: AppTheme.gold2,
                            )
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            seller.nickname,
                            style: AppTheme.body(14.5, weight: FontWeight.w800),
                          ),
                          Text(
                            'Coin Seller'
                            '${seller.zomeoId.isEmpty ? '' : ' • ID ${seller.zomeoId}'}',
                            style: AppTheme.body(
                              12,
                              weight: FontWeight.w600,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      selected
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: selected ? AppTheme.selection : AppTheme.muted,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _submit(AppState state) async {
    final profile = state.myProfile;
    if (profile == null) {
      _snack('Sign in first.');
      return;
    }
    final seller = _coinSeller;
    if (seller == null) {
      _snack('Select a Coin Seller account first.');
      return;
    }
    final error = WithdrawalRequest.validate(
      beansAmount: _amount,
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
        beansAmount: _amount,
        method: _method,
        accountLastDigits: _digitsCtrl.text,
        accountTitle: _titleCtrl.text,
        coinSeller: seller,
      );
      _amountCtrl.clear();
      _digitsCtrl.clear();
      _snack(
        'Withdrawal request sent to Coin Seller ${seller.nickname}. '
        'Diamonds are held until the Coin Seller approves.',
      );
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
