import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/coin_reseller_service.dart';
import '../../services/error_text.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_popup.dart';
import '../../widgets/profile_badges.dart';
import '../../widgets/panel_records_card.dart';
import '../../widgets/pro_widgets.dart';

/// Coin Reseller Panel (new role, Dec 27, 2026). Only an ID
/// with the Coin Reseller tag (given by the Global Manager)
/// sees it in Me; removing the tag closes it. Built in the
/// Coin Seller panel shape: separate reseller wallet (the
/// personal balance never shows here), transfer to a searched
/// ID with DP/name/ID/VIP confirm, fee FREE, note, and Recent
/// Sales. Final panel functions are still to be confirmed by
/// the client.
class CoinResellerPanelScreen extends StatefulWidget {
  const CoinResellerPanelScreen({super.key});

  @override
  State<CoinResellerPanelScreen> createState() =>
      _CoinResellerPanelScreenState();
}

class _CoinResellerPanelScreenState extends State<CoinResellerPanelScreen> {
  final _service = CoinResellerService();
  final _manager = ManagerService();
  final _recipientCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  UserProfile? _recipient;
  bool _searching = false;
  bool _busy = false;
  int _searchSeq = 0;
  int _walletCoins = 0;
  String? _transferKey;
  String? _transferIntent;

  set _message(String value) {
    if (value.trim().isNotEmpty && mounted) {
      AppPopup.show(context, value);
    }
  }

  @override
  void dispose() {
    _recipientCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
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
      int.tryParse(_amountCtrl.text.replaceAll(',', '').trim()) ?? 0;

  Future<void> _search() async {
    final query = _recipientCtrl.text.trim();
    if (query.isEmpty) {
      _message = 'Enter the recipient User ID first.';
      return;
    }
    final seq = ++_searchSeq;
    setState(() => _searching = true);
    try {
      final user = await _manager.findUser(query);
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _recipient = user;
        _message = user == null
            ? 'No user was found with this ID. Check the ID and try again.'
            : '';
      });
    } catch (e) {
      if (!mounted || seq != _searchSeq) return;
      _message = friendlyErrorText('The recipient could not be loaded', e);
    } finally {
      if (mounted && seq == _searchSeq) {
        setState(() => _searching = false);
      }
    }
  }

  Future<void> _confirmTransfer() async {
    if (_busy) return;
    final state = context.read<AppState>();
    final reseller = state.myProfile;
    final recipient = _recipient;
    if (reseller == null) return;
    if (recipient == null) {
      _message = 'Search and select the recipient ID first.';
      return;
    }
    if (recipient.uid == reseller.uid) {
      _message = 'You cannot transfer coins to your own ID.';
      return;
    }
    final error = CoinResellerService.transferError(_amount, _walletCoins);
    if (error != null) {
      _message = error;
      return;
    }
    final note = _noteCtrl.text.trim();
    final intent = '${recipient.uid}|$_amount|$note';
    if (_transferIntent != intent) {
      _transferIntent = intent;
      _transferKey =
          'reseller_sale_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
    }
    setState(() => _busy = true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.card2,
        title: Text('Confirm Transfer', style: AppTheme.display(18)),
        content: Text(
          '${_num(_amount)} coins will be deducted from your Coin '
          'Reseller wallet and sent to ${recipient.nickname} '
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
    try {
      final sale = await _service.transferCoins(
        reseller: reseller,
        recipient: recipient,
        coins: _amount,
        note: note,
        idempotencyKey: _transferKey,
      );
      _transferKey = null;
      _transferIntent = null;
      if (!mounted) return;
      setState(() {
        _message =
            '${_num(sale.totalCoins)} coins have been transferred to '
            '${recipient.nickname}.';
        _amountCtrl.clear();
        _noteCtrl.clear();
      });
    } catch (e) {
      if (!mounted) return;
      _message = friendlyErrorText('Transfer could not be completed', e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    const appBar = PanelAppBar(
      title: 'Coin Reseller Panel',
      subtitle: 'Reseller wallet • Transfer coins',
      coinIcon: true,
    );
    if (!state.canSeeCoinResellerPanel) {
      return const Scaffold(
        appBar: appBar,
        body: ProBackground(
          child: PanelAccessMessage(
            title: 'Coin Reseller Panel',
            message:
                'Coin Reseller access is not enabled for this account. '
                'The panel opens on the ID with the Coin Reseller tag.',
          ),
        ),
      );
    }
    final profile = state.myProfile;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: appBar,
      body: ProBackground(
        child: StreamBuilder<CoinResellerWallet>(
          stream: _service.resellerWalletStream(profile?.uid ?? ''),
          builder: (context, walletSnapshot) {
            final wallet = walletSnapshot.data ?? const CoinResellerWallet();
            _walletCoins = wallet.coins;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                if (walletSnapshot.hasError) ...[
                  ProCard(
                    padding: const EdgeInsets.all(14),
                    child: Text(
                      'Coin Reseller wallet could not load. Check '
                      'your connection and try again.',
                      style: AppTheme.body(
                        13.5,
                        weight: FontWeight.w700,
                        color: AppTheme.champagne,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                _walletCard(profile, wallet),
                const SizedBox(height: 14),
                const PanelRecordsCard(
                  role: 'reseller',
                  title: 'Coin Reseller Record',
                ),
                const SizedBox(height: 14),
                _transferCard(),
                const SizedBox(height: 14),
                _recentSales(profile?.uid ?? ''),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _walletCard(UserProfile? profile, CoinResellerWallet wallet) {
    return ProCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.card2,
                backgroundImage:
                    (profile?.avatarUrl.startsWith('https://') ?? false)
                    ? NetworkImage(profile!.avatarUrl)
                    : null,
                child: (profile?.avatarUrl.startsWith('https://') ?? false)
                    ? null
                    : const Icon(Icons.person, color: AppTheme.champagne),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?.nickname ?? 'Coin Reseller',
                      style: AppTheme.body(
                        16,
                        weight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'ID ${profile?.zomeoId.isEmpty ?? true ? '-' : profile!.zomeoId}',
                      style: AppTheme.body(12.5, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const RoleTagPill(label: 'Coin Reseller', height: 22),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Coin Reseller Wallet',
            style: AppTheme.body(
              13,
              weight: FontWeight.w700,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const CoinIcon(size: 30),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  _num(wallet.coins),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(30, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Available to Transfer • Loaded ${_num(wallet.totalLoaded)} '
            '• Sold ${_num(wallet.totalSold)}',
            style: AppTheme.body(
              12,
              weight: FontWeight.w700,
              color: AppTheme.champagne,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'This wallet is separate from your personal wallet. '
            'Transfer deducts only from the Coin Reseller wallet, '
            'which the Global Manager loads.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }

  Widget _transferCard() {
    final recipient = _recipient;
    return ProCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Transfer Coins',
            style: AppTheme.body(
              16,
              weight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Search the recipient ID, confirm the user, then '
            'transfer. Transfer Fee: FREE.',
            style: AppTheme.body(12.5, color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _recipientCtrl,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  onChanged: (_) {
                    _searchSeq++;
                    if (_recipient != null || _searching) {
                      setState(() {
                        _recipient = null;
                        _searching = false;
                      });
                    }
                  },
                  style: AppTheme.body(15, color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Recipient User ID',
                    hintText: 'Enter User ID',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: _searching ? null : _search,
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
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
          if (recipient != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.selection.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.card2,
                    backgroundImage: recipient.avatarUrl.startsWith('https://')
                        ? NetworkImage(recipient.avatarUrl)
                        : null,
                    child: recipient.avatarUrl.startsWith('https://')
                        ? null
                        : const Icon(Icons.person, color: AppTheme.champagne),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipient.nickname,
                          style: AppTheme.body(
                            15,
                            weight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'ID ${recipient.zomeoId.isEmpty ? '-' : recipient.zomeoId}'
                          '${recipient.svipTier > 0
                              ? ' • SVIP ${recipient.svipTier}'
                              : recipient.vipTier > 0
                              ? ' • VIP ${recipient.vipTier}'
                              : ''}',
                          style: AppTheme.body(
                            12.5,
                            weight: FontWeight.w700,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_circle, color: AppTheme.selection),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _amountCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
            style: AppTheme.display(22, color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Coins Amount',
              hintText: '0',
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final quick in CoinResellerService.transferQuickAmounts) ...[
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _amountCtrl.text = '$quick'),
                    borderRadius: BorderRadius.circular(99),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: _amount == quick
                            ? AppTheme.goldGradient
                            : null,
                        color: _amount == quick
                            ? null
                            : Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: AppTheme.selection.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _num(quick),
                            style: AppTheme.body(
                              14,
                              weight: FontWeight.w900,
                              color: _amount == quick
                                  ? AppTheme.darkText
                                  : AppTheme.champagne,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const CoinIcon(size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
                if (quick != CoinResellerService.transferQuickAmounts.last)
                  const SizedBox(width: 10),
              ],
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            maxLines: 2,
            maxLength: CoinResellerService.maxNoteLength,
            onChanged: (_) => setState(() {}),
            style: AppTheme.body(14.5, color: Colors.white),
            decoration: InputDecoration(
              labelText: 'Add a Note (Optional)',
              hintText: 'Write a message...',
              counterText:
                  '${_noteCtrl.text.length}/${CoinResellerService.maxNoteLength}',
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Deduction',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const CoinIcon(size: 18),
              const SizedBox(width: 5),
              Text(
                _num(_amount),
                style: AppTheme.display(18, color: AppTheme.selection),
              ),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: _busy ? null : _confirmTransfer,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                _busy ? 'Transferring...' : 'Confirm Transfer',
                style: AppTheme.display(18, color: AppTheme.darkText),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _recentSales(String resellerUid) {
    return ProCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Sales',
            style: AppTheme.body(
              16,
              weight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your latest Coin Reseller transfers',
            style: AppTheme.body(12.5, color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          StreamBuilder<List<CoinResellerSale>>(
            stream: _service.salesStream(resellerUid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Recent sales could not load. Please try again.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppTheme.gold),
                );
              }
              final sales = snapshot.data!;
              if (sales.isEmpty) {
                return Text(
                  'No transfers yet.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                );
              }
              return Column(
                children: [
                  for (final sale in sales.take(20))
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Row(
                        children: [
                          const CoinIcon(size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sale.buyerName.isEmpty
                                      ? 'Transfer'
                                      : sale.buyerName,
                                  style: AppTheme.body(
                                    14,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                Text(
                                  'ID ${sale.buyerZomeoId.isEmpty ? '-' : sale.buyerZomeoId}'
                                  '${sale.note.isEmpty ? '' : ' • ${sale.note}'}',
                                  style: AppTheme.body(
                                    12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '-${_num(sale.totalCoins)}',
                            style: AppTheme.body(
                              14,
                              weight: FontWeight.w900,
                              color: AppTheme.champagne,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
