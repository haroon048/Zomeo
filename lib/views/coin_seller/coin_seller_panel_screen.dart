import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/salary_plan.dart';
import '../../models/withdrawal_request.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/coin_seller_service.dart';
import '../../services/error_text.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_popup.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/panel_records_card.dart';
import '../../widgets/pro_widgets.dart';
import 'transfer_coins_screen.dart';

/// Coin Seller panel. Only an ID with the Coin Seller tag/frame
/// (or the Global Manager) sees it. The seller recharges a buyer
/// ID from their separate Coin Seller wallet: Dollar Coin Reward
/// Sheet packs with
/// commission coins + automatic VIP reward, custom dollar/coin
/// recharge at 1 Dollar = 60,000 Coins, and VIP 1 to VIP 4 grant.
class CoinSellerPanelScreen extends StatefulWidget {
  const CoinSellerPanelScreen({super.key});

  @override
  State<CoinSellerPanelScreen> createState() => _CoinSellerPanelScreenState();
}

enum _RechargeMode { pack, dollars, coins }

class _CoinSellerPanelScreenState extends State<CoinSellerPanelScreen> {
  final _service = CoinSellerService();
  final _manager = ManagerService();
  final _buyerController = TextEditingController();
  final _amountController = TextEditingController();
  final _moveController = TextEditingController();

  UserProfile? _buyer;
  bool _searching = false;
  bool _busy = false;
  String? _saleKey;
  String? _saleIntent;
  String? _moveKey;
  String? _moveIntent;
  int _searchSeq = 0;

  set _message(String value) {
    if (value.trim().isNotEmpty && mounted) {
      AppPopup.show(context, value);
    }
  }

  _RechargeMode _mode = _RechargeMode.pack;
  int _packIndex = 0;
  int _vipTier = 4;

  @override
  void dispose() {
    _buyerController.dispose();
    _amountController.dispose();
    _moveController.dispose();
    super.dispose();
  }

  String _num(int value) {
    final text = value.abs().toString();
    final buf = StringBuffer(value < 0 ? '-' : '');
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buf.write(',');
      buf.write(text[i]);
    }
    return buf.toString();
  }

  int get _customAmount =>
      int.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0;

  int get _summaryCoins => switch (_mode) {
    _RechargeMode.pack => DepositReward.sheet[_packIndex].totalCoins,
    _RechargeMode.dollars => CoinSellerService.coinsForDollars(_customAmount),
    _RechargeMode.coins => _customAmount,
  };

  Future<void> _findBuyer() async {
    final query = _buyerController.text.trim();
    if (query.isEmpty) {
      setState(() => _message = 'Enter the buyer Mini Voice Party ID.');
      return;
    }
    final seq = ++_searchSeq;
    setState(() {
      _searching = true;
      _message = '';
    });
    try {
      final buyer = await _manager.findUser(query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _buyer = buyer;
        _message = buyer == null
            ? 'No user was found with this ID. Check the ID and try again.'
            : '';
      });
    } catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(
        () => _message = friendlyErrorText('The buyer could not be loaded', e),
      );
    } finally {
      if (mounted && seq == _searchSeq) {
        setState(() => _searching = false);
      }
    }
  }

  Future<bool> _confirm(
    String title,
    String body, {
    String? intent,
    bool isMove = false,
  }) async {
    if (_busy) return false;
    // Intent-bound idempotency: same details retry with the same
    // key (no double deduct); changed buyer/amount/mode starts a
    // new sale/move instead of returning the previous one.
    if (intent == null) {
      // Withdrawal review has its own request-id idempotency.
    } else if (isMove) {
      if (_moveIntent != intent) {
        _moveIntent = intent;
        _moveKey =
            'coin_seller_move_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
      }
    } else if (_saleIntent != intent) {
      _saleIntent = intent;
      _saleKey =
          'coin_sale_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    }
    setState(() => _busy = true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.card2,
        title: Text(title, style: AppTheme.display(18)),
        content: Text(body, style: AppTheme.body(14, color: AppTheme.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          GoldButton(
            label: 'Confirm',
            small: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (ok != true && mounted) setState(() => _busy = false);
    return ok ?? false;
  }

  Future<void> _recharge() async {
    final state = context.read<AppState>();
    final seller = state.myProfile;
    final buyer = _buyer;
    if (seller == null) return;
    if (buyer == null) {
      setState(() => _message = 'Find the buyer ID first, then recharge.');
      return;
    }
    final pack = DepositReward.sheet[_packIndex];
    final summary = switch (_mode) {
      _RechargeMode.pack =>
        '\$${pack.depositUsd} pack: ${_num(pack.baseCoins)} coins + '
            '${_num(pack.commissionCoins)} commission = '
            '${_num(pack.totalCoins)} coins, with ${pack.vipReward}.',
      _RechargeMode.dollars =>
        '\$$_customAmount recharge: ${_num(_summaryCoins)} coins '
            '(1 Dollar = 60,000 Coins).',
      _RechargeMode.coins => '${_num(_summaryCoins)} coins recharge.',
    };
    final ok = await _confirm(
      'Recharge ${buyer.nickname}?',
      '$summary\n\n${_num(_summaryCoins)} coins will be deducted from '
          'your Coin Seller wallet and credited to ID '
          '${buyer.zomeoId.isEmpty ? buyer.uid : buyer.zomeoId}.',
      intent:
          'recharge|${buyer.uid}|$_mode|$_packIndex|$_customAmount',
      isMove: false,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      final sale = switch (_mode) {
        _RechargeMode.pack => await _service.rechargePack(
          seller: seller,
          buyer: buyer,
          pack: pack,
          idempotencyKey: _saleKey,
        ),
        _RechargeMode.dollars => await _service.rechargeDollars(
          seller: seller,
          buyer: buyer,
          dollars: _customAmount,
          idempotencyKey: _saleKey,
        ),
        _RechargeMode.coins => await _service.rechargeCoins(
          seller: seller,
          buyer: buyer,
          coins: _customAmount,
          idempotencyKey: _saleKey,
        ),
      };
      _saleKey = null;
      _saleIntent = null;
      if (!mounted) return;
      setState(() {
        _message =
            '${_num(sale.totalCoins)} coins have been credited to '
            '${buyer.nickname}'
            '${sale.vipTier > 0 ? ' with VIP ${sale.vipTier}' : ''}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () =>
            _message = friendlyErrorText('Recharge could not be completed', e),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _moveOwnCoins() async {
    final state = context.read<AppState>();
    final seller = state.myProfile;
    if (seller == null) return;
    final coins =
        int.tryParse(_moveController.text.replaceAll(',', '').trim()) ?? 0;
    if (coins < 1) {
      setState(
        () => _message =
            'Enter the coins to move into your '
            'Coin Seller wallet.',
      );
      return;
    }
    final ok = await _confirm(
      'Move coins to Coin Seller wallet?',
      '${_num(coins)} coins will move from your personal wallet '
          'into your separate Coin Seller wallet. Recharge and '
          'Transfer deduct only from the Coin Seller wallet.',
      intent: 'move|$coins',
      isMove: true,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      await _service.moveOwnCoins(
        seller: seller,
        coins: coins,
        idempotencyKey: _moveKey,
      );
      _moveKey = null;
      _moveIntent = null;
      if (!mounted) return;
      setState(() {
        _message =
            '${_num(coins)} coins have been moved to your Coin Seller wallet.';
        _moveController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _message = friendlyErrorText('Coins could not be moved', e),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _grantVip() async {
    final state = context.read<AppState>();
    final seller = state.myProfile;
    final buyer = _buyer;
    if (seller == null) return;
    if (buyer == null) {
      setState(() => _message = 'Find the buyer ID first, then give VIP.');
      return;
    }
    final ok = await _confirm(
      'Give VIP $_vipTier to ${buyer.nickname}?',
      'VIP $_vipTier frame and tag will be applied to ID '
          '${buyer.zomeoId.isEmpty ? buyer.uid : buyer.zomeoId} '
          'for ${CoinSellerService.manualVipDays} days.',
      intent: 'vip|${buyer.uid}|$_vipTier',
      isMove: false,
    );
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      await _service.grantVip(
        seller: seller,
        buyer: buyer,
        tier: _vipTier,
        idempotencyKey: _saleKey,
      );
      _saleKey = null;
      _saleIntent = null;
      if (!mounted) return;
      setState(
        () => _message = 'VIP $_vipTier has been applied to ${buyer.nickname}.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _message = friendlyErrorText('VIP could not be applied', e),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    const appBar = PanelAppBar(
      title: 'Coin Seller Panel',
      subtitle: 'Coins recharge • VIP rewards',
      coinIcon: true,
    );
    if (!state.canSeeCoinSellerPanel) {
      return const Scaffold(
        appBar: appBar,
        body: ProBackground(
          child: PanelAccessMessage(
            title: 'Coin Seller Panel',
            message:
                'Coin Seller access is not enabled for this account. '
                'The panel opens on the ID with the Coin Seller tag.',
          ),
        ),
      );
    }
    final profile = state.myProfile;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: appBar,
      body: ProBackground(
        child: StreamBuilder<CoinSellerWallet>(
          stream: _service.sellerWalletStream(profile?.uid ?? ''),
          builder: (context, walletSnapshot) {
            final sellerWallet =
                walletSnapshot.data ?? const CoinSellerWallet();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                if (walletSnapshot.hasError) ...[
                  ProCard(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Coin Seller wallet could not load. Check '
                      'connection and try again.',
                      style: AppTheme.body(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppTheme.champagne,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                _sellerHeader(state, profile, sellerWallet),
                const SizedBox(height: 14),
                const PanelRecordsCard(
                  role: 'coinseller',
                  title: 'Coin Seller Record',
                ),
                const SizedBox(height: 14),
                _moveCoinsCard(state),
                const SizedBox(height: 14),
                InkWell(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const TransferCoinsScreen(),
                    ),
                  ),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.swap_horiz_rounded,
                          size: 24,
                          color: AppTheme.darkText,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Transfer Coins',
                          style: AppTheme.display(18, color: AppTheme.darkText),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                PanelCard(
                  title: 'Find Buyer',
                  subtitle: 'Mini Voice Party ID, email or name',
                  icon: Icons.person_search_outlined,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _buyerController,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _findBuyer(),
                            onChanged: (_) {
                              if (_buyer != null) {
                                setState(() => _buyer = null);
                              }
                            },
                            decoration: const InputDecoration(
                              hintText: 'Buyer ID',
                              prefixIcon: Icon(Icons.badge_outlined),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        GoldButton(
                          label: _searching ? 'Finding...' : 'Find',
                          small: true,
                          onPressed: _searching ? null : _findBuyer,
                        ),
                      ],
                    ),
                    if (_buyer != null) ...[
                      const SizedBox(height: 12),
                      _buyerCard(_buyer!),
                    ],
                  ],
                ),
                PanelCard(
                  title: 'Coins Recharge',
                  subtitle:
                      '1 Dollar = 60,000 Coins • paid from Coin Seller wallet',
                  coinIcon: true,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _modeChip(_RechargeMode.pack, 'Reward packs'),
                        _modeChip(_RechargeMode.dollars, 'Custom dollars'),
                        _modeChip(_RechargeMode.coins, 'Custom coins'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (_mode == _RechargeMode.pack)
                      ...DepositReward.sheet.asMap().entries.map(
                        (entry) => _packTile(entry.key, entry.value),
                      )
                    else
                      TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: _mode == _RechargeMode.dollars
                              ? 'Dollar amount'
                              : 'Coin amount',
                          prefixIcon: const Padding(
                            padding: EdgeInsets.all(10),
                            child: CoinIcon(size: 24),
                          ),
                          suffixText: _mode == _RechargeMode.dollars
                              ? '= ${_num(_summaryCoins)} coins'
                              : 'coins',
                        ),
                      ),
                    const SizedBox(height: 14),
                    _summaryRow(sellerWallet.coins),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: GoldButton(
                        label: _busy ? 'Please wait...' : 'Recharge Buyer',
                        onPressed: _busy ? null : _recharge,
                      ),
                    ),
                  ],
                ),
                PanelCard(
                  title: 'VIP 1 to VIP 4',
                  subtitle:
                      'Coin Seller VIP grant • ${CoinSellerService.manualVipDays} days',
                  icon: Icons.workspace_premium_outlined,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var tier = 1; tier <= 4; tier++)
                          ChoiceChip(
                            label: Text('VIP $tier'),
                            selected: _vipTier == tier,
                            onSelected: (_) => setState(() => _vipTier = tier),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: GoldButton(
                        label: _busy ? 'Please wait...' : 'Give VIP $_vipTier',
                        onPressed: _busy ? null : _grantVip,
                      ),
                    ),
                  ],
                ),
                PanelCard(
                  title: 'Withdrawal Requests',
                  subtitle:
                      '20,000 Diamond = \$1 • package withdraw coins '
                      'land in your Coin Seller wallet, old pending '
                      'requests approve only after paying the user',
                  icon: Icons.account_balance_wallet_outlined,
                  children: [_withdrawalsList(state, profile?.uid ?? '')],
                ),
                PanelCard(
                  title: 'Recent Sales',
                  subtitle: 'Your latest coin recharges and VIP grants',
                  icon: Icons.receipt_long_outlined,
                  children: [_salesList(profile?.uid ?? '')],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _withdrawalsList(AppState state, String sellerUid) {
    if (sellerUid.isEmpty) {
      return Text(
        'Sign in to see withdrawal requests.',
        style: AppTheme.body(13, color: AppTheme.muted),
      );
    }
    return StreamBuilder<List<WithdrawalRequest>>(
      stream: state.phase5Service.coinSellerWithdrawalsStream(sellerUid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Withdrawal requests could not load. Please try again in a moment.',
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
          children: snapshot.data!.map((item) {
            final pending = item.status == 'pending';
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.card2,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.diamond,
                        size: 18,
                        color: Color(0xFF64B5F6),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${_num(item.beansAmount)} diamonds • '
                          '${DollarMath.usdFromBeans(item.beansAmount)}',
                          style: AppTheme.body(14, weight: FontWeight.w900),
                        ),
                      ),
                      Text(
                        item.status,
                        style: AppTheme.body(
                          12,
                          weight: FontWeight.w800,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.coinsAmount > 0
                        ? '${item.nickname} • ${_num(item.coinsAmount)} '
                              'coins received in Coin Seller wallet'
                        : '${item.nickname} • ${item.method} '
                              '••••${item.accountLastDigits} • '
                              '${item.accountTitle}',
                    style: AppTheme.body(
                      12.5,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                  if (pending) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: GoldButton(
                            label: 'Approve',
                            small: true,
                            onPressed: _busy
                                ? null
                                : () => _reviewWithdrawal(
                                    state,
                                    item,
                                    'approved',
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GoldButton(
                            label: 'Reject',
                            small: true,
                            onPressed: _busy
                                ? null
                                : () => _reviewWithdrawal(
                                    state,
                                    item,
                                    'rejected',
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _reviewWithdrawal(
    AppState state,
    WithdrawalRequest item,
    String status,
  ) async {
    final ok = await _confirm(
      status == 'approved' ? 'Approve withdrawal?' : 'Reject withdrawal?',
      status == 'approved'
          ? 'Approve only after you have paid ${item.nickname} '
                '${DollarMath.usdFromBeans(item.beansAmount)} for '
                '${_num(item.beansAmount)} diamonds. The app does '
                'not send the money.'
          : 'Rejecting returns ${_num(item.beansAmount)} diamonds '
                'to ${item.nickname}.',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await state.phase5Service.reviewWithdrawal(
        requestId: item.id,
        adminUid: state.myProfile?.uid ?? '',
        status: status,
        note: status == 'approved'
            ? 'Paid by Coin Seller'
            : 'Rejected by Coin Seller',
        ownerUid: item.uid,
        beansAmount: item.beansAmount,
      );
      if (!mounted) return;
      setState(
        () => _message = status == 'approved'
            ? 'The withdrawal has been approved.'
            : 'The withdrawal has been rejected and the diamonds have been returned.',
      );
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _message = friendlyErrorText(
          'Withdrawal could not be updated',
          error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _moveCoinsCard(AppState state) {
    return PanelCard(
      title: 'Load Coin Seller Wallet',
      subtitle: 'Separate selling wallet only',
      icon: Icons.account_balance_wallet_outlined,
      children: [
        Row(
          children: [
            const CoinIcon(size: 30),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _moveController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'Coins to move from personal wallet',
                ),
              ),
            ),
            const SizedBox(width: 10),
            GoldButton(
              label: _busy ? 'Please wait...' : 'Move Coins',
              small: true,
              onPressed: _busy ? null : _moveOwnCoins,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'The Global Manager can also load this wallet from the '
          'Global Manager Panel. Sales never touch personal coins.',
          style: AppTheme.body(
            12.5,
            weight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
      ],
    );
  }

  Widget _sellerHeader(
    AppState state,
    UserProfile? profile,
    CoinSellerWallet sellerWallet,
  ) {
    return ProCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/tags/coin-seller-tag.webp',
                height: 44,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const CoinIcon(size: 40),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?.nickname ?? 'Coin Seller',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(19),
                    ),
                    Text(
                      'ID ${profile?.zomeoId.isNotEmpty == true ? profile!.zomeoId : '-'}'
                      ' • 1 Dollar = 60,000 Coins',
                      style: AppTheme.body(
                        12.5,
                        weight: FontWeight.w700,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Personal ID coins never show in the Coin Seller panel;
          // only the separate selling wallet balance is shown.
          _statBox(
            'Coin Seller wallet',
            '${_num(sellerWallet.coins)} coins',
            Icons.account_balance_wallet_outlined,
          ),
          const SizedBox(height: 10),
          Text(
            'Recharge and Transfer deduct only from the separate Coin '
            'Seller wallet (${_num(sellerWallet.coins)} coins, '
            '${DollarMath.usdFromCoins(sellerWallet.coins)}), never from '
            'your personal wallet. Pack commission coins and the VIP '
            'reward are applied automatically.',
            style: AppTheme.body(
              12.5,
              weight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.selection.withValues(alpha: 0.30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppTheme.selection),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    11.5,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.display(16, color: AppTheme.champagne),
          ),
        ],
      ),
    );
  }

  Widget _buyerCard(UserProfile buyer) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.selection.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.card2,
            backgroundImage: buyer.avatarUrl.startsWith('https://')
                ? NetworkImage(buyer.avatarUrl)
                : null,
            child: buyer.avatarUrl.startsWith('https://')
                ? null
                : Text(
                    buyer.nickname.isEmpty
                        ? '?'
                        : buyer.nickname.characters.first.toUpperCase(),
                    style: AppTheme.display(18, color: AppTheme.champagne),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  buyer.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    15,
                    weight: FontWeight.w800,
                    color: AppTheme.text,
                  ),
                ),
                Text(
                  'ID ${buyer.zomeoId.isEmpty ? '-' : buyer.zomeoId}'
                  '${buyer.vipTier > 0 ? ' • VIP ${buyer.vipTier}' : ''}'
                  '${buyer.svipTier > 0 ? ' • SVIP ${buyer.svipTier}' : ''}',
                  style: AppTheme.body(
                    12.5,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.check_circle_outline_rounded,
            color: AppTheme.selection,
          ),
        ],
      ),
    );
  }

  Widget _modeChip(_RechargeMode mode, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _mode == mode,
      onSelected: (_) => setState(() => _mode = mode),
    );
  }

  Widget _packTile(int index, DepositReward pack) {
    final selected = _packIndex == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _packIndex = index),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.selection.withValues(alpha: 0.14)
                : Colors.black.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppTheme.selection
                  : AppTheme.selection.withValues(alpha: 0.25),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 74,
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: AppTheme.selectionGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '\$${_num(pack.depositUsd)}',
                  style: AppTheme.display(17, color: AppTheme.darkText),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_num(pack.totalCoins)} coins',
                      style: AppTheme.display(17, color: AppTheme.champagne),
                    ),
                    Text(
                      '${_num(pack.baseCoins)} + '
                      '${_num(pack.commissionCoins)} commission',
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w700,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    color: AppTheme.selection,
                    size: 20,
                  ),
                  Text(
                    pack.vipReward,
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w800,
                      color: AppTheme.champagne,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(int sellerCoins) {
    final enough = _summaryCoins > 0 && _summaryCoins <= sellerCoins;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.selection.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _buyer == null
                  ? 'Buyer: not selected'
                  : 'Buyer: ${_buyer!.nickname}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                13,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
          ),
          const CoinIcon(size: 24),
          const SizedBox(width: 6),
          Text(
            '${_num(_summaryCoins)} coins',
            style: AppTheme.display(
              16,
              color: enough ? AppTheme.champagne : AppTheme.err,
            ),
          ),
        ],
      ),
    );
  }

  Widget _salesList(String sellerUid) {
    if (sellerUid.isEmpty) {
      return Text(
        'No sales yet.',
        style: AppTheme.body(13, color: AppTheme.muted),
      );
    }
    return StreamBuilder<List<CoinSellerSale>>(
      stream: _service.salesStream(sellerUid),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Sales history could not load. Please try again in a little while.',
            style: AppTheme.body(13, color: AppTheme.muted),
          );
        }
        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final sales = snapshot.data!;
        if (sales.isEmpty) {
          return Text(
            'No sales yet. Your first recharge will show here.',
            style: AppTheme.body(13, color: AppTheme.muted),
          );
        }
        final totalCoins = sales.fold<int>(0, (sum, s) => sum + s.totalCoins);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${sales.length} recent sales • ${_num(totalCoins)} coins sold',
              style: AppTheme.body(
                12.5,
                weight: FontWeight.w800,
                color: AppTheme.champagne,
              ),
            ),
            const SizedBox(height: 10),
            for (final sale in sales.take(20))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: AppTheme.selection,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sale.totalCoins > 0
                                ? '${_num(sale.totalCoins)} coins '
                                      '${sale.kind == 'transfer' ? 'transferred to' : 'to'} '
                                      '${sale.buyerName}'
                                : 'VIP ${sale.vipTier} to ${sale.buyerName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              13.5,
                              weight: FontWeight.w800,
                              color: AppTheme.text,
                            ),
                          ),
                          Text(
                            [
                              if (sale.buyerZomeoId.isNotEmpty)
                                'ID ${sale.buyerZomeoId}',
                              if (sale.depositUsd > 0) '\$${sale.depositUsd}',
                              if (sale.commissionCoins > 0)
                                '+${_num(sale.commissionCoins)} commission',
                              if (sale.vipTier > 0)
                                'VIP ${sale.vipTier}'
                                    '${sale.vipDays > 0 ? ' • ${sale.vipDays} days' : ' • Permanent'}',
                              if (sale.note.isNotEmpty) sale.note,
                            ].join(' • '),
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
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
