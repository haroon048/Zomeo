import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_localization.dart';
import '../../models/commission_plan.dart';
import '../../models/salary_plan.dart';
import '../../models/user_profile.dart';
import '../../models/withdrawal_request.dart';
import '../../providers/app_state.dart';
import '../../services/commission_service.dart';
import '../../services/diamond_exchange_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/app_popup.dart';

/// Withdraw Diamonds, exact on the client design (Dec 26, 2026):
/// golden title, "Rate: 1 Dollar = 20,000 Diamonds" pill, exact
/// packages 80,000 = $4 First Package up to 2,000,000 = $100,
/// a blue Withdraw button on every row and no big bottom button.
/// Tapping Withdraw asks for the Coin Seller ID, confirms the
/// seller name, then gross diamonds leave the user, the 5%
/// Commission fee is shown and credited to the Owner commission
/// wallet, and net Diamonds x 2 coins land in the Coin Seller
/// portal wallet (20,000 Diamonds = $1, 1 Dollar = 60,000 Coins).
class WithdrawScreen extends StatelessWidget {
  const WithdrawScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              _header(context),
              const SizedBox(height: 10),
              Center(child: _ratePill()),
              const SizedBox(height: 10),
              Center(
                child: Text(
                  'Your valid Diamonds: ${state.formatNumber(state.beans)}'
                  '  •  ${DollarMath.usdFromBeans(state.beans)}'
                  '\nPending: ${state.formatNumber(state.pendingBeans)} '
                  'diamonds (monthly settlement ke baad withdraw '
                  'ho sakenge)',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w800,
                    color: AppTheme.muted,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              StreamBuilder<CommissionSettings>(
                stream: CommissionService().settingsStream(),
                builder: (context, snap) {
                  final fee = snap.data?.withdrawFeePercent ?? 5;
                  return Text(
                    'Withdraw fee: $fee% to Owner, shown on every '
                    'package before you confirm.',
                    textAlign: TextAlign.center,
                    style: AppTheme.body(
                      12,
                      weight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              for (
                var i = 0;
                i < DiamondExchangeService.withdrawPackages.length;
                i++
              ) ...[
                _packageRow(
                  context,
                  state,
                  DiamondExchangeService.withdrawPackages[i],
                  first: i == 0,
                ),
                const SizedBox(height: 12),
              ],
              const SizedBox(height: 2),
              Text(
                '•  Secure  •  Fast  •  Trusted Payout  •',
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  12,
                  weight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 22),
              Text('Transaction History', style: AppTheme.display(16)),
              const SizedBox(height: 8),
              _history(state),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.35),
              border: Border.all(color: AppTheme.gold, width: 1.4),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new,
              color: AppTheme.gold2,
              size: 18,
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              const Icon(Icons.diamond, size: 34, color: Color(0xFF64B5F6)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Withdraw Diamonds'.tr,
                  style: AppTheme.display(30, color: AppTheme.gold2),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 40),
      ],
    );
  }

  Widget _ratePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.gold.withValues(alpha: 0.8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Rate: ',
            style: AppTheme.body(
              15,
              weight: FontWeight.w800,
              color: AppTheme.text,
            ),
          ),
          Text(
            '1 Dollar',
            style: AppTheme.body(
              15,
              weight: FontWeight.w900,
              color: const Color(0xFF4CAF50),
            ),
          ),
          Text(
            ' = 20,000 Diamonds ',
            style: AppTheme.body(
              15,
              weight: FontWeight.w800,
              color: const Color(0xFF90CAF9),
            ),
          ),
          const Icon(Icons.diamond, size: 18, color: Color(0xFF64B5F6)),
        ],
      ),
    );
  }

  Widget _packageRow(
    BuildContext context,
    AppState state,
    int diamonds, {
    required bool first,
  }) {
    final usd = DiamondExchangeService.usdForWithdraw(diamonds);
    final enough = state.beans >= diamonds;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF3D060C), Color(0xFF5C0A12), Color(0xFF2B0509)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: enough ? 0.9 : 0.45),
              width: 1.4,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withValues(alpha: 0.16),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(Icons.diamond, size: 44, color: Color(0xFF64B5F6)),
              const SizedBox(width: 8),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.formatNumber(diamonds),
                            style: AppTheme.display(24, color: AppTheme.text),
                          ),
                          Text(
                            'Diamonds',
                            style: AppTheme.body(
                              12.5,
                              weight: FontWeight.w700,
                              color: const Color(0xFF90CAF9),
                            ),
                          ),
                          StreamBuilder<CommissionSettings>(
                            stream: CommissionService().settingsStream(),
                            builder: (context, snap) {
                              final feePercent =
                                  snap.data?.withdrawFeePercent ?? 5;
                              final fee = DiamondExchangeService.feeDiamonds(
                                diamonds,
                                feePercent,
                              );
                              final net = DiamondExchangeService.netDiamonds(
                                diamonds,
                                feePercent,
                              );
                              return Text(
                                'Fee $feePercent% (${state.formatNumber(fee)})'
                                ' • Net ${state.formatNumber(net)}',
                                style: AppTheme.body(
                                  10.5,
                                  weight: FontWeight.w700,
                                  color: AppTheme.muted,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.gold, width: 1.6),
                        ),
                        child: const Icon(
                          Icons.arrow_forward,
                          size: 17,
                          color: AppTheme.gold2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '\$$usd',
                        style: AppTheme.display(
                          28,
                          color: const Color(0xFF4CAF50),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _startWithdraw(context, state, diamonds),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF42A5F5), Color(0xFF1565C0)],
                    ),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    'Withdraw'.tr,
                    style: AppTheme.body(
                      14.5,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (first)
          Positioned(
            top: -10,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'FIRST PACKAGE',
                style: AppTheme.body(
                  10.5,
                  weight: FontWeight.w900,
                  color: AppTheme.darkText,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _history(AppState state) {
    if (state.myProfile == null) {
      return Text(
        'Sign in to see withdrawal history.',
        style: AppTheme.body(13, color: AppTheme.muted),
      );
    }
    return StreamBuilder<List<WithdrawalRequest>>(
      stream: state.phase5Service.myWithdrawalsStream(state.myProfile!.uid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'History could not load.',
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
            'No withdrawals yet.',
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
                      const Icon(
                        Icons.diamond,
                        size: 20,
                        color: Color(0xFF64B5F6),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${state.formatNumber(item.beansAmount)} '
                          'diamonds • '
                          '${DollarMath.usdFromBeans(item.beansAmount)}'
                          '${item.coinsAmount > 0 ? ' • ${state.formatNumber(item.coinsAmount)} coins to Coin Seller' : ''}'
                          '${item.feeDiamonds > 0 ? '\nCommission fee ${item.feePercent}%: ${state.formatNumber(item.feeDiamonds)} diamonds • Net ${state.formatNumber(item.netDiamonds)} diamonds' : ''}'
                          '${item.coinSellerName.isEmpty ? '' : '\nCoin Seller ${item.coinSellerName}'}',
                          style: AppTheme.body(13, weight: FontWeight.w700),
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
    );
  }

  Future<void> _startWithdraw(
    BuildContext context,
    AppState state,
    int diamonds,
  ) async {
    final profile = state.myProfile;
    if (profile == null) {
      _snack(context, 'Sign in first.');
      return;
    }
    final error = DiamondExchangeService.withdrawError(diamonds, state.beans);
    if (error != null) {
      _snack(context, error);
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CoinSellerConfirmSheet(
        state: state,
        profile: profile,
        diamonds: diamonds,
      ),
    );
  }

  void _snack(BuildContext context, String text) {
    AppPopup.show(context, text);
  }
}

/// Coin Seller ID confirm step: enter the ID, the seller name
/// shows for confirmation, then Confirm Withdraw sends the
/// diamonds and credits Coins = Diamonds x 2 to the seller.
class _CoinSellerConfirmSheet extends StatefulWidget {
  final AppState state;
  final UserProfile profile;
  final int diamonds;

  const _CoinSellerConfirmSheet({
    required this.state,
    required this.profile,
    required this.diamonds,
  });

  @override
  State<_CoinSellerConfirmSheet> createState() =>
      _CoinSellerConfirmSheetState();
}

class _CoinSellerConfirmSheetState extends State<_CoinSellerConfirmSheet> {
  final _idCtrl = TextEditingController();
  final _service = DiamondExchangeService();
  UserProfile? _seller;
  int _feePercent = CommissionPlan.defaultWithdrawFeePercent;
  bool _searching = false;
  bool _sending = false;
  String? _withdrawKey;
  String? _withdrawIntent;

  set _message(String? value) {
    if (value != null && value.trim().isNotEmpty && mounted) {
      AppPopup.show(context, value);
    }
  }

  @override
  void initState() {
    super.initState();
    CommissionService()
        .settings()
        .then((settings) {
          if (mounted) {
            setState(() => _feePercent = settings.withdrawFeePercent);
          }
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final fee = DiamondExchangeService.feeDiamonds(
      widget.diamonds,
      _feePercent,
    );
    final net = DiamondExchangeService.netDiamonds(
      widget.diamonds,
      _feePercent,
    );
    final coins = DiamondExchangeService.sellerCoinsForWithdraw(
      widget.diamonds,
      _feePercent,
    );
    final usd = DiamondExchangeService.usdForWithdraw(widget.diamonds);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        16,
        18,
        18 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Withdraw ${state.formatNumber(widget.diamonds)} Diamonds '
            '= \$$usd',
            style: AppTheme.display(19, color: AppTheme.gold2),
          ),
          const SizedBox(height: 6),
          Text(
            'Package: ${state.formatNumber(widget.diamonds)} diamonds '
            '(\$$usd). Commission fee $_feePercent%: '
            '${state.formatNumber(fee)} diamonds '
            '(${DollarMath.usdFromBeans(fee)}). Net after fee: '
            '${state.formatNumber(net)} diamonds '
            '(${DollarMath.usdFromBeans(net)}), so the Coin Seller '
            'receives ${state.formatNumber(coins)} coins in the '
            'Coin Seller portal wallet.',
            style: AppTheme.body(13, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _idCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => setState(() {
                    _seller = null;
                    _message = null;
                  }),
                  decoration: const InputDecoration(
                    labelText: 'Coin Seller ID',
                    hintText: 'Enter User ID',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _searching ? null : _search,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 13,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF42A5F5), Color(0xFF1565C0)],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    _searching ? '...' : 'Search',
                    style: AppTheme.body(
                      14.5,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_seller != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.card2,
                border: Border.all(color: AppTheme.selection, width: 1.4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.card,
                    backgroundImage: _seller!.avatarUrl.isEmpty
                        ? null
                        : NetworkImage(_seller!.avatarUrl),
                    child: _seller!.avatarUrl.isEmpty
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
                          _seller!.nickname,
                          style: AppTheme.body(15, weight: FontWeight.w900),
                        ),
                        Text(
                          'Coin Seller • ID ${_seller!.zomeoId}',
                          style: AppTheme.body(
                            12.5,
                            weight: FontWeight.w600,
                            color: AppTheme.muted,
                          ),
                        ),
                        Row(
                          children: [
                            const CoinIcon(size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${state.formatNumber(coins)} coins will '
                              'go to this Coin Seller',
                              style: AppTheme.body(
                                12.5,
                                weight: FontWeight.w800,
                                color: AppTheme.gold2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle, color: AppTheme.selection),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _sending ? null : _confirm,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  _sending ? 'Sending...' : 'Confirm Withdraw',
                  textAlign: TextAlign.center,
                  style: AppTheme.display(17, color: AppTheme.darkText),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _search() async {
    final id = _idCtrl.text.trim();
    if (id.isEmpty) {
      setState(() => _message = 'Enter the Coin Seller ID first.');
      return;
    }
    setState(() {
      _searching = true;
      _message = null;
      _seller = null;
    });
    try {
      final seller = await _service.findCoinSellerById(id);
      if (!mounted) return;
      if (seller == null) {
        setState(
          () => _message =
              'No account was found with this ID. Please check the ID and try again.',
        );
      } else if (seller.uid == widget.profile.uid) {
        setState(
          () => _message = 'Enter a Coin Seller ID other than your own ID.',
        );
      } else if (!DiamondExchangeService.isCoinSellerProfile(seller)) {
        setState(
          () => _message =
              '${seller.nickname} (ID ${seller.zomeoId}) is not a '
              'Coin Seller account.',
        );
      } else {
        setState(() => _seller = seller);
      }
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _message = friendlyErrorText(
          'The Coin Seller could not be loaded',
          error,
        ),
      );
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _confirm() async {
    final seller = _seller;
    if (seller == null) return;
    final error = DiamondExchangeService.withdrawError(
      widget.diamonds,
      widget.state.beans,
    );
    if (error != null) {
      setState(() => _message = error);
      return;
    }
    final intent = '${seller.uid}|${widget.diamonds}';
    if (_withdrawIntent != intent) {
      _withdrawIntent = intent;
      _withdrawKey =
          'withdraw_${widget.profile.uid}_'
          '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    }
    setState(() => _sending = true);
    try {
      await _service.withdrawPackage(
        profile: widget.profile,
        coinSeller: seller,
        diamonds: widget.diamonds,
        idempotencyKey: _withdrawKey,
      );
      _withdrawKey = null;
      _withdrawIntent = null;
      if (!mounted) return;
      Navigator.of(context).pop();
      AppPopup.success(
        context,
        'Withdrawal successful. '
        '${widget.state.formatNumber(widget.diamonds)} diamonds have '
        'been withdrawn through Coin Seller ${seller.nickname}.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _message = friendlyErrorText(
          'Withdraw could not be completed',
          error,
        ),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
