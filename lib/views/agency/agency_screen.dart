import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/application_item.dart';
import '../../models/user_profile.dart';
import '../../models/wallet_model.dart';
import '../../models/withdrawal_request.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../profile/user_profile_screen.dart';
import '../settings/settings_screen.dart';
import '../tasks/tasks_screen.dart';
import '../wallet/wallet_screen.dart';

/// Agency Center (client reference "My Agency"): agency header
/// with the exact Agency badge, agency code and member count,
/// Agency Data / Weekly Tasks tabs, available salary with
/// Exchange / Withdrawal, host income overview, hosts overview
/// and the quick actions (host management, invite host, income
/// details, withdrawal records, host exit records, reward
/// distribution, disband agency). Layout follows the reference;
/// colours stay Mini Voice Party red/gold. Every number is real
/// host/wallet/withdrawal data in beans -- salary is the 10%
/// commission estimate, never a fake dollar payout, and actions
/// that are not live yet say so plainly.
class AgencyScreen extends StatefulWidget {
  const AgencyScreen({super.key});

  @override
  State<AgencyScreen> createState() => _AgencyScreenState();
}

class _AgencyScreenState extends State<AgencyScreen> {
  int _tab = 0;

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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('My Agency'),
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
    return StreamBuilder<List<UserProfile>>(
      stream: state.phase5Service.agencyHostsStream(codes),
      builder: (context, hostsSnap) {
        final hosts = hostsSnap.data ?? const <UserProfile>[];
        final hostUids = hosts.map((h) => h.uid).toList();
        return FutureBuilder<_AgencyData>(
          key: ValueKey(hostUids.join(',')),
          future: _loadData(state, profile, hostUids),
          builder: (context, dataSnap) {
            final data = dataSnap.data ?? const _AgencyData.empty();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                _headerCard(
                  context,
                  state,
                  application,
                  memberCount: hosts.length,
                ),
                const SizedBox(height: 14),
                _tabs(),
                const SizedBox(height: 14),
                if (_tab == 1)
                  _weeklyTasks(context)
                else ...[
                  _salaryCard(context, state, data),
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
                    'Some agency data could not load. Publish the latest Firestore rules, then reopen Agency Center.',
                    style: AppTheme.body(12.5, color: AppTheme.muted),
                  ),
                ],
              ],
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
    return _AgencyData(wallets: wallets, withdrawals: withdrawals);
  }

  Widget _headerCard(
    BuildContext context,
    AppState state,
    ApplicationItem? application, {
    required int? memberCount,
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
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Agency code copied'),
                              ),
                            );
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
            onPressed: () => _notLiveSheet(
              context,
              'Reward Distribution',
              'Reward distribution is not live yet. No rewards are sent from here until the payout system opens.',
            ),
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
                    color: selected ? AppTheme.gold2 : Colors.transparent,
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

  Widget _weeklyTasks(BuildContext context) {
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Weekly Tasks', style: AppTheme.display(18)),
          const SizedBox(height: 6),
          Text(
            'Agency weekly tasks are not live yet. Your daily tasks and check-in are in Tasks and check-in.',
            style: AppTheme.body(13.5, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GoldButton(
              label: 'Open Tasks and check-in',
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const TasksScreen())),
            ),
          ),
        ],
      ),
    );
  }

  Widget _salaryCard(BuildContext context, AppState state, _AgencyData data) {
    return ProCard(
      child: Row(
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
                    '${state.formatNumber(data.salaryBeans)} beans',
                    maxLines: 1,
                    style: AppTheme.display(28),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Estimate only: 10% of host income. Payout is not live yet.',
                  style: AppTheme.body(11.5, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              OutlinedButton(
                onPressed: () => _notLiveSheet(
                  context,
                  'Exchange',
                  'Salary exchange is not live yet. Beans stay in host wallets until the payout system opens.',
                ),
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
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.card2,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Text(
                  'All Time',
                  style: AppTheme.body(12.5, weight: FontWeight.w800),
                ),
              ),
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
          row('Host Total Income', data.hostIncomeBeans),
          row('Host Total Withdrawals', data.approvedWithdrawalBeans),
          row('Pending Withdrawals', data.pendingWithdrawalBeans),
          const Divider(height: 18),
          row('My Salary (10% estimate)', data.salaryBeans, bold: true),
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
            () => _hostsSheet(context, state, hosts, data, income: false),
          ),
          action(
            Icons.person_add_alt_outlined,
            'Invite Host',
            () => _inviteSheet(context, profile),
          ),
          action(
            Icons.payments_outlined,
            'Income Details',
            () => _hostsSheet(context, state, hosts, data, income: true),
          ),
          action(
            Icons.receipt_long_outlined,
            'Withdrawal Records',
            () => _withdrawalsSheet(context, state, data),
          ),
          action(
            Icons.exit_to_app_outlined,
            'Host Exit Records',
            () => _notLiveSheet(
              context,
              'Host Exit Records',
              'No host exit records yet. When a host leaves this agency, the record will show here.',
            ),
          ),
          action(
            Icons.card_giftcard_outlined,
            'Reward Distribution',
            () => _notLiveSheet(
              context,
              'Reward Distribution',
              'Reward distribution is not live yet. No rewards are sent from here until the payout system opens.',
            ),
          ),
          action(
            Icons.group_off_outlined,
            'Disband Agency',
            () => _notLiveSheet(
              context,
              'Disband Agency',
              'An agency cannot be disbanded from the app yet. Ask the Global Manager from Feedback & Help; your hosts stay assigned until the team confirms.',
            ),
            danger: true,
          ),
        ],
      ),
    );
  }

  void _hostsSheet(
    BuildContext context,
    AppState state,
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
                          '${host.currentRoomId.isEmpty ? 'Not in a room' : 'Live now'}',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                        trailing: Text(
                          '${state.formatNumber(wallet?.beans ?? 0)} beans',
                          style: AppTheme.body(
                            12.5,
                            weight: FontWeight.w800,
                            color: AppTheme.gold2,
                          ),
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
              Text('Invite Host', style: AppTheme.display(19)),
              const SizedBox(height: 8),
              Text(
                code.isEmpty
                    ? 'Your agency code is not assigned yet. Ask the Global Manager panel to assign your agency code, then hosts can join with it.'
                    : 'Share this agency code with the host. The host enters it as the invitation code when applying to be a host.',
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
                        Navigator.of(sheetContext).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Agency code copied')),
                        );
                      }
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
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

  void _notLiveSheet(BuildContext context, String title, String message) {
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
              Text(title, style: AppTheme.display(19)),
              const SizedBox(height: 8),
              Text(message, style: AppTheme.body(13.5, color: AppTheme.muted)),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Got it',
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

  const _AgencyData({required this.wallets, required this.withdrawals});

  const _AgencyData.empty() : wallets = const {}, withdrawals = const [];

  int get _hostBeans =>
      wallets.values.fold(0, (sum, wallet) => sum + wallet.beans);

  int get approvedWithdrawalBeans => withdrawals
      .where((w) => w.status == 'approved')
      .fold(0, (sum, w) => sum + w.beansAmount);

  int get pendingWithdrawalBeans => withdrawals
      .where((w) => w.status == 'pending')
      .fold(0, (sum, w) => sum + w.beansAmount);

  /// Beans hosts earned and still hold, plus beans already held
  /// for or paid out through withdrawal requests.
  int get hostIncomeBeans =>
      _hostBeans + approvedWithdrawalBeans + pendingWithdrawalBeans;

  int get salaryBeans => (hostIncomeBeans * 0.1).round();
}
