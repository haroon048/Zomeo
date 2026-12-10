import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../models/host_stats.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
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
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Host Center'),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Text(
                      'Diamond Wallet Balance',
                      style: AppTheme.body(14, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.formatNumber(state.beans),
                      style: AppTheme.display(
                        36,
                      ).copyWith(color: AppTheme.linkBlue),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Gift coins convert to diamonds (beans) at 70%',
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 14),
              _liveCard(state),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _infoCol('Host name', state.me.name)),
                  Expanded(
                    child: _infoCol(
                      'Host Zomeo ID',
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
                  Expanded(child: _infoCol('Agency name', 'Not assigned')),
                  Expanded(
                    child: _infoCol(
                      'Agent\'s Zomeo ID',
                      '-',
                      align: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const AgencyScreen())),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.linkBlue,
                  side: const BorderSide(color: AppTheme.linkBlue),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Join another agency',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w700,
                    color: AppTheme.linkBlue,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        'Auto Message for New Users',
                        style: AppTheme.display(16),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Enable Auto Message',
                            style: AppTheme.body(
                              14,
                              weight: FontWeight.w700,
                              color: AppTheme.ok,
                            ),
                          ),
                        ),
                        Switch(
                          value: _autoMsg,
                          activeThumbColor: AppTheme.ok,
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
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 16,
                          decoration: BoxDecoration(
                            color: AppTheme.purple,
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
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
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
                                            weight: FontWeight.w700,
                                            color: AppTheme.gold,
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
                                  weight: FontWeight.w700,
                                  color: AppTheme.purple,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const Spacer(),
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
                              color: AppTheme.purple,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Auto Message Statistics:',
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '• Messages Sent: 0/30 (Daily limit)',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    Text(
                      '• Room Entrances: 0',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Settings & Restrictions:',
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '• Auto-send only when you\'re on mic position',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    Text(
                      '• Maximum 30 messages per day',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    Text(
                      '• Messages sent only to users registered ≤72 hours',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                    Text(
                      '• You cannot see sent messages in your chat history',
                      style: AppTheme.body(13, color: AppTheme.muted),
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
                ['Live time', HostStatsCalc.formatHms(state.todayLiveSeconds)],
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
                  ['Live time', HostStatsCalc.formatHms(state.weekLiveSeconds)],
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
              const SizedBox(height: 12),
              Text(
                'Billing period',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(height: 2),
              Text(
                _billingPeriod(),
                style: AppTheme.body(15, weight: FontWeight.w800),
              ),
              Text(
                '(UTC+5:00)',
                style: AppTheme.body(15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Text(
                'Update in',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(height: 2),
              Text(
                _updateIn(),
                style: AppTheme.body(15, weight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              const SizedBox(height: 14),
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
      );
    }
    if (state.hostStatus == 'pending') {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Host center'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(36),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.headset, size: 56, color: AppTheme.gold),
                const SizedBox(height: 12),
                Text('Application sent', style: AppTheme.display(16)),
                Text(
                  'We are reviewing your application. You will be notified when it is approved.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                const CircularProgressIndicator(color: AppTheme.gold),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Host center'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hosts earn beans from gifts in their rooms. Apply to unlock the host dashboard.',
              style: AppTheme.body(14, color: AppTheme.muted),
            ),
            const SizedBox(height: 16),
            Text('Full name', style: AppTheme.body(12, color: AppTheme.muted)),
            const SizedBox(height: 6),
            TextField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                hintText: 'As on your ID',
                errorText: _nameError,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Agency code (optional)',
              style: AppTheme.body(12, color: AppTheme.muted),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _codeCtrl,
              decoration: const InputDecoration(hintText: 'AGN-1234'),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: _terms,
                  activeColor: AppTheme.gold,
                  onChanged: (v) => setState(() => _terms = v ?? false),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'I confirm I am 18 or older and accept the host agreement.',
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                  ),
                ),
              ],
            ),
            if (_termsError != null)
              Text(_termsError!, style: AppTheme.body(12, color: AppTheme.err)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Submit application',
                onPressed: () {
                  setState(() {
                    _nameError = _nameCtrl.text.trim().length < 3
                        ? 'Enter your full name.'
                        : null;
                    _termsError = _terms ? null : 'Accept the host agreement.';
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
    );
  }

  Widget _liveCard(AppState state) {
    final live = state.isLiveSeated;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppTheme.headerGradient,
        borderRadius: BorderRadius.circular(16),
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
            children: [
              Expanded(
                child: _liveStat(
                  'This session',
                  HostStatsCalc.formatHms(state.liveSessionSeconds),
                ),
              ),
              Expanded(
                child: _liveStat(
                  'Today live time',
                  HostStatsCalc.formatHms(state.todayLiveSeconds),
                ),
              ),
              Expanded(
                child: _liveStat(
                  'Week live time',
                  HostStatsCalc.formatHms(state.weekLiveSeconds),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Live time counts while you are seated on a mic seat, even if muted.',
            style: AppTheme.body(12, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _liveStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(11, color: Colors.white70),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppTheme.display(18).copyWith(color: Colors.white),
          ),
        ),
      ],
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
          style: AppTheme.body(12, color: AppTheme.muted),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                value,
                overflow: TextOverflow.ellipsis,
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
                child: const Icon(
                  Icons.copy,
                  size: 16,
                  color: AppTheme.linkBlue,
                ),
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
        child: Column(
          children: [
            Text(
              r[0],
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(12, color: AppTheme.muted),
            ),
            const SizedBox(height: 2),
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
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: const BoxDecoration(
              color: AppTheme.headerBg,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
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
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w800,
                      color: AppTheme.linkBlue,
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
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              children: [
                Row(children: rows.sublist(0, firstCount).map(cell).toList()),
                const SizedBox(height: 12),
                Row(children: rows.sublist(firstCount).map(cell).toList()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
