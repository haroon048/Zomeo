import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/admin_user.dart';
import '../../models/application_item.dart';
import '../../models/report_item.dart';
import '../../models/room_model.dart';
import '../../models/support_message.dart';
import '../../models/user_profile.dart';
import '../../models/withdrawal_request.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/downline_card.dart';
import '../../widgets/panel_records_card.dart';
import '../../widgets/pro_widgets.dart';
import 'role_bundle_creator.dart';
import '../../widgets/app_popup.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final _searchCtrl = TextEditingController();
  List<UserProfile> _users = [];
  bool _searching = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.canSeeAdminPanel) {
      return Scaffold(
        appBar: const PanelAppBar(
          title: 'Admin Center',
          subtitle: 'Reports, users, rooms and applications',
          icon: Icons.shield_outlined,
        ),
        body: const ProBackground(
          child: PanelAccessMessage(
            title: 'Admin Center',
            message: 'Admin Center access is not enabled for this account.',
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: PanelAppBar(
          title: 'Admin Center (${state.adminUser?.role ?? 'admin'})',
          subtitle: 'Reports, users, rooms and applications',
          icon: Icons.shield_outlined,
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Create'),
              Tab(text: 'Reports'),
              Tab(text: 'Support'),
              Tab(text: 'Users'),
              Tab(text: 'Rooms'),
              Tab(text: 'Withdrawals'),
              Tab(text: 'Applications'),
            ],
          ),
        ),
        body: ProBackground(
          child: TabBarView(
            children: [
              Column(
                children: [
                  SizedBox(
                    height: 300,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: const Column(
                        children: [
                          PanelRecordsCard(role: 'admin'),
                          SizedBox(height: 14),
                          DownlineCard(title: 'My Team (Downline)'),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: RoleBundleCreator(
                      manager:
                          state.adminUser ??
                          AdminUser(
                            uid: state.authUid ?? state.myProfile?.uid ?? '',
                            role: 'admin',
                            country: state.myProfile?.country ?? '',
                            nickname: state.myProfile?.nickname ?? '',
                          ),
                      roles: const ['bd', 'agency'],
                      heading: 'Create BD Center / Agency Center',
                    ),
                  ),
                ],
              ),
              _reportsTab(state),
              _supportTab(state),
              _usersTab(state),
              _roomsTab(state),
              _withdrawalsTab(state),
              _applicationsTab(state),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reportsTab(AppState state) {
    return StreamBuilder<List<ReportItem>>(
      stream: state.phase5Service.reportsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error('Reports could not load.');
        if (!snapshot.hasData) return _loading();
        final items = snapshot.data!;
        final open = items.where((item) => item.status == 'open').length;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _countCard('Open reports', open, 'Total shown ${items.length}'),
            if (items.isEmpty) _empty('No reports yet.'),
            ...items.map(
              (item) => _card(
                title: '${item.targetType} • ${item.status} • ${item.reason}',
                body:
                    'By ${item.reporterName}\nTarget ID: ${item.targetId}\n'
                    'Target UID: ${item.targetUid}\n${item.details}',
                actions: [
                  _action('Reviewed', () async {
                    await state.phase5Service.reviewReport(
                      reportId: item.id,
                      adminUid: state.authUid!,
                      status: 'reviewed',
                    );
                  }),
                  _action('Dismiss', () async {
                    await state.phase5Service.reviewReport(
                      reportId: item.id,
                      adminUid: state.authUid!,
                      status: 'dismissed',
                    );
                  }),
                  _action('Actioned', () async {
                    await state.phase5Service.reviewReport(
                      reportId: item.id,
                      adminUid: state.authUid!,
                      status: 'actioned',
                    );
                  }),
                  if (item.targetType == 'moment')
                    _action('Delete moment', () async {
                      await state.phase5Service.deleteMoment(item.targetId);
                      await state.phase5Service.reviewReport(
                        reportId: item.id,
                        adminUid: state.authUid!,
                        status: 'actioned',
                      );
                    }),
                  if (item.targetType == 'room')
                    _action('Close room', () async {
                      await state.phase5Service.deleteRoom(item.targetId);
                      await state.phase5Service.reviewReport(
                        reportId: item.id,
                        adminUid: state.authUid!,
                        status: 'actioned',
                      );
                    }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _supportTab(AppState state) {
    return StreamBuilder<List<SupportMessage>>(
      stream: state.phase5Service.supportQueueStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error('Support queue could not load.');
        if (!snapshot.hasData) return _loading();
        final items = snapshot.data!;
        final open = items.where((item) => item.status == 'open').length;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _countCard('Open support', open, 'Total shown ${items.length}'),
            if (items.isEmpty) _empty('No support messages yet.'),
            ...items.map(
              (item) => _card(
                title: '${item.team} • ${item.status}',
                body:
                    'From ${item.senderName}\n${item.message}'
                    '${item.reply.isEmpty ? '' : '\nReply: ${item.reply}'}',
                actions: [
                  _action('Reply', () => _replyDialog(state, item, false)),
                  _action(
                    'Reply & close',
                    () => _replyDialog(state, item, true),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _usersTab(AppState state) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                decoration: const InputDecoration(
                  hintText: 'Search nickname',
                  prefixIcon: Icon(Icons.search),
                ),
                onSubmitted: (_) => _search(state),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _searching ? null : () => _search(state),
              child: const Text('Search'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_searching) _loading(),
        if (!_searching && _users.isEmpty)
          _empty('Search a user to suspend or unsuspend.'),
        ..._users.map(
          (user) => _card(
            title: user.nickname,
            body: 'UID: ${user.uid}\nCountry: ${user.country}',
            bodyWidget: LiveWalletLevels(
              uid: user.uid,
              builder: (context, senderLevel, receiverLevel, _) => Text(
                'Sending Lv ${senderLevel ?? '--'} • '
                'Receiving Lv ${receiverLevel ?? '--'}',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
            ),
            actions: [
              _action('Suspend', () => _suspendDialog(state, user)),
              _action('Unsuspend', () async {
                await state.phase5Service.unsuspendUser(
                  targetUid: user.uid,
                  adminUid: state.authUid!,
                );
                _snack('User unsuspended.');
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _roomsTab(AppState state) {
    return StreamBuilder<List<RoomModel>>(
      stream: state.phase5Service.roomsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error('Rooms could not load.');
        if (!snapshot.hasData) return _loading();
        final items = snapshot.data!;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _countCard('Live rooms', items.length, 'Close abusive rooms here'),
            if (items.isEmpty) _empty('No rooms yet.'),
            ...items.map(
              (room) => _card(
                title: room.title,
                body:
                    'Host: ${room.hostName}\nRoom ID: ${room.id}\nOnline: ${room.online}',
                actions: [
                  _action('Close room', () async {
                    await state.phase5Service.deleteRoom(room.id);
                    _snack('Room closed.');
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _withdrawalsTab(AppState state) {
    return StreamBuilder<List<WithdrawalRequest>>(
      stream: state.phase5Service.withdrawalQueueStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _error('Withdrawal queue could not load.');
        }
        if (!snapshot.hasData) return _loading();
        final items = snapshot.data!;
        final pending = items.where((item) => item.status == 'pending').length;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _countCard(
              'Pending withdrawals',
              pending,
              'Approval here does not send money. Payout is not live.',
            ),
            if (items.isEmpty) _empty('No withdrawal requests yet.'),
            ...items.map(
              (item) => _card(
                title: '${item.nickname} • ${item.beansAmount} beans',
                body:
                    '${item.method} ••••${item.accountLastDigits}\n'
                    'Title: ${item.accountTitle}\nStatus: ${item.status}'
                    '${item.adminNote.isEmpty ? '' : '\nNote: ${item.adminNote}'}',
                actions: [
                  _action('Approve record', () async {
                    await state.phase5Service.reviewWithdrawal(
                      requestId: item.id,
                      adminUid: state.authUid!,
                      status: 'approved',
                      note:
                          'Approved for payout when payout goes live. No money sent yet.',
                    );
                  }),
                  _action('Reject', () async {
                    await state.phase5Service.reviewWithdrawal(
                      requestId: item.id,
                      adminUid: state.authUid!,
                      status: 'rejected',
                      note: 'Rejected by admin. Held beans returned.',
                      ownerUid: item.uid,
                      beansAmount: item.beansAmount,
                    );
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _search(AppState state) async {
    setState(() => _searching = true);
    try {
      final users = await state.phase5Service.searchUsers(_searchCtrl.text);
      if (mounted) setState(() => _users = users);
    } catch (_) {
      _snack('User search failed.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _replyDialog(
    AppState state,
    SupportMessage item,
    bool close,
  ) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reply to support message'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(hintText: 'Write reply'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(close ? 'Reply & close' : 'Send reply'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await state.phase5Service.replySupport(
        message: item,
        admin: state.myProfile!,
        reply: ctrl.text,
        close: close,
      );
      _snack('Support reply sent.');
    }
    ctrl.dispose();
  }

  Future<void> _suspendDialog(AppState state, UserProfile user) async {
    final reasonCtrl = TextEditingController();
    var days = 7;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: Text('Suspend ${user.nickname}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: reasonCtrl,
                maxLength: 240,
                decoration: const InputDecoration(hintText: 'Reason'),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [1, 7, 30, 0].map((value) {
                  return ChoiceChip(
                    label: Text(value == 0 ? 'Until review' : '$value days'),
                    selected: days == value,
                    onSelected: (_) => setLocal(() => days = value),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Suspend'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await state.phase5Service.suspendUser(
        targetUid: user.uid,
        adminUid: state.authUid!,
        reason: reasonCtrl.text,
        days: days,
      );
      _snack('User suspended.');
    }
    reasonCtrl.dispose();
  }

  Widget _countCard(String label, int count, String note) {
    return PanelCard(
      title: label,
      subtitle: note,
      dense: true,
      trailing: Text(
        '$count',
        style: AppTheme.display(26, color: AppTheme.champagne),
      ),
      children: const [],
    );
  }

  Widget _card({
    required String title,
    required String body,
    Widget? bodyWidget,
    required List<Widget> actions,
  }) {
    return PanelCard(
      title: title,
      dense: true,
      children: [
        Text(body, style: AppTheme.body(13, color: AppTheme.muted)),
        if (bodyWidget != null) ...[const SizedBox(height: 4), bodyWidget],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: actions),
      ],
    );
  }

  Widget _action(String label, Future<void> Function() onTap) {
    return OutlinedButton(
      onPressed: () async {
        try {
          await onTap();
        } catch (_) {
          _snack(
            'This action could not be completed. Please try again in a moment.',
          );
        }
      },
      child: Text(label),
    );
  }

  Widget _loading() => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: CircularProgressIndicator(color: AppTheme.gold),
    ),
  );

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppTheme.body(13, color: AppTheme.muted),
    ),
  );

  Widget _applicationsTab(AppState state) {
    return StreamBuilder<List<ApplicationItem>>(
      stream: state.phase5Service.applicationsQueueStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _error('Applications could not load.');
        if (!snapshot.hasData) return _loading();
        final items = snapshot.data!;
        if (items.isEmpty) return _empty('No applications yet.');
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final item = items[i];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.typeLabel} application',
                      style: AppTheme.display(16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.name} • ${item.phone}${item.agencyName.isEmpty ? '' : ' • ${item.agencyName}'}',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    Text(
                      'Status: ${item.status}',
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                    if (item.status == 'pending')
                      Row(
                        children: [
                          TextButton(
                            onPressed: () =>
                                state.phase5Service.reviewApplication(
                                  applicationId: item.id,
                                  adminUid: state.authUid ?? '',
                                  status: 'approved',
                                ),
                            child: const Text('Approve'),
                          ),
                          TextButton(
                            onPressed: () =>
                                state.phase5Service.reviewApplication(
                                  applicationId: item.id,
                                  adminUid: state.authUid ?? '',
                                  status: 'rejected',
                                ),
                            child: const Text('Reject'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _error(String text) => _empty(text);

  void _snack(String text) {
    if (!mounted) return;
    AppPopup.show(context, text);
  }
}
