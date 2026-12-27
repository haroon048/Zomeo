import 'package:flutter/material.dart';

import '../models/commission_plan.dart';
import '../models/salary_plan.dart';
import '../services/commission_service.dart';
import '../theme/app_theme.dart';
import 'pro_widgets.dart';

/// Dollar salary, coin distribution and the T1-T25 Salary
/// Target Chart, shared by Host Center and Agency Center.
///
/// [progressDiamonds] is this month's real host diamonds
/// (host: own; agency: whole team). [salaryDiamonds] is the
/// viewer's own salary diamonds this month (host: same as
/// progress; agency: its commission share). Dollars are salary value at
/// 20,000 diamonds = $1; payout itself is not live yet.
class SalaryTargetsCard extends StatelessWidget {
  final String scope;
  final int progressDiamonds;
  final int salaryDiamonds;
  final String Function(int value) formatNumber;

  const SalaryTargetsCard({
    super.key,
    required this.scope,
    required this.progressDiamonds,
    required this.salaryDiamonds,
    required this.formatNumber,
  });

  bool get _isAgency => scope == SalaryTargets.agencyScope;

  @override
  Widget build(BuildContext context) {
    // Live Owner Commission Settings percentages, never a
    // hardcoded split: a settings change shows here at once.
    return StreamBuilder<CommissionSettings>(
      stream: CommissionService().settingsStream(),
      builder: (context, snap) =>
          _build(context, snap.data ?? const CommissionSettings()),
    );
  }

  Widget _build(BuildContext context, CommissionSettings settings) {
    final achieved = SalaryTargets.achieved(progressDiamonds);
    final next = SalaryTargets.next(progressDiamonds);
    final example = DollarMath.distribute(
      settings.coinsPerDollar,
      settings.percents,
      settings.diamondPoolPercent,
    );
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
                  _isAgency
                      ? 'Agency Salary in Dollars'
                      : 'Host Salary in Dollars',
                  style: AppTheme.display(18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Salary in Dollar • Sending in Diamond\n'
            '1 Dollar = ${formatNumber(settings.coinsPerDollar)} Coins • '
            'Diamond pool ${settings.diamondPoolPercent}% of sending\n'
            '${_isAgency ? 'Agency salary' : 'Your salary'} this month: '
            '${formatNumber(salaryDiamonds)} diamonds '
            '(${DollarMath.usdFromDiamonds(salaryDiamonds)}).',
            style: AppTheme.body(13, color: AppTheme.muted),
          ),
          const SizedBox(height: 12),
          Text('Coin distribution (100%)', style: AppTheme.display(15)),
          const SizedBox(height: 6),
          _row('Host', settings.percentFor('host'), example.hostDiamonds),
          _row('Owner', settings.percentFor('owner'), example.ownerCoins),
          _row('Agency', settings.percentFor('agency'), example.agencyCoins),
          _row('Admin', settings.percentFor('admin'), example.adminCoins),
          _row(
            'Super Admin',
            settings.percentFor('superadmin'),
            example.superAdminCoins,
          ),
          _row(
            'Manager',
            settings.percentFor('manager'),
            example.managerCoins,
          ),
          _row(
            'Global Manager',
            settings.percentFor('globalmanager'),
            example.globalManagerCoins,
          ),
          _row('BD', settings.percentFor('bd'), example.bdCoins),
          Text(
            'Example: ${formatNumber(settings.coinsPerDollar)} coins '
            '(\$1) sending gives the host '
            '${formatNumber(example.hostDiamonds)} diamonds automatically, '
            'the agency ${formatNumber(example.agencyCoins)} salary coins.',
            style: AppTheme.body(12.5, color: AppTheme.muted),
          ),
          const SizedBox(height: 14),
          Text('Salary Target Chart T1–T25', style: AppTheme.display(15)),
          const SizedBox(height: 4),
          Text(
            _isAgency
                ? 'Team diamonds this month: '
                      '${formatNumber(progressDiamonds)} '
                      '(${DollarMath.usdFromDiamonds(progressDiamonds)} host salary).'
                : 'Your diamonds this month: '
                      '${formatNumber(progressDiamonds)} '
                      '(${DollarMath.usdFromDiamonds(progressDiamonds)} salary).',
            style: AppTheme.body(12.5, color: AppTheme.muted),
          ),
          const SizedBox(height: 8),
          if (achieved != null)
            Text(
              'Target achieved: ${achieved.id} • '
              'Host ${DollarMath.formatUsd(achieved.hostSalaryUsd.toDouble())} • '
              'Agency ${DollarMath.formatUsd(achieved.agencySalaryUsd)} • '
              'Total ${DollarMath.formatUsd(achieved.totalSalaryUsd)}',
              style: AppTheme.body(
                13.5,
                weight: FontWeight.w800,
                color: AppTheme.gold,
              ),
            )
          else
            Text(
              'No target achieved yet this month.',
              style: AppTheme.body(13, weight: FontWeight.w700),
            ),
          if (next != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: next.progress(progressDiamonds),
                minHeight: 8,
                backgroundColor: AppTheme.line,
                valueColor: const AlwaysStoppedAnimation(AppTheme.gold),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Next target ${next.id}: '
              'Host ${DollarMath.formatUsd(next.hostSalaryUsd.toDouble())} • '
              'Agency ${DollarMath.formatUsd(next.agencySalaryUsd)} • '
              '${formatNumber(next.remainingDiamonds(progressDiamonds))} '
              'diamonds to go',
              style: AppTheme.body(12.5, color: AppTheme.muted),
            ),
          ],
          const SizedBox(height: 10),
          for (final tier in SalaryTargets.chart) _tierRow(tier, achieved),
        ],
      ),
    );
  }

  Widget _row(String label, int percent, int amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(13, weight: FontWeight.w700),
            ),
          ),
          Text(
            '$percent%',
            style: AppTheme.body(
              13,
              weight: FontWeight.w800,
              color: AppTheme.gold,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 96,
            child: Text(
              formatNumber(amount),
              maxLines: 1,
              textAlign: TextAlign.end,
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tierRow(SalaryTargetTier tier, SalaryTargetTier? achieved) {
    final done = tier.reached(progressDiamonds);
    final current = achieved?.id == tier.id;
    final style = AppTheme.body(
      12.5,
      weight: current ? FontWeight.w800 : FontWeight.w600,
      color: done ? AppTheme.gold : AppTheme.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(width: 42, child: Text(tier.id, style: style)),
          Expanded(
            child: Text(
              'Host ${DollarMath.formatUsd(tier.hostSalaryUsd.toDouble())}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          Expanded(
            child: Text(
              'Agency ${DollarMath.formatUsd(tier.agencySalaryUsd)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          Text(
            DollarMath.formatUsd(tier.totalSalaryUsd),
            maxLines: 1,
            style: style,
          ),
          if (done) ...[
            const SizedBox(width: 6),
            const Icon(Icons.check_circle, size: 15, color: AppTheme.gold),
          ],
        ],
      ),
    );
  }
}
