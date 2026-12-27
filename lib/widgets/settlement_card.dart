import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/commission_plan.dart';
import '../providers/app_state.dart';
import '../services/error_text.dart';
import '../services/settlement_service.dart';
import '../theme/app_theme.dart';
import 'app_popup.dart';
import 'pro_widgets.dart';

/// Monthly settlement card. Owner/Global Manager can run it;
/// every role sees its own settlement history. Pending
/// diamonds become valid only when the month target completes;
/// until then they stay pending and cannot be claimed or
/// withdrawn.
class SettlementCard extends StatefulWidget {
  /// True in the Global Manager Panel / Owner tools: shows the
  /// run controls and every ID's settlement history.
  final bool canRun;

  const SettlementCard({super.key, this.canRun = false});

  @override
  State<SettlementCard> createState() => _SettlementCardState();
}

class _SettlementCardState extends State<SettlementCard> {
  final SettlementService _service = SettlementService();
  String _monthKey = SettlementService.recentMonthKeys().first;
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final uid = state.myProfile?.uid ?? state.authUid ?? '';
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Monthly Settlement', style: AppTheme.display(17)),
          const SizedBox(height: 4),
          Text(
            'Gift diamonds first stay pending. When the monthly '
            'target completes, settlement makes them valid for '
            'claim and withdraw. Target complete na ho to diamonds '
            'pending rehte hain, gayab nahi hote.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          if (widget.canRun) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _monthKey,
                    decoration: const InputDecoration(
                      labelText: 'Settlement month',
                      isDense: true,
                    ),
                    items: [
                      for (final month in SettlementService.recentMonthKeys())
                        DropdownMenuItem(value: month, child: Text(month)),
                    ],
                    onChanged: _running
                        ? null
                        : (value) => setState(
                            () => _monthKey = value ?? _monthKey,
                          ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _running ? null : () => _run(state),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.darkText,
                  ),
                  child: Text(
                    _running ? 'Running...' : 'Run Settlement',
                    style: AppTheme.body(13, weight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Running again is safe: already settled diamonds '
              'never move twice.',
              style: AppTheme.body(11.5, color: AppTheme.muted),
            ),
          ],
          const SizedBox(height: 12),
          Text('Settlement History', style: AppTheme.display(15)),
          const SizedBox(height: 6),
          StreamBuilder<List<SettlementRecord>>(
            stream: widget.canRun
                ? _service.allHistoryStream()
                : _service.historyStream(uid),
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(
                  'Settlement history could not load.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: CircularProgressIndicator(color: AppTheme.gold),
                );
              }
              final records = snap.data!;
              if (records.isEmpty) {
                return Text(
                  'No settlement yet. Monthly settlement ke baad '
                  'record yahan show hoga.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              return Column(
                children: [
                  for (final record in records.take(20))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            record.validated
                                ? Icons.check_circle
                                : Icons.hourglass_top,
                            size: 18,
                            color: record.validated
                                ? Colors.greenAccent
                                : AppTheme.gold2,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${record.monthKey} • '
                              '${CommissionPlan.labelForRole(record.role)}'
                              '${widget.canRun ? ' • ${record.uid}' : ''}\n'
                              '${record.validated ? 'Target complete — ${state.formatNumber(record.totalMoved)} diamonds valid' : 'Target pending — \$${record.earnedUsd.toStringAsFixed(2)} / \$${record.targetUsd}'}'
                              '${record.bonusEligibleUsd > 0 ? ' • Bonus eligible \$${record.bonusEligibleUsd}' : ''}',
                              style: AppTheme.body(12.5),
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

  Future<void> _run(AppState state) async {
    final profile = state.myProfile;
    if (profile == null) return;
    setState(() => _running = true);
    try {
      final summary = await _service.runSettlement(
        actor: profile,
        isGlobalManager: state.isGlobalManager,
        monthKey: _monthKey,
      );
      if (!mounted) return;
      AppPopup.success(
        context,
        summary.checked == 0
            ? 'No pending diamonds for $_monthKey settlement.'
            : 'Settlement $_monthKey complete: '
                  '${summary.validated} ID valid '
                  '(${state.formatNumber(summary.totalMoved)} diamonds), '
                  '${summary.pendingTarget} ID target pending.',
      );
    } catch (error) {
      if (!mounted) return;
      AppPopup.show(
        context,
        friendlyErrorText('Settlement could not run', error),
      );
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }
}
