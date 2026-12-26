import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/agency_data.dart';
import 'package:zomeo/models/commission_plan.dart';
import 'package:zomeo/models/salary_plan.dart';
import 'package:zomeo/services/diamond_exchange_service.dart';

void main() {
  test('hierarchy commission split is exact 100 percent', () {
    expect(CommissionPlan.defaultPercents, {
      'host': 50,
      'owner': 18,
      'agency': 12,
      'admin': 6,
      'superadmin': 5,
      'manager': 4,
      'globalmanager': 3,
      'bd': 2,
    });
    expect(
      CommissionPlan.validatePercents(CommissionPlan.defaultPercents),
      isNull,
    );
    final amounts = CommissionPlan.amountsFor(
      40000,
      CommissionPlan.defaultPercents,
    );
    expect(amounts['host'], 20000);
    expect(amounts['owner'], 7200);
    expect(amounts['agency'], 4800);
    expect(amounts['admin'], 2400);
    expect(amounts['superadmin'], 2000);
    expect(amounts['manager'], 1600);
    expect(amounts['globalmanager'], 1200);
    expect(amounts['bd'], 800);
    expect(amounts.values.fold(0, (a, b) => a + b), 40000);
    // Rounding remainder goes to Owner, total stays exact.
    final odd = CommissionPlan.amountsFor(999, CommissionPlan.defaultPercents);
    expect(odd.values.fold(0, (a, b) => a + b), 999);
    // Invalid totals are blocked.
    expect(
      CommissionPlan.validatePercents({
        ...CommissionPlan.defaultPercents,
        'bd': 3,
      }),
      contains('exactly 100%'),
    );
  });

  test('monthly targets match client spec, bonus not invented', () {
    expect(CommissionPlan.monthlyTargetsUsd['host'], 200);
    expect(CommissionPlan.monthlyTargetsUsd['agency'], 1000);
    expect(CommissionPlan.monthlyTargetsUsd['admin'], 5000);
    expect(CommissionPlan.monthlyTargetsUsd['superadmin'], 20000);
    expect(CommissionPlan.monthlyTargetsUsd['manager'], 50000);
    expect(CommissionPlan.monthlyTargetsUsd['globalmanager'], 100000);
    const settings = CommissionSettings();
    for (final role in CommissionPlan.monthlyTargetsUsd.keys) {
      expect(settings.bonusFor(role), 0);
    }
    expect(settings.withdrawFeePercent, 5);
    expect(settings.effectiveOwnerUid, 'owner');
  });

  test('agency salary 12 percent new, legacy 15 preserved', () {
    expect(AgencyMath.commissionPercent, 12);
    expect(AgencyMath.commissionEarnedBeans(40000), 4800);
    expect(AgencyMath.legacyCommissionPercent, 15);
    expect(AgencyMath.legacyCommissionEarnedBeans(40000), 6000);
    // Salary chart agency column follows 12% of sending.
    expect(SalaryTargets.chart.first.agencySalaryUsd, 0.48);
    expect(SalaryTargets.chart.last.agencySalaryUsd, 360);
    expect(SalaryTargets.chart.last.totalSalaryUsd, 1860);
  });

  test('withdraw fee 5 percent owner example is exact', () {
    expect(DiamondExchangeService.feeDiamonds(80000), 4000);
    expect(DiamondExchangeService.netDiamonds(80000), 76000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(80000), 152000);
    expect(DiamondExchangeService.ownerFeeCoins(80000), 8000);
    expect(DiamondExchangeService.feeDiamonds(2000000), 100000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(2000000), 3800000);
  });

  test('gift split, parent links and settings are wired', () {
    final economy = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    expect(economy, contains('CommissionPlan.amountsFor'));
    expect(economy, contains('hierarchyParentUid'));
    expect(economy, contains('commissionFallbackRoles'));
    expect(economy, contains('commissionEntries'));
    expect(economy, contains('commissionWallets'));
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, contains('repairHierarchyLink'));
    expect(manager, contains("'hierarchyParentUid': manager.uid"));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /commissionSettings/{configId}'));
    expect(rules, contains('match /commissionWallets/{uid}'));
    expect(rules, contains('match /commissionEntries/{entryId}'));
    expect(rules, contains('validGiftCommission(nd())'));
    expect(rules, contains('validCommissionSettings(nd())'));
    expect(rules, contains('isOwnerActor()'));
    // Lower roles cannot change settings: only Owner/Global.
    expect(rules, contains("allow create, update: if configId == 'global'"));
  });
}
