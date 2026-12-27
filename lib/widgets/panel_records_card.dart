import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/commission_plan.dart';
import '../models/salary_plan.dart';
import '../providers/app_state.dart';
import '../services/coin_reseller_service.dart';
import '../services/coin_seller_service.dart';
import '../services/commission_service.dart';
import '../theme/app_theme.dart';
import 'pro_widgets.dart';

/// Panel record (client spec item 19), shared by every panel:
/// kitni sending/gifting hui, total kitna banta hai, diamonds
/// mein kitna hai, is month ka record aur history. Agency ke
/// hosts ki sending, BD ki agencies aur un ki sending, Admin
/// ki agencies ka record bhi yahin show hota hai. Room gift
/// ka percentage hisaab live CommissionSettings se aata hai.
class PanelRecordsCard extends StatelessWidget {
  /// host/agency/bd/admin/superadmin/manager/globalmanager/
  /// coinseller/reseller
  final String role;
  final String title;

  const PanelRecordsCard({super.key, required this.role, this.title = ''});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final uid = state.myProfile?.uid ?? state.authUid ?? '';
    if (uid.isEmpty) return const SizedBox.shrink();
    if (role == 'coinseller') return _sellerCard(state, uid);
    if (role == 'reseller') return _resellerCard(state, uid);
    final service = CommissionService();
    return StreamBuilder<CommissionSettings>(
      stream: service.settingsStream(),
      builder: (context, settingsSnap) {
        final settings = settingsSnap.data ?? const CommissionSettings();
        return StreamBuilder<List<CommissionEntry>>(
          stream: service.entriesStream(uid, limit: 1000),
          builder: (context, snap) {
            final entries = snap.data ?? const <CommissionEntry>[];
            return _commissionCard(state, service, uid, settings, entries);
          },
        );
      },
    );
  }

  String get _heading =>
      title.isNotEmpty ? title : '${CommissionPlan.labelForRole(role)} Record';

  Widget _shell(AppState state, List<Widget> children) {
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CoinIcon(size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _heading,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(17),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _row(AppState state, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTheme.body(13, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTheme.body(
                13,
                weight: FontWeight.w900,
                color: AppTheme.gold2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _commissionCard(
    AppState state,
    CommissionService service,
    String uid,
    CommissionSettings settings,
    List<CommissionEntry> entries,
  ) {
    final giftEntries = entries
        .where((e) => e.type == 'gift_commission')
        .toList();
    final sending = giftEntries.fold(0, (s, e) => s + e.giftCoins);
    final earned = entries
        .where((e) => e.isEarning)
        .fold(0, (s, e) => s + e.amountCoins);
    final month = service.currentMonthKey;
    final monthSending = giftEntries
        .where((e) => e.monthKey == month)
        .fold(0, (s, e) => s + e.giftCoins);
    final monthEarned = entries
        .where((e) => e.isEarning && e.monthKey == month)
        .fold(0, (s, e) => s + e.amountCoins);
    final percent = settings.percentFor(role);
    // Example hisaab settings se live: 10,000 sending par kitna.
    final example = CommissionPlan.amountsForSending(
      100000,
      settings.percents,
      poolPercent: settings.diamondPoolPercent,
    );
    return _shell(state, [
      if (role == 'host')
        _hostRows(state, service, uid, settings)
      else ...[
        _row(state, 'Total sending (gifting)', state.formatNumber(sending)),
        _row(
          state,
          'Total banta hai ($percent%)',
          '${state.formatNumber(earned)} diamonds '
              '(${DollarMath.usdFromDiamonds(earned)})',
        ),
        _row(state, 'This month sending', state.formatNumber(monthSending)),
        _row(
          state,
          'This month banta hai',
          '${state.formatNumber(monthEarned)} diamonds '
              '(${DollarMath.usdFromDiamonds(monthEarned)})',
        ),
        StreamBuilder<CommissionWallet?>(
          stream: service.walletStream(uid),
          builder: (context, snap) => Column(
            children: [
              _row(
                state,
                'Valid diamonds (claim ho sakte hain)',
                '${state.formatNumber(snap.data?.balanceCoins ?? 0)} diamonds',
              ),
              _row(
                state,
                'Pending diamonds (settlement ke baad valid)',
                '${state.formatNumber(snap.data?.pendingCoins ?? 0)} diamonds',
              ),
            ],
          ),
        ),
      ],
      const Divider(height: 18),
      Text(
        'Percentage hisaab (live settings): 100,000 sending = '
        '${state.formatNumber(CommissionPlan.diamondPoolFor(100000, settings.diamondPoolPercent))} '
        'diamonds pool, us par '
        'Host ${settings.percentFor('host')}% = '
        '${state.formatNumber(example['host'] ?? 0)} diamonds, '
        'Agency ${settings.percentFor('agency')}% = '
        '${state.formatNumber(example['agency'] ?? 0)}, '
        'Owner ${settings.percentFor('owner')}% = '
        '${state.formatNumber(example['owner'] ?? 0)}.',
        style: AppTheme.body(12, color: AppTheme.muted),
      ),
      if (role == 'agency' || role == 'bd' || role == 'admin') ...[
        const Divider(height: 18),
        _childrenRecords(state, service, uid, giftEntries),
      ],
      const Divider(height: 18),
      Text('History', style: AppTheme.body(14, weight: FontWeight.w900)),
      const SizedBox(height: 6),
      if (entries.isEmpty)
        Text(
          'No record yet. Sending par commission yahan '
          'automatically show hoga.',
          style: AppTheme.body(12.5, color: AppTheme.muted),
        )
      else
        for (final e in entries.take(10))
          _row(
            state,
            e.label.isEmpty
                ? '${CommissionPlan.labelForRole(e.role)} commission'
                : e.label,
            '${e.amountCoins >= 0 ? '+' : ''}'
            '${state.formatNumber(e.amountCoins)} diamonds',
          ),
    ]);
  }

  /// Host record: real gift transactions received.
  Widget _hostRows(
    AppState state,
    CommissionService service,
    String uid,
    CommissionSettings settings,
  ) {
    return StreamBuilder<List<HostGiftRecord>>(
      stream: service.hostGiftStream(uid),
      builder: (context, snap) {
        final gifts = snap.data ?? const <HostGiftRecord>[];
        final sending = gifts.fold(0, (s, g) => s + g.totalCoins);
        final diamonds = gifts.fold(0, (s, g) => s + g.beansEarned);
        final monthStart = DateTime.now().toUtc().add(const Duration(hours: 5));
        final monthGifts = gifts.where((g) {
          final d = g.createdAt?.toUtc().add(const Duration(hours: 5));
          return d != null &&
              d.year == monthStart.year &&
              d.month == monthStart.month;
        }).toList();
        return Column(
          children: [
            _row(state, 'Total sending received', state.formatNumber(sending)),
            _row(
              state,
              'Total banta hai (${settings.percentFor('host')}%)',
              '${state.formatNumber(diamonds)} diamonds '
                  '(${DollarMath.usdFromDiamonds(diamonds)})',
            ),
            _row(
              state,
              'This month sending',
              state.formatNumber(
                monthGifts.fold(0, (s, g) => s + g.totalCoins),
              ),
            ),
            _row(
              state,
              'This month diamonds',
              state.formatNumber(
                monthGifts.fold(0, (s, g) => s + g.beansEarned),
              ),
            ),
            if (gifts.isNotEmpty) ...[
              const Divider(height: 18),
              Text(
                'Recent gifts',
                style: AppTheme.body(14, weight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              for (final g in gifts.take(10))
                _row(
                  state,
                  '${g.giftName} — sending ${state.formatNumber(g.totalCoins)}',
                  '+${state.formatNumber(g.beansEarned)} diamonds',
                ),
            ],
          ],
        );
      },
    );
  }

  /// Agency: hosts ki sending. BD/Admin: agencies aur un ki
  /// sending (host -> agency mapping se, real entries se).
  Widget _childrenRecords(
    AppState state,
    CommissionService service,
    String uid,
    List<CommissionEntry> giftEntries,
  ) {
    final sendingByHost = <String, int>{};
    for (final e in giftEntries) {
      if (e.hostUid.isEmpty) continue;
      sendingByHost[e.hostUid] = (sendingByHost[e.hostUid] ?? 0) + e.giftCoins;
    }
    return FutureBuilder<Map<String, ({String name, String agencyUid})>>(
      future: service.hostAgencyMap(sendingByHost.keys.toList()),
      builder: (context, snap) {
        final map = snap.data ?? const {};
        if (role == 'agency') {
          final hosts = sendingByHost.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'My hosts ki sending',
                style: AppTheme.body(14, weight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              if (hosts.isEmpty)
                Text(
                  'Abhi kisi host ki sending record nahi hai.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                )
              else
                for (final h in hosts.take(20))
                  _row(
                    state,
                    map[h.key]?.name.isNotEmpty == true
                        ? map[h.key]!.name
                        : 'Host',
                    'sending ${state.formatNumber(h.value)}',
                  ),
            ],
          );
        }
        // BD / Admin: agencies grouped from host mapping, plus
        // direct children list so an agency with no sending yet
        // still shows in the record.
        final sendingByAgency = <String, int>{};
        sendingByHost.forEach((hostUid, sending) {
          final agencyUid = map[hostUid]?.agencyUid ?? '';
          if (agencyUid.isEmpty) return;
          sendingByAgency[agencyUid] =
              (sendingByAgency[agencyUid] ?? 0) + sending;
        });
        return StreamBuilder<List<({String uid, String name, String role})>>(
          stream: service.childrenStream(uid),
          builder: (context, childSnap) {
            final children = childSnap.data ?? const [];
            final agencyUids =
                <String>{
                  ...sendingByAgency.keys,
                  for (final c in children)
                    if (c.role == 'agency') c.uid,
                }.toList()..sort(
                  (a, b) => (sendingByAgency[b] ?? 0).compareTo(
                    sendingByAgency[a] ?? 0,
                  ),
                );
            final nameByUid = {for (final c in children) c.uid: c.name};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  role == 'bd'
                      ? 'Meri agencies aur un ki sending'
                      : 'Agencies record',
                  style: AppTheme.body(14, weight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                if (agencyUids.isEmpty)
                  Text(
                    'Abhi koi agency record nahi hai.',
                    style: AppTheme.body(12.5, color: AppTheme.muted),
                  )
                else
                  for (final agencyUid in agencyUids.take(20))
                    FutureBuilder<String>(
                      future: nameByUid[agencyUid]?.isNotEmpty == true
                          ? Future.value(nameByUid[agencyUid])
                          : service.userName(agencyUid),
                      builder: (context, nameSnap) => _row(
                        state,
                        nameSnap.data?.isNotEmpty == true
                            ? nameSnap.data!
                            : 'Agency',
                        'sending '
                        '${state.formatNumber(sendingByAgency[agencyUid] ?? 0)}',
                      ),
                    ),
                if (children.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Direct team: '
                    '${children.map((c) => '${c.name} (${CommissionPlan.labelForRole(c.role)})').join(', ')}',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  Widget _sellerCard(AppState state, String uid) {
    return StreamBuilder<List<CoinSellerSale>>(
      stream: CoinSellerService().salesStream(uid),
      builder: (context, snap) {
        final sales = snap.data ?? const <CoinSellerSale>[];
        final total = sales.fold(0, (s, e) => s + e.totalCoins);
        final commission = sales.fold(0, (s, e) => s + e.commissionCoins);
        return _shell(state, [
          _row(
            state,
            'Total sending (recharge/transfer)',
            state.formatNumber(total),
          ),
          _row(state, 'Total sales', state.formatNumber(sales.length)),
          _row(state, 'Pack commission coins', state.formatNumber(commission)),
          const Divider(height: 18),
          Text('History', style: AppTheme.body(14, weight: FontWeight.w900)),
          const SizedBox(height: 6),
          if (sales.isEmpty)
            Text(
              'No record yet.',
              style: AppTheme.body(12.5, color: AppTheme.muted),
            )
          else
            for (final sale in sales.take(10))
              _row(
                state,
                sale.buyerName.isEmpty ? 'Sale' : sale.buyerName,
                state.formatNumber(sale.totalCoins),
              ),
        ]);
      },
    );
  }

  Widget _resellerCard(AppState state, String uid) {
    return StreamBuilder<List<CoinResellerSale>>(
      stream: CoinResellerService().salesStream(uid),
      builder: (context, snap) {
        final sales = snap.data ?? const <CoinResellerSale>[];
        final total = sales.fold(0, (s, e) => s + e.totalCoins);
        return _shell(state, [
          _row(state, 'Total sending (transfer)', state.formatNumber(total)),
          _row(state, 'Total transfers', state.formatNumber(sales.length)),
          const Divider(height: 18),
          Text('History', style: AppTheme.body(14, weight: FontWeight.w900)),
          const SizedBox(height: 6),
          if (sales.isEmpty)
            Text(
              'No record yet.',
              style: AppTheme.body(12.5, color: AppTheme.muted),
            )
          else
            for (final sale in sales.take(10))
              _row(
                state,
                sale.buyerName.isEmpty ? 'Transfer' : sale.buyerName,
                state.formatNumber(sale.totalCoins),
              ),
        ]);
      },
    );
  }
}
