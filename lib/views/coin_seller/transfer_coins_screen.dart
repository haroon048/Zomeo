import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/coin_seller_service.dart';
import '../../services/error_text.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

/// Coin Seller Transfer Coins screen, built exactly on the design
/// Haroon sent: golden coin header, My Coins Balance card with Available
/// to Transfer, Recipient search by User ID with the found user
/// card (DP, name, ID, VIP), Enter Coins Amount with 1,000 /
/// 5,000 / 10,000 quick amounts, You will send + Transfer Fee
/// FREE, Add a Note (Optional) 0/100, Total Deduction, Confirm
/// Transfer and Secure & Instant Transfer. App red/gold theme.
///
/// The transfer is real: coins leave the separate Coin Seller
/// wallet (never personal coins) and reach
/// the recipient wallet in one transaction, with the note saved
/// on the sale receipt and shown in the recipient notification.
class TransferCoinsScreen extends StatefulWidget {
  const TransferCoinsScreen({super.key});

  @override
  State<TransferCoinsScreen> createState() => _TransferCoinsScreenState();
}

class _TransferCoinsScreenState extends State<TransferCoinsScreen> {
  final _service = CoinSellerService();
  final _manager = ManagerService();
  final _recipientController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  UserProfile? _recipient;
  bool _searching = false;
  bool _busy = false;
  String? _transferKey;
  int _searchSeq = 0;
  String _message = '';
  bool _messageOk = false;
  int _sellerCoins = 0;

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    _noteController.dispose();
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

  int get _amount =>
      int.tryParse(_amountController.text.replaceAll(',', '').trim()) ?? 0;

  Future<void> _search() async {
    final query = _recipientController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _message = 'Enter the recipient User ID first.';
        _messageOk = false;
      });
      return;
    }
    final seq = ++_searchSeq;
    setState(() {
      _searching = true;
      _message = '';
    });
    try {
      final user = await _manager.findUser(query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _recipient = user;
        _message = user == null
            ? 'No user was found with this ID. Check the ID and try again.'
            : '';
        _messageOk = false;
      });
    } catch (e) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _message = friendlyErrorText('Recipient could not be found', e);
        _messageOk = false;
      });
    } finally {
      if (mounted && seq == _searchSeq) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _confirmTransfer() async {
    if (_busy) return;
    final state = context.read<AppState>();
    final seller = state.myProfile;
    final recipient = _recipient;
    if (seller == null) return;
    if (recipient == null) {
      setState(() {
        _message = 'Search and select the recipient ID first.';
        _messageOk = false;
      });
      return;
    }
    if (recipient.uid == seller.uid) {
      setState(() {
        _message = 'You cannot transfer coins to your own ID.';
        _messageOk = false;
      });
      return;
    }
    final error = CoinSellerService.transferError(_amount, _sellerCoins);
    if (error != null) {
      setState(() {
        _message = error;
        _messageOk = false;
      });
      return;
    }
    final note = _noteController.text.trim();
    // Lock before the dialog opens: double-tap cannot open two
    // confirms. Same key is reused on retry until success.
    _transferKey ??=
        'coin_sale_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    setState(() => _busy = true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.card2,
        title: Text('Confirm Transfer', style: AppTheme.display(18)),
        content: Text(
          '${_num(_amount)} coins will be deducted from your Coin Seller wallet '
          'and sent to ${recipient.nickname} '
          '(ID ${recipient.zomeoId.isEmpty ? '-' : recipient.zomeoId}).'
          '${note.isEmpty ? '' : '\n\nNote: $note'}'
          '\n\nTransfer Fee: FREE',
          style: AppTheme.body(14, color: AppTheme.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm Transfer'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) {
      if (mounted) setState(() => _busy = false);
      return;
    }
    setState(() => _message = '');
    try {
      final sale = await _service.transferCoins(
        seller: seller,
        recipient: recipient,
        coins: _amount,
        note: note,
        idempotencyKey: _transferKey,
      );
      _transferKey = null;
      if (!mounted) return;
      setState(() {
        _message =
            'Done. ${_num(sale.totalCoins)} coins transferred to '
            '${recipient.nickname} instantly.';
        _messageOk = true;
        _amountController.clear();
        _noteController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _message = friendlyErrorText('Transfer failed', e);
        _messageOk = false;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.canSeeCoinSellerPanel) {
      return const Scaffold(
        body: ProBackground(
          child: PanelAccessMessage(
            title: 'Transfer Coins',
            message:
                'Coin Seller access is not enabled for this account. '
                'Transfer opens on the ID with the Coin Seller tag.',
          ),
        ),
      );
    }
    final profile = state.myProfile;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1C0508), Color(0xFF0D0305), Color(0xFF180307)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
            children: [
              _header(profile),
              const SizedBox(height: 16),
              StreamBuilder<CoinSellerWallet>(
                stream: _service.sellerWalletStream(profile?.uid ?? ''),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _balanceCard(
                      _sellerCoins,
                      error:
                          'Coin Seller wallet could not load. '
                          'Check connection / publish latest rules, '
                          'then reopen.',
                    );
                  }
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return _balanceCard(_sellerCoins, loading: true);
                  }
                  _sellerCoins = snapshot.data?.coins ?? 0;
                  return _balanceCard(_sellerCoins);
                },
              ),
              if (_message.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: _box(
                    border: _messageOk
                        ? AppTheme.ok.withValues(alpha: 0.7)
                        : AppTheme.err.withValues(alpha: 0.7),
                  ),
                  child: Text(
                    _message,
                    style: AppTheme.body(
                      13.5,
                      weight: FontWeight.w700,
                      color: AppTheme.champagne,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _sectionLabel('Recipient'),
              const SizedBox(height: 10),
              _searchField(),
              if (_recipient != null) ...[
                const SizedBox(height: 12),
                _recipientCard(_recipient!),
              ],
              const SizedBox(height: 20),
              _sectionLabel('Enter Coins Amount'),
              const SizedBox(height: 10),
              _amountField(),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final quick
                      in CoinSellerService.transferQuickAmounts) ...[
                    Expanded(child: _quickChip(quick)),
                    if (quick != CoinSellerService.transferQuickAmounts.last)
                      const SizedBox(width: 10),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _sendFeeRow(),
              const SizedBox(height: 20),
              _sectionLabel('Add a Note (Optional)'),
              const SizedBox(height: 10),
              _noteField(),
              const SizedBox(height: 16),
              _totalDeductionRow(),
              const SizedBox(height: 16),
              _confirmButton(),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: AppTheme.selection,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Secure & Instant Transfer',
                    style: AppTheme.body(
                      12.5,
                      weight: FontWeight.w700,
                      color: AppTheme.muted,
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

  BoxDecoration _box({Color? border, Color? fill}) {
    return BoxDecoration(
      color: fill ?? Colors.black.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: border ?? AppTheme.selection.withValues(alpha: 0.55),
      ),
    );
  }

  Widget _header(UserProfile? profile) {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(99),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppTheme.selection.withValues(alpha: 0.7),
              ),
            ),
            child: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 17,
              color: AppTheme.champagne,
            ),
          ),
        ),
        Expanded(
          child: Column(
            children: [
              const CoinIcon(size: 30),
              const SizedBox(height: 2),
              Text(
                'Transfer Coins',
                style: AppTheme.display(24, color: AppTheme.selection),
              ),
            ],
          ),
        ),
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.selection, width: 1.6),
          ),
          child: CircleAvatar(
            backgroundColor: AppTheme.card2,
            backgroundImage:
                (profile?.avatarUrl.startsWith('https://') ?? false)
                ? NetworkImage(profile!.avatarUrl)
                : null,
            child: (profile?.avatarUrl.startsWith('https://') ?? false)
                ? null
                : const Icon(
                    Icons.person_rounded,
                    color: AppTheme.champagne,
                    size: 20,
                  ),
          ),
        ),
      ],
    );
  }

  Widget _balanceCard(int coins, {bool loading = false, String? error}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF2B0B10), Color(0xFF12060A)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.selection.withValues(alpha: 0.75)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppTheme.goldGradient,
            ),
            child: const Padding(
              padding: EdgeInsets.all(6),
              child: CoinIcon(size: 56),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Coin Seller Wallet Balance',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        _num(coins),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(30, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 6),
                    CoinIcon(size: 20),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: AppTheme.selection.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.ok,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        error ??
                            (loading
                                ? 'Loading wallet...'
                                : 'Available to Transfer'),
                        style: AppTheme.body(
                          11.5,
                          weight: FontWeight.w800,
                          color: AppTheme.champagne,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Column(
            children: [
              CoinIcon(size: 30),
              SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [CoinIcon(size: 34), CoinIcon(size: 24)],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String label) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppTheme.selection,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: AppTheme.body(
            16,
            weight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _searchField() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
      decoration: _box(),
      child: Row(
        children: [
          const Icon(
            Icons.person_search_rounded,
            color: AppTheme.selection,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _recipientController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              onChanged: (_) {
                if (_recipient != null) {
                  setState(() => _recipient = null);
                }
              },
              style: AppTheme.body(15, color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Enter User ID',
                hintStyle: AppTheme.body(15, color: AppTheme.muted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          InkWell(
            onTap: _searching ? null : _search,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                _searching ? 'Searching...' : 'Search',
                style: AppTheme.body(
                  14,
                  weight: FontWeight.w900,
                  color: AppTheme.darkText,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recipientCard(UserProfile user) {
    final vipLabel = user.svipTier > 0
        ? 'SVIP ${user.svipTier}'
        : user.vipTier > 0
        ? 'VIP ${user.vipTier}'
        : '';
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: _box(),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.selection, width: 1.8),
                ),
                child: CircleAvatar(
                  backgroundColor: AppTheme.card2,
                  backgroundImage: user.avatarUrl.startsWith('https://')
                      ? NetworkImage(user.avatarUrl)
                      : null,
                  child: user.avatarUrl.startsWith('https://')
                      ? null
                      : Text(
                          user.nickname.isEmpty
                              ? '?'
                              : user.nickname.characters.first.toUpperCase(),
                          style: AppTheme.display(
                            20,
                            color: AppTheme.champagne,
                          ),
                        ),
                ),
              ),
              Positioned(
                right: 1,
                bottom: 1,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.ok,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          16,
                          weight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (vipLabel.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.workspace_premium_rounded,
                        size: 16,
                        color: AppTheme.selection,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: user.zomeoId.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(
                            ClipboardData(text: user.zomeoId),
                          );
                          if (!mounted) return;
                          setState(() {
                            _message = 'ID copied.';
                            _messageOk = true;
                          });
                        },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'ID: ${user.zomeoId.isEmpty ? '-' : user.zomeoId}',
                        style: AppTheme.body(
                          12.5,
                          weight: FontWeight.w700,
                          color: AppTheme.muted,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: AppTheme.muted,
                      ),
                    ],
                  ),
                ),
                if (vipLabel.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.selection.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppTheme.selection.withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.workspace_premium_rounded,
                          size: 12,
                          color: AppTheme.selection,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          vipLabel,
                          style: AppTheme.body(
                            11,
                            weight: FontWeight.w900,
                            color: AppTheme.selection,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.ok, width: 1.8),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 19,
              color: AppTheme.ok,
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountField() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
      decoration: _box(),
      child: Row(
        children: [
          const CoinIcon(size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) => setState(() {}),
              style: AppTheme.display(24, color: Colors.white),
              decoration: InputDecoration(
                hintText: '0',
                hintStyle: AppTheme.display(24, color: AppTheme.muted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          Text(
            'COINS',
            style: AppTheme.body(
              12,
              weight: FontWeight.w900,
              color: AppTheme.selection,
            ),
          ),
          if (_amountController.text.isNotEmpty) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: () => setState(_amountController.clear),
              child: const Icon(
                Icons.cancel_outlined,
                size: 19,
                color: AppTheme.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _quickChip(int quick) {
    final selected = _amount == quick;
    return InkWell(
      onTap: () => setState(() => _amountController.text = '$quick'),
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: selected ? AppTheme.goldGradient : null,
          color: selected ? null : Colors.black.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: AppTheme.selection.withValues(alpha: selected ? 1 : 0.55),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _num(quick),
              style: AppTheme.body(
                15,
                weight: FontWeight.w900,
                color: selected ? AppTheme.darkText : AppTheme.champagne,
              ),
            ),
            const SizedBox(width: 5),
            const CoinIcon(size: 18),
          ],
        ),
      ),
    );
  }

  Widget _sendFeeRow() {
    return Row(
      children: [
        CoinIcon(size: 30),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You will send',
              style: AppTheme.body(
                12.5,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
            Text(
              '${_num(_amount)} Coins',
              style: AppTheme.body(
                15,
                weight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            '· · · · · · ›',
            textAlign: TextAlign.center,
            style: AppTheme.body(
              15,
              weight: FontWeight.w900,
              color: AppTheme.selection,
            ),
          ),
        ),
        Container(
          width: 1,
          height: 38,
          color: AppTheme.selection.withValues(alpha: 0.4),
        ),
        const SizedBox(width: 14),
        const Icon(
          Icons.card_giftcard_rounded,
          size: 26,
          color: AppTheme.selection,
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Transfer Fee',
              style: AppTheme.body(
                12.5,
                weight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
            Text(
              'FREE',
              style: AppTheme.body(
                15,
                weight: FontWeight.w900,
                color: AppTheme.ok,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _noteField() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
      decoration: _box(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TextField(
            controller: _noteController,
            maxLines: 3,
            minLines: 2,
            maxLength: CoinSellerService.maxNoteLength,
            onChanged: (_) => setState(() {}),
            style: AppTheme.body(14.5, color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Write a message...',
              hintStyle: AppTheme.body(14.5, color: AppTheme.muted),
              border: InputBorder.none,
              counterText: '',
            ),
          ),
          Text(
            '${_noteController.text.length}/${CoinSellerService.maxNoteLength}',
            style: AppTheme.body(
              11.5,
              weight: FontWeight.w700,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalDeductionRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: _box(),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Total Deduction',
              style: AppTheme.body(
                15,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          Text(
            _num(_amount),
            style: AppTheme.display(20, color: AppTheme.selection),
          ),
          const SizedBox(width: 6),
          CoinIcon(size: 20),
        ],
      ),
    );
  }

  Widget _confirmButton() {
    return InkWell(
      onTap: _busy ? null : _confirmTransfer,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 17),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: AppTheme.goldGradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppTheme.selection.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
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
              _busy ? 'Transferring...' : 'Confirm Transfer',
              style: AppTheme.display(19, color: AppTheme.darkText),
            ),
          ],
        ),
      ),
    );
  }
}
