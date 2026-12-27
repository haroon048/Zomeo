import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/agency_data.dart';
import '../../models/app_user.dart';
import '../../models/application_item.dart';
import '../../models/user_profile.dart';
import '../../models/wallet_model.dart';
import '../../models/withdrawal_request.dart';
import '../../providers/app_state.dart';
import '../../services/agency_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/downline_card.dart';
import '../../widgets/panel_records_card.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../profile/user_profile_screen.dart';
import '../settings/settings_screen.dart';
import '../wallet/wallet_screen.dart';
import '../../widgets/app_popup.dart';

/// Agency Center (client reference "My Agency"): agency header
/// with the exact Agency badge, agency code and member count,
/// Agency Data / Weekly Tasks tabs, claimable hierarchy commission salary from
/// real host gift income, beans-to-coins exchange, withdrawal
/// requests, host income overview (all time / this month),
/// hosts overview and quick actions (host management with
/// add/remove, invite host, income details, withdrawal records,
/// host exit records, reward distribution from the agency's own
/// coins, disband/reactivate). Every number and action is real
/// Firestore data; no fake payout is promised.
class AgencyScreen extends StatefulWidget {
  const AgencyScreen({super.key});

  @override
  State<AgencyScreen> createState() => _AgencyScreenState();
}

class _AgencyScreenState extends State<AgencyScreen> {
  int _tab = 0;
  int _period = 0;
  int _reload = 0;
  bool _busy = false;
  bool _ensured = false;
  String _normalizedKey = '';
  final AgencyService _agency = AgencyService();

  void _refresh() {
    if (mounted) setState(() => _reload++);
  }

  Future<void> _run(
    String success,
    Future<void> Function() action, {
    String failure = 'This could not be completed',
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      AppPopup.show(context, success);
      _refresh();
    } catch (error) {
      if (!mounted) return;
      AppPopup.show(context, friendlyErrorText(failure, error));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _refresh();
      }
    }
  }

  bool _isAgency(AppState state, ApplicationItem? application) {
    final profile = state.myProfile;
    final role = state.adminUser?.role ?? '';
    return role == 'agency' ||
        state.isGlobalManager ||
        (profile?.agencyId.trim().isNotEmpty ?? false) ||
        (profile?.tags.any((t) => t.trim().toLowerCase() == 'agency') ??
            false) ||
        application?.status == 'approved';
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: const PanelAppBar(
        title: 'My Agency',
        subtitle: 'Agency Center',
        icon: Icons.business_center_outlined,
      ),
      body: ProBackground(
        child: profile == null
            ? _message('Sign in and apply from Settings to become an agency.')
            : StreamBuilder<List<ApplicationItem>>(
                stream: state.phase5Service.myApplicationsStream(profile.uid),
                builder: (context, snapshot) {
                  final items = (snapshot.data ?? [])
                      .where((item) => item.type == 'agency')
                      .toList();
                  final application = items.isEmpty ? null : items.first;
                  if (!_isAgency(state, application)) {
                    return _applyView(context, state, application);
                  }
                  return _agencyView(context, state, profile, application);
                },
              ),
      ),
    );
  }

  Widget _message(String text) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      ProCard(
        child: Text(text, style: AppTheme.body(14, color: AppTheme.muted)),
      ),
    ],
  );

  Widget _applyView(
    BuildContext context,
    AppState state,
    ApplicationItem? application,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _headerCard(context, state, application, memberCount: null),
        const SizedBox(height: 14),
        ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Agency Center', style: AppTheme.display(19)),
              const SizedBox(height: 6),
              Text(
                application == null
                    ? 'You are not an agency yet. Apply from Settings > Apply to be agency. The Mini Voice Party team reviews every application.'
                    : application.status == 'pending'
                    ? 'Your agency application is with the Mini Voice Party team. Agency data, hosts and salary will open here after approval.'
                    : 'Agency application status: ${application.status}. You can apply again from Settings.',
                style: AppTheme.body(13.5, color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Apply to be agency',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _agencyView(
    BuildContext context,
    AppState state,
    UserProfile profile,
    ApplicationItem? application,
  ) {
    final codes = [profile.agencyId.trim(), profile.uid];
    if (!_ensured) {
      _ensured = true;
      final name = (application?.agencyName.trim().isNotEmpty ?? false)
          ? application!.agencyName.trim()
          : profile.nickname;
      _agency.ensureAgency(profile, name).catchError((_) {});
    }
    return StreamBuilder<AgencyRecord?>(
      stream: _agency.agencyStream(profile.uid),
      builder: (context, agencySnap) {
        final record = agencySnap.data;
        return StreamBuilder<List<UserProfile>>(
          stream: state.phase5Service.agencyHostsStream(codes),
          builder: (context, hostsSnap) {
            final hosts = hostsSnap.data ?? const <UserProfile>[];
            final hostUids = hosts.map((h) => h.uid).toList();
            final legacyKey = hosts
                .where(
                  (h) =>
                      h.hostAgencyId.isNotEmpty &&
                      h.hostAgencyId != profile.uid,
                )
                .map((h) => h.uid)
                .join(',');
            if (legacyKey.isNotEmpty && legacyKey != _normalizedKey) {
              _normalizedKey = legacyKey;
              _agency.normalizeHosts(profile, hosts).catchError((_) {});
            }
            return FutureBuilder<_AgencyData>(
              key: ValueKey('${hostUids.join(',')}|$_reload'),
              future: _loadData(state, profile, hostUids),
              builder: (context, dataSnap) {
                final data = dataSnap.data ?? const _AgencyData.empty();
                if (record != null && !record.isActive) {
                  return _disbandedView(context, state, profile, application);
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _headerCard(
                      context,
                      state,
                      application,
                      memberCount: hosts.length,
                      onReward: () =>
                          _rewardSheet(context, state, profile, hosts),
                    ),
                    const SizedBox(height: 14),
                    _tabs(),
                    const SizedBox(height: 14),
                    if (_tab == 1)
                      _weeklyTasks(context, state, profile, hosts, data)
                    else ...[
                      const PanelRecordsCard(role: 'agency'),
                      const SizedBox(height: 14),
                      const DownlineCard(title: 'My Hosts (Downline)'),
                      const SizedBox(height: 14),
                      _salaryCard(context, state, profile, hosts, data),
                      const SizedBox(height: 14),
                      _incomeCard(state, data),
                      const SizedBox(height: 18),
                      Text('Hosts Overview', style: AppTheme.display(18)),
                      const SizedBox(height: 10),
                      _hostsOverview(hosts, data),
                      const SizedBox(height: 18),
                      Text('Quick Actions', style: AppTheme.display(18)),
                      const SizedBox(height: 6),
                      _quickActions(context, state, profile, hosts, data),
                    ],
                    if (hostsSnap.hasError || dataSnap.hasError) ...[
                      const SizedBox(height: 12),
                      Text(
                        'Some agency data could not load. Please try again in a moment.',
                        style: AppTheme.body(12.5, color: AppTheme.muted),
                      ),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Future<_AgencyData> _loadData(
    AppState state,
    UserProfile profile,
    List<String> hostUids,
  ) async {
    final wallets = await state.phase5Service.agencyHostWallets(hostUids);
    var withdrawals = const <WithdrawalRequest>[];
    try {
      withdrawals = await state.phase5Service.agencyWithdrawals([
        ...hostUids,
        profile.uid,
      ]);
    } catch (_) {
      // Rules not published yet: host income still shows from
      // wallets; withdrawal totals stay zero until publish.
    }
    var gifts = const <AgencyGiftRecord>[];
    var claimed = const <String, int>{};
    var weekly = const <String, AgencyWeeklyClaim>{};
    try {
      gifts = await _agency.agencyGifts(profile.uid);
    } catch (_) {}
    try {
      claimed = await _agency.hostClaimedBeans(profile.uid);
    } catch (_) {}
    try {
      weekly = await _agency.weeklyClaims(profile.uid);
    } catch (_) {}
    var commissionWalletBalance = 0;
    var commissionGiftCoinsByHost = const <String, int>{};
    var monthCommissionBeans = 0;
    try {
      final summary = await _agency.commissionSummary(profile.uid);
      commissionWalletBalance = summary.walletBalance;
      commissionGiftCoinsByHost = summary.giftCoinsByHost;
      monthCommissionBeans = summary.monthCommission;
    } catch (_) {}
    return _AgencyData(
      wallets: wallets,
      withdrawals: withdrawals,
      gifts: gifts,
      claimedByHost: claimed,
      weeklyClaims: weekly,
      ownerUid: profile.uid,
      commissionWalletBalance: commissionWalletBalance,
      commissionGiftCoinsByHost: commissionGiftCoinsByHost,
      monthCommissionBeans: monthCommissionBeans,
    );
  }

  Widget _disbandedView(
    BuildContext context,
    AppState state,
    UserProfile profile,
    ApplicationItem? application,
  ) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _headerCard(context, state, application, memberCount: 0),
        const SizedBox(height: 14),
        ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Agency disbanded', style: AppTheme.display(19)),
              const SizedBox(height: 6),
              Text(
                'This agency was disbanded and its hosts were released. '
                'You can reactivate the agency; hosts will need to be added again.',
                style: AppTheme.body(13.5, color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Reactivate agency',
                  onPressed: _busy
                      ? null
                      : () => _run(
                          'Agency reactivated',
                          () => _agency.reactivate(profile),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _headerCard(
    BuildContext context,
    AppState state,
    ApplicationItem? application, {
    required int? memberCount,
    VoidCallback? onReward,
  }) {
    final profile = state.myProfile;
    final code = profile?.agencyId.trim() ?? '';
    final agencyName = (application?.agencyName.trim().isNotEmpty ?? false)
        ? application!.agencyName.trim()
        : state.me.name;
    return ProCard(
      gradient: AppTheme.brandGradient,
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          AvatarWidget(user: state.me, size: 62, ring: true),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        agencyName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(20, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const RoleTagPill(label: 'Agency', height: 22),
                  ],
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: code.isEmpty
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: code));
                          if (context.mounted) {
                            AppPopup.show(context, 'Agency code copied');
                          }
                        },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          code.isEmpty
                              ? 'Agency Code: Not assigned'
                              : 'Agency Code: $code',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            13,
                            weight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ),
                      if (code.isNotEmpty) ...[
                        const SizedBox(width: 5),
                        const Icon(Icons.copy, size: 14, color: Colors.white),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.people, size: 15, color: Colors.white),
                    const SizedBox(width: 5),
                    Text(
                      memberCount == null
                          ? 'Member: -'
                          : 'Member: $memberCount',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w700,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Reward distribution',
            icon: const Icon(
              Icons.card_giftcard,
              color: Color(0xFFFFD54F),
              size: 30,
            ),
            onPressed: onReward,
          ),
        ],
      ),
    );
  }

  Widget _tabs() {
    Widget tab(int index, String label) {
      final selected = _tab == index;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _tab = index),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    15,
                    weight: FontWeight.w800,
                    color: selected ? AppTheme.text : AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 5),
                Container(
                  width: 34,
                  height: 3,
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.selection : Colors.transparent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ProCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(children: [tab(0, 'Agency Data'), tab(1, 'Weekly Tasks')]),
    );
  }

  Widget _weeklyTasks(
    BuildContext context,
    AppState state,
    UserProfile profile,
    List<UserProfile> hosts,
    _AgencyData data,
  ) {
    final progress = data.weeklyProgress(hosts.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Weekly Tasks', style: AppTheme.display(18)),
              const SizedBox(height: 6),
              Text(
                'Progress is counted from your hosts\' real gift income '
                'this week (Monday to Sunday, Pakistan time). Each reward '
                'can be claimed once every 7 days.',
                style: AppTheme.body(13.5, color: AppTheme.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final task in AgencyWeeklyTask.all) ...[
          Builder(
            builder: (context) {
              final value = progress[task.id] ?? 0;
              final done = value >= task.target;
              final claim = data.weeklyClaims[task.id];
              final claimed = claim?.claimedThisWeek ?? false;
              return ProCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            task.title,
                            style: AppTheme.body(15.5, weight: FontWeight.w800),
                          ),
                        ),
                        Text(
                          '+${task.rewardCoins} coins',
                          style: AppTheme.body(
                            13.5,
                            weight: FontWeight.w800,
                            color: AppTheme.gold2,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task.detail,
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: (value / task.target).clamp(0, 1),
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(99),
                      backgroundColor: AppTheme.card2,
                      color: AppTheme.gold2,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${state.formatNumber(value)} / '
                            '${state.formatNumber(task.target)}'
                            '${task.isBeans ? ' beans' : ''}',
                            style: AppTheme.body(
                              12.5,
                              weight: FontWeight.w700,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                        GoldButton(
                          small: true,
                          label: claimed
                              ? 'Claimed'
                              : done
                              ? 'Claim reward'
                              : 'In progress',
                          onPressed: done && !claimed && !_busy
                              ? () => _run(
                                  'Weekly task reward claimed: '
                                  '+${task.rewardCoins} coins',
                                  () => _agency.claimWeeklyTask(profile, task),
                                )
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _salaryCard(
    BuildContext context,
    AppState state,
    UserProfile profile,
    List<UserProfile> hosts,
    _AgencyData data,
  ) {
    final available = data.availableSalaryBeans;
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Available Salary >',
                      style: AppTheme.body(14, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${state.formatNumber(available)} beans',
                        maxLines: 1,
                        style: AppTheme.display(28),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hierarchy commission of your hosts\' sending '
                      '(older gifts at the previous rate), '
                      'minus salary already claimed.',
                      style: AppTheme.body(11.5, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                children: [
                  OutlinedButton(
                    onPressed: _busy
                        ? null
                        : () => _exchangeSheet(context, state, profile),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.gold2,
                      side: const BorderSide(color: AppTheme.gold),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text('Exchange'),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const WalletScreen(initialTab: 1),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.gold2,
                      foregroundColor: AppTheme.darkText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: const Text(
                      'Withdrawal',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: GoldButton(
              label: available > 0
                  ? 'Claim salary to wallet'
                  : 'No salary to claim yet',
              onPressed: available > 0 && !_busy
                  ? () => _run(
                      'Your salary has been claimed to your wallet.',
                      () async {
                        await _agency.claimSalary(profile, hosts);
                      },
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your wallet: ${state.formatNumber(state.beans)} beans • '
            '${state.formatNumber(state.coins)} coins. Exchange converts '
            'beans to coins at 1 bean = 1 coin. Withdrawal sends a real '
            'request for team review.',
            style: AppTheme.body(11.5, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }

  Widget _incomeCard(AppState state, _AgencyData data) {
    Widget row(String label, int beans, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTheme.body(
                13.5,
                weight: bold ? FontWeight.w800 : FontWeight.w600,
                color: bold ? AppTheme.text : AppTheme.muted,
              ),
            ),
          ),
          Text(
            '${state.formatNumber(beans)} beans',
            style: AppTheme.body(
              13.5,
              weight: FontWeight.w800,
              color: bold ? AppTheme.gold2 : AppTheme.text,
            ),
          ),
        ],
      ),
    );

    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              for (var i = 0; i < 2; i++) ...[
                InkWell(
                  onTap: () => setState(() => _period = i),
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _period == i ? AppTheme.gold2 : AppTheme.card2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Text(
                      i == 0 ? 'This Month' : 'All Time',
                      style: AppTheme.body(
                        12.5,
                        weight: FontWeight.w800,
                        color: _period == i ? AppTheme.darkText : AppTheme.text,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Spacer(),
              Flexible(
                child: Text(
                  'Real host wallet data',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(11.5, color: AppTheme.muted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          row(
            'Host Total Income',
            _period == 0 ? data.monthHostIncomeBeans : data.hostIncomeBeans,
          ),
          row(
            'Host Total Withdrawals',
            _period == 0
                ? data.monthApprovedWithdrawalBeans
                : data.approvedWithdrawalBeans,
          ),
          row(
            'Pending Withdrawals',
            _period == 0
                ? data.monthPendingWithdrawalBeans
                : data.pendingWithdrawalBeans,
          ),
          const Divider(height: 18),
          row(
            'My Salary (commission)',
            _period == 0 ? data.monthSalaryBeans : data.salaryBeans,
            bold: true,
          ),
          row('Salary already claimed', data.claimedSalaryBeans),
          row('Available to claim', data.availableSalaryBeans, bold: true),
        ],
      ),
    );
  }

  Widget _hostsOverview(List<UserProfile> hosts, _AgencyData data) {
    final active = hosts.where((h) => h.currentRoomId.isNotEmpty).length;
    final giftReceiving = hosts
        .where((h) => (data.wallets[h.uid]?.totalGiftReceived ?? 0) > 0)
        .length;
    Widget cell(String label, int value) => Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          const SizedBox(height: 6),
          Text('$value', style: AppTheme.display(24)),
        ],
      ),
    );

    return ProCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          cell('Total Hosts', hosts.length),
          cell('Active Hosts', active),
          cell('Gift-receiving Hosts', giftReceiving),
        ],
      ),
    );
  }

  Widget _quickActions(
    BuildContext context,
    AppState state,
    UserProfile profile,
    List<UserProfile> hosts,
    _AgencyData data,
  ) {
    Widget action(
      IconData icon,
      String label,
      VoidCallback onTap, {
      bool danger = false,
    }) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 13),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 26,
                  color: danger ? AppTheme.err : AppTheme.gold2,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      15.5,
                      weight: FontWeight.w700,
                      color: danger ? AppTheme.err : AppTheme.text,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppTheme.muted,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ProCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Column(
        children: [
          action(
            Icons.manage_accounts_outlined,
            'Host Management',
            () => _hostsSheet(
              context,
              state,
              profile,
              hosts,
              data,
              income: false,
            ),
          ),
          action(
            Icons.person_add_alt_outlined,
            'Invite Host',
            () => _inviteSheet(context, profile),
          ),
          action(
            Icons.payments_outlined,
            'Income Details',
            () =>
                _hostsSheet(context, state, profile, hosts, data, income: true),
          ),
          action(
            Icons.receipt_long_outlined,
            'Withdrawal Records',
            () => _withdrawalsSheet(context, state, data),
          ),
          action(
            Icons.exit_to_app_outlined,
            'Host Exit Records',
            () => _eventsSheet(
              context,
              state,
              profile,
              title: 'Host Exit Records',
              types: const {'host_exit'},
              emptyText:
                  'No host exit records yet. When a host is removed or '
                  'the agency is disbanded, the record will show here.',
            ),
          ),
          action(
            Icons.card_giftcard_outlined,
            'Reward Distribution',
            () => _rewardSheet(context, state, profile, hosts),
          ),
          action(
            Icons.group_off_outlined,
            'Disband Agency',
            () => _disbandSheet(context, profile, hosts),
            danger: true,
          ),
        ],
      ),
    );
  }

  void _hostsSheet(
    BuildContext context,
    AppState state,
    UserProfile profile,
    List<UserProfile> hosts,
    _AgencyData data, {
    required bool income,
  }) {
    final sorted = [...hosts]
      ..sort((a, b) {
        if (!income) {
          return a.nickname.toLowerCase().compareTo(b.nickname.toLowerCase());
        }
        return (data.wallets[b.uid]?.beans ?? 0).compareTo(
          data.wallets[a.uid]?.beans ?? 0,
        );
      });
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                income ? 'Income Details' : 'Host Management',
                style: AppTheme.display(19),
              ),
              const SizedBox(height: 10),
              if (sorted.isEmpty)
                Text(
                  'No hosts are assigned to this agency yet. Invite a host with your agency code, or ask the panel to assign hosts.',
                  style: AppTheme.body(13.5, color: AppTheme.muted),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: sorted.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final host = sorted[i];
                      final wallet = data.wallets[host.uid];
                      final user = AppUser(
                        id: int.tryParse(host.zomeoId) ?? 0,
                        uid: host.uid,
                        name: host.nickname,
                        level: host.level,
                        country: host.country,
                        bio: host.bio,
                        avatarUrl: host.avatarUrl,
                        avatarPreset: host.avatarPreset,
                        equippedFrameId: host.equippedFrameId,
                        equippedSeatFrameId: host.equippedSeatFrameId,
                        vipTier: host.vipTier,
                        svipTier: host.svipTier,
                        goldenId: host.goldenId,
                        zomeoId: host.zomeoId,
                      );
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: AvatarWidget(user: user, size: 46, ring: true),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                host.nickname,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  14.5,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 7),
                            const RoleTagPill(label: 'Host', height: 18),
                          ],
                        ),
                        subtitle: Text(
                          'ID ${host.zomeoId.isEmpty ? '-' : host.zomeoId} • '
                          '${host.currentRoomId.isEmpty ? 'Not in a room' : 'Live now'}'
                          '${income ? '\nGift income ${state.formatNumber(AgencyMath.hostBeansIncome(wallet?.totalGiftReceived ?? 0))} beans • '
                                    'your commission ${state.formatNumber(AgencyMath.commissionEarnedBeans(wallet?.totalGiftReceived ?? 0))} beans' : ''}',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                        trailing: income
                            ? Text(
                                '${state.formatNumber(wallet?.beans ?? 0)} beans',
                                style: AppTheme.body(
                                  12.5,
                                  weight: FontWeight.w800,
                                  color: AppTheme.gold2,
                                ),
                              )
                            : IconButton(
                                tooltip: 'Remove host',
                                icon: const Icon(
                                  Icons.person_remove_outlined,
                                  color: AppTheme.err,
                                ),
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        Navigator.of(sheetContext).pop();
                                        await _run(
                                          '${host.nickname} removed from agency',
                                          () =>
                                              _agency.removeHost(profile, host),
                                        );
                                      },
                              ),
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => UserProfileScreen(
                                userId: user.id,
                                profile: host,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _inviteSheet(BuildContext context, UserProfile profile) {
    final code = profile.agencyId.trim();
    final idController = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            2,
            20,
            22 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Invite Host', style: AppTheme.display(19)),
              const SizedBox(height: 8),
              Text(
                code.isEmpty
                    ? 'Your agency code is not assigned yet. You can still '
                          'add a host directly by Mini Voice Party ID below.'
                    : 'Share this agency code with the host. The host enters '
                          'it as the invitation code when applying to be a '
                          'host, or add the host directly by ID below.',
                style: AppTheme.body(13.5, color: AppTheme.muted),
              ),
              if (code.isNotEmpty) ...[
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    code,
                    style: AppTheme.display(30, color: AppTheme.gold2),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: GoldButton(
                    label: 'Copy agency code',
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (sheetContext.mounted) {
                        AppPopup.show(sheetContext, 'Agency code copied');
                      }
                    },
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Text(
                'Add host by ID',
                style: AppTheme.body(15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: idController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Host Mini Voice Party ID',
                  hintText: 'For example 1001',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Add host to my agency',
                  onPressed: _busy
                      ? null
                      : () async {
                          final id = idController.text;
                          Navigator.of(sheetContext).pop();
                          await _run('Host added to your agency', () async {
                            await _agency.addHostById(profile, id);
                          });
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(idController.dispose);
  }

  void _withdrawalsSheet(
    BuildContext context,
    AppState state,
    _AgencyData data,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Withdrawal Records', style: AppTheme.display(19)),
              const SizedBox(height: 10),
              if (data.withdrawals.isEmpty)
                Text(
                  'No withdrawal records yet.',
                  style: AppTheme.body(13.5, color: AppTheme.muted),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: data.withdrawals.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final item = data.withdrawals[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const ProIconBadge(
                          icon: Icons.receipt_long_outlined,
                          size: 40,
                        ),
                        title: Text(
                          item.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(14.5, weight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${item.method} • ${item.status}',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                        trailing: Text(
                          '${state.formatNumber(item.beansAmount)} beans',
                          style: AppTheme.body(
                            12.5,
                            weight: FontWeight.w800,
                            color: AppTheme.gold2,
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _amountSheet({
    required BuildContext context,
    required String title,
    required String detail,
    required String label,
    required String buttonLabel,
    required Future<void> Function(int amount) onSubmit,
    required String success,
  }) {
    final controller = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            2,
            20,
            22 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTheme.display(19)),
              const SizedBox(height: 8),
              Text(detail, style: AppTheme.body(13.5, color: AppTheme.muted)),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: label),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: buttonLabel,
                  onPressed: _busy
                      ? null
                      : () async {
                          final amount =
                              int.tryParse(controller.text.trim()) ?? 0;
                          Navigator.of(sheetContext).pop();
                          await _run(success, () => onSubmit(amount));
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(controller.dispose);
  }

  void _exchangeSheet(
    BuildContext context,
    AppState state,
    UserProfile profile,
  ) {
    _amountSheet(
      context: context,
      title: 'Exchange',
      detail:
          'Convert your wallet beans to coins at 1 bean = 1 coin. '
          'You have ${state.formatNumber(state.beans)} beans and '
          '${state.formatNumber(state.coins)} coins.',
      label: 'Beans to exchange',
      buttonLabel: 'Exchange to coins',
      success: 'Beans exchanged to coins',
      onSubmit: (amount) => _agency.exchangeBeans(profile, amount),
    );
  }

  void _rewardSheet(
    BuildContext context,
    AppState state,
    UserProfile profile,
    List<UserProfile> hosts,
  ) {
    if (hosts.isEmpty) {
      AppPopup.show(context, 'Add a host first, then send a reward.');
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reward Distribution', style: AppTheme.display(19)),
              const SizedBox(height: 6),
              Text(
                'Send reward coins from your own wallet '
                '(${state.formatNumber(state.coins)} coins) to a host. '
                'The host gets a notification and a wallet record.',
                style: AppTheme.body(13.5, color: AppTheme.muted),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: hosts.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final host = hosts[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        host.nickname,
                        style: AppTheme.body(14.5, weight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        'ID ${host.zomeoId.isEmpty ? '-' : host.zomeoId}',
                        style: AppTheme.body(12, color: AppTheme.muted),
                      ),
                      trailing: const Icon(
                        Icons.card_giftcard_outlined,
                        color: AppTheme.gold2,
                      ),
                      onTap: () {
                        Navigator.of(sheetContext).pop();
                        _amountSheet(
                          context: context,
                          title: 'Reward ${host.nickname}',
                          detail:
                              'Coins will be deducted from your wallet and '
                              'added to ${host.nickname}\'s wallet.',
                          label: 'Reward coins',
                          buttonLabel: 'Send reward',
                          success: 'Reward sent to ${host.nickname}',
                          onSubmit: (amount) =>
                              _agency.sendReward(profile, host, amount),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _eventsSheet(
    BuildContext context,
    AppState state,
    UserProfile profile, {
    required String title,
    required Set<String> types,
    required String emptyText,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTheme.display(19)),
              const SizedBox(height: 10),
              StreamBuilder<List<AgencyEvent>>(
                stream: _agency.eventsStream(profile.uid),
                builder: (context, snapshot) {
                  final items = (snapshot.data ?? const <AgencyEvent>[])
                      .where((e) => types.contains(e.type))
                      .toList();
                  if (items.isEmpty) {
                    return Text(
                      emptyText,
                      style: AppTheme.body(13.5, color: AppTheme.muted),
                    );
                  }
                  return Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final item = items[i];
                        final date = item.createdAt;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const ProIconBadge(
                            icon: Icons.exit_to_app_outlined,
                            size: 40,
                          ),
                          title: Text(
                            item.targetName.isEmpty ? 'Host' : item.targetName,
                            style: AppTheme.body(14.5, weight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            [
                              if (item.note.isNotEmpty) item.note,
                              if (date != null)
                                '${date.day}/${date.month}/${date.year}',
                            ].join(' • '),
                            style: AppTheme.body(12, color: AppTheme.muted),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _disbandSheet(
    BuildContext context,
    UserProfile profile,
    List<UserProfile> hosts,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Disband Agency', style: AppTheme.display(19)),
              const SizedBox(height: 8),
              Text(
                'All ${hosts.length} host(s) will be released from this '
                'agency and host exit records will be saved. Claimed '
                'salary and your wallet stay with you. You can reactivate '
                'the agency later, but hosts must be added again.',
                style: AppTheme.body(13.5, color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Disband agency',
                  onPressed: _busy
                      ? null
                      : () async {
                          Navigator.of(sheetContext).pop();
                          await _run(
                            'Agency disbanded',
                            () => _agency.disband(profile, hosts),
                          );
                        },
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Cancel',
                  ghost: true,
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgencyData {
  final Map<String, WalletModel> wallets;
  final List<WithdrawalRequest> withdrawals;
  final List<AgencyGiftRecord> gifts;
  final Map<String, int> claimedByHost;
  final Map<String, AgencyWeeklyClaim> weeklyClaims;
  final String ownerUid;
  final int commissionWalletBalance;
  final Map<String, int> commissionGiftCoinsByHost;
  final int monthCommissionBeans;

  const _AgencyData({
    required this.wallets,
    required this.withdrawals,
    this.gifts = const [],
    this.claimedByHost = const {},
    this.weeklyClaims = const {},
    this.ownerUid = '',
    this.commissionWalletBalance = 0,
    this.commissionGiftCoinsByHost = const {},
    this.monthCommissionBeans = 0,
  });

  const _AgencyData.empty()
    : wallets = const {},
      withdrawals = const [],
      gifts = const [],
      claimedByHost = const {},
      weeklyClaims = const {},
      ownerUid = '',
      commissionWalletBalance = 0,
      commissionGiftCoinsByHost = const {},
      monthCommissionBeans = 0;

  int get hostIncomeBeans => wallets.values.fold(
    0,
    (sum, wallet) => sum + AgencyMath.hostBeansIncome(wallet.totalGiftReceived),
  );

  int get salaryBeans =>
      commissionWalletBalance +
      claimedSalaryBeans +
      wallets.entries.fold(0, (sum, entry) {
        final legacyTotal =
            entry.value.totalGiftReceived -
            (commissionGiftCoinsByHost[entry.key] ?? 0);
        return sum +
            AgencyMath.legacyCommissionEarnedBeans(
              legacyTotal < 0 ? 0 : legacyTotal,
            );
      });

  int get claimedSalaryBeans =>
      claimedByHost.values.fold(0, (sum, value) => sum + value);

  int get availableSalaryBeans {
    var total = commissionWalletBalance;
    for (final entry in wallets.entries) {
      final legacyTotal =
          entry.value.totalGiftReceived -
          (commissionGiftCoinsByHost[entry.key] ?? 0);
      final earned = AgencyMath.legacyCommissionEarnedBeans(
        legacyTotal < 0 ? 0 : legacyTotal,
      );
      final claimed = claimedByHost[entry.key] ?? 0;
      if (earned > claimed) total += earned - claimed;
    }
    return total;
  }

  List<AgencyGiftRecord> get _monthGifts {
    final start = AgencyMath.monthStartPkt(DateTime.now().toUtc());
    return gifts
        .where((g) => g.createdAt != null && !g.createdAt!.isBefore(start))
        .toList();
  }

  int get monthHostIncomeBeans =>
      _monthGifts.fold(0, (sum, g) => sum + g.beansEarned);

  int get monthSalaryBeans => monthCommissionBeans > 0
      ? monthCommissionBeans
      : (monthHostIncomeBeans * 24) ~/ 100;

  bool _inMonth(DateTime? date) {
    if (date == null) return false;
    return !date.isBefore(AgencyMath.monthStartPkt(DateTime.now().toUtc()));
  }

  int get approvedWithdrawalBeans => withdrawals
      .where((w) => w.status == 'approved' && w.uid != ownerUid)
      .fold(0, (sum, w) => sum + w.beansAmount);

  int get pendingWithdrawalBeans => withdrawals
      .where((w) => w.status == 'pending' && w.uid != ownerUid)
      .fold(0, (sum, w) => sum + w.beansAmount);

  int get monthApprovedWithdrawalBeans => withdrawals
      .where(
        (w) =>
            w.status == 'approved' &&
            w.uid != ownerUid &&
            _inMonth(w.createdAt),
      )
      .fold(0, (sum, w) => sum + w.beansAmount);

  int get monthPendingWithdrawalBeans => withdrawals
      .where(
        (w) =>
            w.status == 'pending' && w.uid != ownerUid && _inMonth(w.createdAt),
      )
      .fold(0, (sum, w) => sum + w.beansAmount);

  Map<String, int> weeklyProgress(int hostCount) {
    final start = AgencyMath.weekStartPkt(DateTime.now().toUtc());
    final week = gifts
        .where((g) => g.createdAt != null && !g.createdAt!.isBefore(start))
        .toList();
    return {
      'weekly_host_income': week.fold(0, (sum, g) => sum + g.beansEarned),
      'weekly_gift_hosts': week.map((g) => g.recipientUid).toSet().length,
      'weekly_team_size': hostCount,
    };
  }
}
