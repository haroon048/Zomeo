import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/commission_plan.dart';
import '../../models/salary_plan.dart';
import '../../providers/app_state.dart';
import '../../services/commission_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/app_popup.dart';
import '../../widgets/settlement_card.dart';
import '../admin/panel_content_cards.dart';

/// Commission wallet, history, monthly target and (Owner only)
/// commission settings. Every role sees only its own wallet and
/// history; the Owner/Global Manager also sees the fallback
/// Owner pool and the percentage settings.
class CommissionScreen extends StatefulWidget {
  const CommissionScreen({super.key});

  @override
  State<CommissionScreen> createState() => _CommissionScreenState();
}

class _CommissionScreenState extends State<CommissionScreen> {
  final CommissionService _service = CommissionService();
  bool _claiming = false;
  Future<double>? _hostMonthUsd;

  String _roleFor(AppState state) {
    final role = CommissionPlan.normalizeRole(state.adminUser?.role);
    if (state.hasRoleTag('owner')) return 'owner';
    if (state.isGlobalManager) return 'globalmanager';
    if (role == 'manager' || state.hasRoleTag('manager')) return 'manager';
    if (state.isSuperAdmin) return 'superadmin';
    if (role == 'admin' || state.hasRoleTag('admin')) return 'admin';
    if (role == 'bd' || state.hasRoleTag('bd')) return 'bd';
    if (role == 'agency' ||
        state.hasRoleTag('agency') ||
        (state.myProfile?.agencyId.trim().isNotEmpty ?? false)) {
      return 'agency';
    }
    return 'host';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    final role = _roleFor(state);
    final canManage = CommissionService.canManageSettings(
      profile,
      state.isGlobalManager,
    );
    if (profile != null && role == 'host') {
      _hostMonthUsd ??= _service.hostMonthUsd(profile.uid);
    }
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: const PanelAppBar(title: 'Commission & Targets'),
      body: ProBackground(
        child: profile == null
            ? Center(
                child: Text(
                  'Sign in to see your commission.',
                  style: AppTheme.body(14, color: AppTheme.muted),
                ),
              )
            : StreamBuilder<CommissionSettings>(
                stream: _service.settingsStream(),
                builder: (context, settingsSnap) {
                  final settings =
                      settingsSnap.data ?? const CommissionSettings();
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      _walletCard(
                        state,
                        walletUid: profile.uid,
                        title:
                            '${CommissionPlan.labelForRole(role)} '
                            'Commission Wallet',
                        asBeans: true,
                        canClaimOwnerPool: canManage,
                      ),
                      const SizedBox(height: 12),
                      _targetCard(state, settings, role, profile.uid),
                      const SizedBox(height: 12),
                      SettlementCard(canRun: canManage),
                      const SizedBox(height: 12),
                      _splitCard(state, settings),
                      if (canManage) ...[
                        const SizedBox(height: 12),
                        _walletCard(
                          state,
                          walletUid: CommissionPlan.ownerPoolUid,
                          title: 'Owner Pool (missing parent shares)',
                          asBeans: true,
                          canClaimOwnerPool: true,
                        ),
                        const SizedBox(height: 12),
                        CommissionSettingsCard(service: _service),
                        const SizedBox(height: 12),
                        GiftCreationCard(canCreate: state.isGlobalManager),
                        const SizedBox(height: 12),
                        HomeBannerCard(canCreate: state.isGlobalManager),
                      ],
                      const SizedBox(height: 18),
                      Text('Commission History', style: AppTheme.display(17)),
                      const SizedBox(height: 8),
                      _history(state, profile.uid),
                      if (canManage) ...[
                        const SizedBox(height: 18),
                        Text('Owner Pool History', style: AppTheme.display(17)),
                        const SizedBox(height: 8),
                        _history(state, CommissionPlan.ownerPoolUid),
                      ],
                    ],
                  );
                },
              ),
      ),
    );
  }

  Widget _walletCard(
    AppState state, {
    required String walletUid,
    required String title,
    required bool asBeans,
    required bool canClaimOwnerPool,
  }) {
    return StreamBuilder<CommissionWallet?>(
      stream: _service.walletStream(walletUid),
      builder: (context, snap) {
        final wallet = snap.data;
        final balance = wallet?.balanceCoins ?? 0;
        final pending = wallet?.pendingCoins ?? 0;
        return ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTheme.display(17)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const CoinIcon(size: 26),
                  const SizedBox(width: 8),
                  Text(
                    state.formatNumber(balance),
                    style: AppTheme.display(26, color: AppTheme.gold2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    DollarMath.usdFromBeans(balance),
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w800,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Valid diamonds (claim ho sakte hain) • '
                'Pending: ${state.formatNumber(pending)} diamonds '
                '(monthly settlement ke baad valid)',
                style: AppTheme.body(12, weight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                snap.hasError
                    ? 'Commission wallet could not load. '
                          'Please try again in a moment.'
                    : wallet == null
                    ? 'No commission yet. Gift commission will appear here '
                          'automatically.'
                    : 'Total earned ${state.formatNumber(wallet.totalEarnedCoins)}'
                          ' • Claimed ${state.formatNumber(wallet.totalClaimedCoins)}',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: balance <= 0 || _claiming
                      ? null
                      : () => _claim(
                          state,
                          walletUid: walletUid,
                          asBeans: asBeans,
                          canClaimOwnerPool: canClaimOwnerPool,
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.darkText,
                  ),
                  child: Text(
                    _claiming ? 'Claiming...' : 'Claim to My Diamonds',
                    style: AppTheme.body(14, weight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _targetCard(
    AppState state,
    CommissionSettings settings,
    String role,
    String uid,
  ) {
    final target = settings.targetFor(role);
    if (target == null) {
      return ProCard(
        child: Text(
          'Your ${CommissionPlan.labelForRole(role)} commission is '
          '${settings.percentFor(role)}% of every gift in your chain. '
          'A monthly target for this role is not set in the policy.',
          style: AppTheme.body(13, color: AppTheme.muted),
        ),
      );
    }
    final bonus = settings.bonusFor(role);
    Widget progress(double earnedUsd) {
      final ratio = (earnedUsd / target).clamp(0.0, 1.0);
      final achieved = earnedUsd >= target;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Monthly Target — ${CommissionPlan.labelForRole(role)}',
                  style: AppTheme.display(16),
                ),
              ),
              Text(
                '\$${earnedUsd.toStringAsFixed(2)} / \$$target',
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w900,
                  color: AppTheme.gold2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 10,
              backgroundColor: Colors.black.withValues(alpha: 0.35),
              valueColor: const AlwaysStoppedAnimation(AppTheme.gold),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            achieved
                ? bonus > 0
                      ? 'Target achieved. Bonus eligible: \$$bonus.'
                      : 'Target achieved. Bonus eligible — bonus amount '
                            'is to be confirmed by the Owner.'
                : '\$${(target - earnedUsd).toStringAsFixed(2)} left '
                      'this month.'
                      '${bonus > 0 ? ' Bonus on target: \$$bonus.' : ''}',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
        ],
      );
    }

    return ProCard(
      child: role == 'host'
          ? FutureBuilder<double>(
              future: _hostMonthUsd,
              builder: (context, snap) => progress(snap.data ?? 0),
            )
          : StreamBuilder<List<CommissionEntry>>(
              // Target progress needs the whole month, not only
              // the latest history page.
              stream: _service.entriesStream(uid, limit: 1000),
              builder: (context, snap) => progress(
                CommissionService.monthUsdFromEntries(
                  snap.data ?? const [],
                  _service.currentMonthKey,
                  asBeans: true,
                ),
              ),
            ),
    );
  }

  Widget _splitCard(AppState state, CommissionSettings settings) {
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gift Commission Split', style: AppTheme.display(16)),
          const SizedBox(height: 4),
          Text(
            '1 Dollar = ${state.formatNumber(settings.coinsPerDollar)} '
            'Coins. Diamond pool is ${settings.diamondPoolPercent}% of '
            'sending (100,000 sending = '
            '${state.formatNumber(CommissionPlan.diamondPoolFor(100000, settings.diamondPoolPercent))} '
            'diamonds), split automatically '
            'through Owner > Global Manager > Manager > Super Admin > '
            'Admin > BD > Agency > Host.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          const SizedBox(height: 10),
          for (final role in CommissionPlan.roles)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      CommissionPlan.labelForRole(role),
                      style: AppTheme.body(13, weight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${settings.percentFor(role)}%',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w900,
                      color: AppTheme.gold2,
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 20),
          Text(
            'Withdraw fee: ${settings.withdrawFeePercent}% to your '
            'upper level (Agency to BD, BD to Super Admin, and so '
            'on; Owner pool when no upper level is linked). '
            'Commission claims as diamonds, so withdraw can be '
            'placed on it. A missing parent share goes to the '
            'Owner pool and the reason is written in history.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }

  Widget _history(AppState state, String uid) {
    return StreamBuilder<List<CommissionEntry>>(
      stream: _service.entriesStream(uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
            'Commission history could not load.',
            style: AppTheme.body(13, color: AppTheme.muted),
          );
        }
        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.gold),
          );
        }
        if (snap.data!.isEmpty) {
          return Text(
            'No commission history yet.',
            style: AppTheme.body(13, color: AppTheme.muted),
          );
        }
        return Column(
          children: snap.data!
              .map(
                (entry) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    border: Border.all(color: AppTheme.line),
                    borderRadius: BorderRadius.circular(14),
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
                              entry.label.isEmpty
                                  ? '${CommissionPlan.labelForRole(entry.role)} commission'
                                  : entry.label,
                              style: AppTheme.body(13, weight: FontWeight.w800),
                            ),
                            if (entry.fallbackReason.isNotEmpty)
                              Text(
                                entry.fallbackReason,
                                style: AppTheme.body(11, color: AppTheme.muted),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        '${entry.amountCoins >= 0 ? '+' : ''}'
                        '${state.formatNumber(entry.amountCoins)}',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w900,
                          color: entry.amountCoins >= 0
                              ? AppTheme.gold2
                              : AppTheme.muted,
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

  Future<void> _claim(
    AppState state, {
    required String walletUid,
    required bool asBeans,
    required bool canClaimOwnerPool,
  }) async {
    final profile = state.myProfile;
    if (profile == null) return;
    setState(() => _claiming = true);
    try {
      final claimed = await _service.claim(
        actor: profile,
        walletUid: walletUid,
        asBeans: asBeans,
        canClaimOwnerPool: canClaimOwnerPool,
      );
      if (!mounted) return;
      AppPopup.success(
        context,
        '${state.formatNumber(claimed)} diamonds in commission have been claimed.',
      );
    } catch (error) {
      if (!mounted) return;
      AppPopup.show(
        context,
        friendlyErrorText('Commission could not be claimed', error),
      );
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }
}

/// Owner-only commission percentage, withdraw fee and bonus
/// settings. Used on the Commission screen and in the Global
/// Manager Panel; lower panels never get this card.
class CommissionSettingsCard extends StatefulWidget {
  final CommissionService service;
  const CommissionSettingsCard({super.key, required this.service});

  @override
  State<CommissionSettingsCard> createState() => _CommissionSettingsCardState();
}

class _CommissionSettingsCardState extends State<CommissionSettingsCard> {
  final Map<String, TextEditingController> _percentCtrls = {};
  final Map<String, TextEditingController> _bonusCtrls = {};
  final Map<String, TextEditingController> _targetCtrls = {};
  final TextEditingController _feeCtrl = TextEditingController();
  final TextEditingController _ownerUidCtrl = TextEditingController();
  final TextEditingController _rateCtrl = TextEditingController();
  final TextEditingController _poolCtrl = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  set _message(String? value) {
    if (value != null && value.trim().isNotEmpty && mounted) {
      AppPopup.show(context, value);
    }
  }

  @override
  void dispose() {
    for (final c in _percentCtrls.values) {
      c.dispose();
    }
    for (final c in _bonusCtrls.values) {
      c.dispose();
    }
    for (final c in _targetCtrls.values) {
      c.dispose();
    }
    _feeCtrl.dispose();
    _ownerUidCtrl.dispose();
    _rateCtrl.dispose();
    _poolCtrl.dispose();
    super.dispose();
  }

  void _load(CommissionSettings settings) {
    if (_loaded) return;
    _loaded = true;
    for (final role in CommissionPlan.roles) {
      _percentCtrls[role] = TextEditingController(
        text: '${settings.percentFor(role)}',
      );
    }
    for (final role in CommissionPlan.monthlyTargetsUsd.keys) {
      _bonusCtrls[role] = TextEditingController(
        text: '${settings.bonusFor(role)}',
      );
      _targetCtrls[role] = TextEditingController(
        text: '${settings.targetFor(role) ?? 0}',
      );
    }
    _feeCtrl.text = '${settings.withdrawFeePercent}';
    _ownerUidCtrl.text = settings.ownerUid;
    _rateCtrl.text = '${settings.coinsPerDollar}';
    _poolCtrl.text = '${settings.diamondPoolPercent}';
  }

  int get _total => CommissionPlan.roles.fold(
    0,
    (sum, role) => sum + (int.tryParse(_percentCtrls[role]?.text ?? '') ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return StreamBuilder<CommissionSettings>(
      stream: widget.service.settingsStream(),
      builder: (context, snap) {
        _load(snap.data ?? const CommissionSettings());
        return ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Owner Commission Settings', style: AppTheme.display(17)),
              const SizedBox(height: 4),
              Text(
                'Percentages must total exactly 100%. A change applies '
                'to new gifts only; old commission history does not change.',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 12),
              for (final role in CommissionPlan.roles)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          CommissionPlan.labelForRole(role),
                          style: AppTheme.body(13, weight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 86,
                        child: TextField(
                          controller: _percentCtrls[role],
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            suffixText: '%',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Coin rate (coins per 1 Dollar)',
                      style: AppTheme.body(13, weight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _rateCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(isDense: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Diamond pool (% of sending)',
                      style: AppTheme.body(13, weight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(
                    width: 86,
                    child: TextField(
                      controller: _poolCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        suffixText: '%',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Total: $_total%',
                style: AppTheme.body(
                  14,
                  weight: FontWeight.w900,
                  color: _total == 100 ? AppTheme.gold2 : Colors.redAccent,
                ),
              ),
              const SizedBox(height: 14),
              Text('Monthly Settlement Targets (USD)',
                  style: AppTheme.display(15)),
              const SizedBox(height: 4),
              Text(
                'Pending diamonds tab valid hote hain jab ye target '
                'complete ho. BD/Owner ka target policy mein nahi '
                'diya gaya, is liye un ka settlement bina target '
                'gate ke valid hota hai.',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 10),
              for (final role in CommissionPlan.monthlyTargetsUsd.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${CommissionPlan.labelForRole(role)} target',
                          style: AppTheme.body(13, weight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _targetCtrls[role],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            prefixText: '\$',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text('Monthly Target Bonus (USD)', style: AppTheme.display(15)),
              const SizedBox(height: 4),
              Text(
                'Bonus amount is not confirmed yet — leave 0 until '
                'the client confirms it. Targets: '
                'Host \$200, Agency \$1000, Admin \$5000, Super Admin '
                '\$20000, Manager \$50000, Global Manager \$100000.',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 10),
              for (final role in CommissionPlan.monthlyTargetsUsd.keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${CommissionPlan.labelForRole(role)} bonus',
                          style: AppTheme.body(13, weight: FontWeight.w700),
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _bonusCtrls[role],
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            prefixText: '\$',
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Withdraw fee to Owner',
                      style: AppTheme.body(13, weight: FontWeight.w700),
                    ),
                  ),
                  SizedBox(
                    width: 86,
                    child: TextField(
                      controller: _feeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        suffixText: '%',
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ownerUidCtrl,
                decoration: const InputDecoration(
                  labelText: 'Owner account UID (optional)',
                  helperText:
                      'Empty means your account. Missing-parent shares '
                      'go to the Owner pool until this is set.',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : () => _save(state),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.darkText,
                  ),
                  child: Text(
                    _saving ? 'Saving...' : 'Save Commission Settings',
                    style: AppTheme.body(14, weight: FontWeight.w900),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _save(AppState state) async {
    final profile = state.myProfile;
    if (profile == null) return;
    final percents = {
      for (final role in CommissionPlan.roles)
        role: int.tryParse(_percentCtrls[role]?.text.trim() ?? '') ?? -1,
    };
    final error = CommissionPlan.validatePercents(percents);
    if (error != null) {
      setState(() => _message = error);
      return;
    }
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      await widget.service.saveSettings(
        actor: profile,
        isGlobalManager: state.isGlobalManager,
        settings: CommissionSettings(
          percents: percents,
          bonusUsd: {
            for (final role in CommissionPlan.monthlyTargetsUsd.keys)
              role: int.tryParse(_bonusCtrls[role]?.text.trim() ?? '') ?? 0,
          },
          targetsUsd: {
            for (final role in CommissionPlan.monthlyTargetsUsd.keys)
              role:
                  int.tryParse(_targetCtrls[role]?.text.trim() ?? '') ??
                  CommissionPlan.monthlyTargetsUsd[role]!,
          },
          ownerUid: _ownerUidCtrl.text.trim(),
          withdrawFeePercent: int.tryParse(_feeCtrl.text.trim()) ?? 5,
          coinsPerDollar:
              int.tryParse(_rateCtrl.text.trim()) ??
              CommissionPlan.defaultCoinsPerDollar,
          diamondPoolPercent:
              int.tryParse(_poolCtrl.text.trim()) ??
              CommissionPlan.defaultDiamondPoolPercent,
        ),
      );
      if (!mounted) return;
      setState(() => _message = 'Commission settings have been saved.');
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _message = friendlyErrorText(
          'Commission settings could not be saved',
          error,
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
