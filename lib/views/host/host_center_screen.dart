import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/host_stats.dart';
import '../../models/salary_plan.dart';
import '../../services/agency_service.dart';
import '../../widgets/salary_targets_card.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/week_chart.dart';
import '../agency/agency_screen.dart';
import '../room/create_room_screen.dart';

class HostCenterScreen extends StatefulWidget {
  const HostCenterScreen({super.key});
  @override
  State<HostCenterScreen> createState() => _HostCenterScreenState();
}

class _HostCenterScreenState extends State<HostCenterScreen> {
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _msgCtrl = TextEditingController(
    text: 'Welcome to my room! I\'m currently would love to have you join!',
  );
  bool _terms = false;
  String? _nameError;
  String? _termsError;
  bool _autoMsg = false;
  Timer? _ticker;
  final AgencyService _salary = AgencyService();
  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.hostStatus == 'active') {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const PanelAppBar(
          title: 'Host Center',
          subtitle: 'Earnings, live time and rewards',
          icon: Icons.headset_mic_outlined,
          leadingIcon: Icons.close_rounded,
        ),
        body: ProBackground(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProCard(
                  gradient: AppTheme.brandGradient,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.diamond,
                            size: 18,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              'Diamond Wallet Balance',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w700,
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          state.formatNumber(state.beans),
                          maxLines: 1,
                          style: AppTheme.display(38, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Host share 50% of sending, in diamonds • '
                        '${DollarMath.usdFromBeans(state.beans)} salary value',
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          12.5,
                          weight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.82),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _salaryTargets(state),
                const SizedBox(height: 14),
                _liveCard(state),
                const SizedBox(height: 14),
                ProCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _infoCol('Host name', state.me.name)),
                          Expanded(
                            child: _infoCol(
                              'Host Mini Voice Party ID',
                              state.authUid == null ? '-' : '${state.me.id}',
                              align: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _infoCol('Agency ID', '-')),
                          Expanded(
                            child: _infoCol('Agency name', 'Not assigned'),
                          ),
                          Expanded(
                            child: _infoCol(
                              'Agent\'s Mini Voice Party ID',
                              '-',
                              align: TextAlign.end,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const AgencyScreen(),
                            ),
                          ),
                          icon: const Icon(
                            Icons.business_center_outlined,
                            size: 18,
                          ),
                          label: Text(
                            'Join another agency',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              13.5,
                              weight: FontWeight.w800,
                              color: AppTheme.violet,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ProCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const ProIconBadge(
                            icon: Icons.mark_chat_unread_outlined,
                            size: 42,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Auto Message for New Users',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.display(17),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                        decoration: BoxDecoration(
                          color: AppTheme.card2,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Enable Auto Message',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  14,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Switch(
                              value: _autoMsg,
                              activeThumbColor: Colors.white,
                              onChanged: (v) {
                                setState(() => _autoMsg = v);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      v
                                          ? 'Auto message enabled'
                                          : 'Auto message disabled',
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            width: 4,
                            height: 16,
                            decoration: BoxDecoration(
                              color: AppTheme.pink,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Message Content',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(14, weight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _msgCtrl,
                        maxLength: 200,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Welcome message for new users',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (_) => AlertDialog(
                                    title: Text(
                                      'Preview Message',
                                      style: AppTheme.display(16),
                                    ),
                                    content: Text(
                                      _msgCtrl.text.isEmpty
                                          ? 'No message yet.'
                                          : _msgCtrl.text,
                                      style: AppTheme.body(14),
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(context).pop(),
                                        child: Text(
                                          'Close',
                                          style: AppTheme.body(
                                            14,
                                            weight: FontWeight.w800,
                                            color: AppTheme.violet,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              child: Text(
                                'Preview Message',
                                style: AppTheme.body(
                                  13,
                                  weight: FontWeight.w800,
                                  color: AppTheme.violet,
                                ),
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Auto message saved'),
                                  ),
                                ),
                            child: Text(
                              'Save',
                              style: AppTheme.body(
                                13,
                                weight: FontWeight.w800,
                                color: AppTheme.violet,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                ProCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const ProIconBadge(
                            icon: Icons.insights_outlined,
                            size: 40,
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Text(
                              'Today\'s Auto Message Statistics:',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(15, weight: FontWeight.w800),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '• Messages Sent: 0/30 (Daily limit)',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ).copyWith(height: 1.4),
                      ),
                      Text(
                        '• Room Entrances: 0',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ).copyWith(height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Settings & Restrictions:',
                        style: AppTheme.body(15, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '• Auto-send only when you\'re on mic position',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ).copyWith(height: 1.4),
                      ),
                      Text(
                        '• Maximum 30 messages per day',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ).copyWith(height: 1.4),
                      ),
                      Text(
                        '• Messages sent only to users registered ≤72 hours',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ).copyWith(height: 1.4),
                      ),
                      Text(
                        '• You cannot see sent messages in your chat history',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ).copyWith(height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _dataCard('Today\'s working data', const Color(0xFF19C2B8), 3, [
                  [
                    'Receive gold',
                    state.formatNumber(state.hostGiftSummary.todayCoins),
                  ],
                  [
                    'Receive diamond',
                    state.formatNumber(state.hostGiftSummary.todayDiamonds),
                  ],
                  [
                    'Valid hours',
                    HostStatsCalc.formatValidHours(state.todayLiveSeconds),
                  ],
                  [
                    'Live time',
                    HostStatsCalc.formatHms(state.todayLiveSeconds),
                  ],
                  [
                    'Valid day progress',
                    '${HostStatsCalc.formatHms(state.todayLiveSeconds)} / 02:00:00${state.todayIsValidDay ? ' ✓' : ''}',
                  ],
                  ['Spenders', '${state.hostGiftSummary.todaySpenders}'],
                  [
                    'Diamond wallet consumption',
                    state.formatNumber(_diamondConsumption(state, true)),
                  ],
                ]),
                const SizedBox(height: 12),
                _dataCard(
                  'Working data for this week',
                  const Color(0xFFFFC107),
                  4,
                  [
                    [
                      'Gift coins received',
                      state.formatNumber(state.hostGiftSummary.weekCoins),
                    ],
                    [
                      'Receive diamond',
                      state.formatNumber(state.hostGiftSummary.weekDiamonds),
                    ],
                    ['Valid day (2h/day)', '${state.validDaysThisWeek}'],
                    [
                      'Valid hours',
                      HostStatsCalc.formatValidHours(state.weekLiveSeconds),
                    ],
                    [
                      'Live time',
                      HostStatsCalc.formatHms(state.weekLiveSeconds),
                    ],
                    ['Spenders', '${state.hostGiftSummary.weekSpenders}'],
                    [
                      'Diamond wallet consumption',
                      state.formatNumber(_diamondConsumption(state, false)),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                _chart(
                  'Gift coins received',
                  state.hostGiftSummary.lastWeekDailyCoins,
                  state.hostGiftSummary.thisWeekDailyCoins,
                  state,
                ),
                const SizedBox(height: 12),
                _chart(
                  'Receive diamond',
                  state.hostGiftSummary.lastWeekDailyDiamonds,
                  state.hostGiftSummary.thisWeekDailyDiamonds,
                  state,
                ),
                const SizedBox(height: 12),
                _chart(
                  'Number of gift spenders',
                  state.hostGiftSummary.lastWeekDailySpenders,
                  state.hostGiftSummary.thisWeekDailySpenders,
                  state,
                ),
                const SizedBox(height: 14),
                ProCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ProIconBadge(icon: Icons.schedule, size: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Billing period',
                              style: AppTheme.body(
                                12.5,
                                weight: FontWeight.w700,
                                color: AppTheme.muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _billingPeriod(),
                              style: AppTheme.body(14, weight: FontWeight.w800),
                            ),
                            Text(
                              '(UTC+5:00)',
                              style: AppTheme.body(14, weight: FontWeight.w800),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Update in',
                              style: AppTheme.body(
                                12.5,
                                weight: FontWeight.w700,
                                color: AppTheme.muted,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(_updateIn(), style: AppTheme.display(18)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: GoldButton(
                    label: 'Go live now',
                    onPressed: () => showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => const CreateRoomSheet(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      );
    }
    if (state.hostStatus == 'pending') {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const PanelAppBar(
          title: 'Host Center',
          subtitle: 'Earnings, live time and rewards',
          icon: Icons.headset_mic_outlined,
        ),
        body: const ProBackground(
          child: ProEmptyState(
            icon: Icons.headset,
            title: 'Application sent',
            subtitle:
                'We are reviewing your application. You will be notified when it is approved.',
            action: SizedBox(
              width: 30,
              height: 30,
              child: CircularProgressIndicator(
                color: AppTheme.violet,
                strokeWidth: 3.2,
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: const PanelAppBar(
        title: 'Host Center',
        subtitle: 'Earnings, live time and rewards',
        icon: Icons.headset_mic_outlined,
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProCard(
                gradient: AppTheme.brandGradient,
                padding: const EdgeInsets.all(18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.28),
                        ),
                      ),
                      child: const Icon(
                        Icons.headset,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Hosts earn beans from gifts in their rooms. Apply to unlock the host dashboard.',
                        style: AppTheme.body(
                          14,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ).copyWith(height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ProCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Full name',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        hintText: 'As on your ID',
                        errorText: _nameError,
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Agency code (optional)',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 7),
                    TextField(
                      controller: _codeCtrl,
                      decoration: const InputDecoration(
                        hintText: 'AGN-1234',
                        prefixIcon: Icon(Icons.business_center_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _terms,
                          activeColor: AppTheme.violet,
                          onChanged: (v) => setState(() => _terms = v ?? false),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              'I confirm I am 18 or older and accept the host agreement.',
                              style: AppTheme.body(
                                12.5,
                                weight: FontWeight.w600,
                                color: AppTheme.muted,
                              ).copyWith(height: 1.35),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_termsError != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 12, top: 2),
                        child: Text(
                          _termsError!,
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w700,
                            color: AppTheme.err,
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: GoldButton(
                        label: 'Submit application',
                        onPressed: () {
                          setState(() {
                            _nameError = _nameCtrl.text.trim().length < 3
                                ? 'Enter your full name.'
                                : null;
                            _termsError = _terms
                                ? null
                                : 'Accept the host agreement.';
                          });
                          if (_nameError != null || _termsError != null) return;
                          final profile = state.myProfile;
                          if (profile == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Sign in to apply as host.'),
                              ),
                            );
                            return;
                          }
                          state.setHostStatus('pending');
                          state.phase5Service
                              .submitApplication(
                                profile: profile,
                                type: 'host',
                                name: _nameCtrl.text,
                                phone: '',
                                agencyName: _codeCtrl.text,
                              )
                              .catchError((_) {
                                state.setHostStatus('none');
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Application could not submit. Try again.',
                                      ),
                                    ),
                                  );
                                }
                              });
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _salaryTargets(AppState state) {
    final profile = state.myProfile;
    if (profile == null) return const SizedBox.shrink();
    return FutureBuilder<int>(
      key: ValueKey('salary_${profile.uid}'),
      future: () async {
        try {
          return await _salary.hostMonthGiftBeans(profile.uid);
        } catch (_) {
          return 0;
        }
      }(),
      builder: (context, snapshot) {
        final diamonds = snapshot.data ?? 0;
        return SalaryTargetsCard(
          scope: SalaryTargets.hostScope,
          progressDiamonds: diamonds,
          salaryDiamonds: diamonds,
          formatNumber: state.formatNumber,
        );
      },
    );
  }

  Widget _liveCard(AppState state) {
    final live = state.isLiveSeated;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.brandGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepPurple.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: live ? AppTheme.ok : Colors.white54,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  live ? 'Live now: Yes' : 'Live now: No',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(16).copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _liveStat(
                  'This session',
                  HostStatsCalc.formatHms(state.liveSessionSeconds),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _liveStat(
                  'Today live time',
                  HostStatsCalc.formatHms(state.todayLiveSeconds),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _liveStat(
                  'Week live time',
                  HostStatsCalc.formatHms(state.weekLiveSeconds),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Live time counts while you are seated on a mic seat, even if muted.',
            style: AppTheme.body(
              12,
              weight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.85),
            ).copyWith(height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _liveStat(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(
              11,
              weight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: AppTheme.display(17).copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  int _diamondConsumption(AppState state, bool todayOnly) {
    final now = DateTime.now().toUtc();
    final start = todayOnly
        ? HostStatsCalc.pktDateOnly(now)
        : HostStatsCalc.weekStartPkt(now);
    var total = 0;
    for (final entry in state.ledgerEntries) {
      if (entry.type != 'withdrawal_hold' || entry.createdAt == null) {
        continue;
      }
      final day = HostStatsCalc.pktDateOnly(entry.createdAt!.toUtc());
      if (!day.isBefore(start)) total += -entry.amountBeans;
    }
    return total;
  }

  String _billingPeriod() {
    final start = HostStatsCalc.weekStartPkt(DateTime.now().toUtc());
    final end = start.add(const Duration(days: 6));
    return '${HostStatsCalc.dateKeyOfPkt(start)} 00:00:00 ~ '
        '${HostStatsCalc.dateKeyOfPkt(end)} 23:59:59';
  }

  String _updateIn() {
    final pkt = HostStatsCalc.pktNow(DateTime.now().toUtc());
    final midnight = DateTime.utc(pkt.year, pkt.month, pkt.day + 1);
    final left = midnight.difference(pkt);
    final hours = left.inHours.toString().padLeft(2, '0');
    final minutes = (left.inMinutes % 60).toString().padLeft(2, '0');
    return '$hours : $minutes';
  }

  Widget _chart(
    String title,
    List<double> lastWeek,
    List<double> thisWeek,
    AppState state,
  ) {
    final peak = [...lastWeek, ...thisWeek].fold<double>(0, max);
    final yMax = peak <= 0 ? 10.0 : peak * 1.25;
    final start = HostStatsCalc.weekStartPkt(DateTime.now().toUtc());
    String label(int offset) {
      final day = start.add(Duration(days: offset));
      return '${day.month.toString().padLeft(2, '0')}-'
          '${day.day.toString().padLeft(2, '0')}';
    }

    return WeekChart(
      title: title,
      lastWeek: lastWeek,
      thisWeek: thisWeek,
      labels: [label(0), label(2), label(4), label(6)],
      yLabels: [
        '0',
        state.formatNumber((yMax / 2).round()),
        state.formatNumber(yMax.round()),
      ],
      yMax: yMax,
      peakLast: state.formatNumber(lastWeek.fold<double>(0, max).round()),
      peakThis: state.formatNumber(thisWeek.fold<double>(0, max).round()),
    );
  }

  Widget _infoCol(
    String label,
    String value, {
    bool copy = false,
    TextAlign align = TextAlign.start,
  }) {
    return Column(
      crossAxisAlignment: align == TextAlign.end
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: AppTheme.body(
            12,
            weight: FontWeight.w700,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: align,
                style: AppTheme.body(15, weight: FontWeight.w800),
              ),
            ),
            if (copy) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: value));
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Agent ID copied')),
                  );
                },
                child: const Icon(Icons.copy, size: 16, color: AppTheme.violet),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _dataCard(
    String title,
    Color barColor,
    int firstCount,
    List<List<String>> rows,
  ) {
    Widget cell(List<String> r) {
      return Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 3),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
          decoration: BoxDecoration(
            color: AppTheme.card2,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                r[0],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  11.5,
                  weight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  r[1],
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: AppTheme.body(15, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ProCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: AppTheme.headerBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppTheme.radiusLg),
                topRight: Radius.circular(AppTheme.radiusLg),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  decoration: BoxDecoration(
                    color: barColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w800,
                      color: AppTheme.deepPurple,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(11, 12, 11, 14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: rows.sublist(0, firstCount).map(cell).toList(),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: rows.sublist(firstCount).map(cell).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
