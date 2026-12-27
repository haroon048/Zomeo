import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/agency_data.dart';
import 'package:zomeo/models/commission_plan.dart';
import 'package:zomeo/models/salary_plan.dart';
import 'package:zomeo/services/commission_service.dart';
import 'package:zomeo/services/diamond_exchange_service.dart';

void main() {
  test('hierarchy commission split is exact 100 percent', () {
    // Latest Owner Commission Settings screenshot defaults.
    expect(CommissionPlan.defaultPercents, {
      'host': 35,
      'owner': 20,
      'agency': 20,
      'admin': 6,
      'superadmin': 5,
      'manager': 4,
      'globalmanager': 5,
      'bd': 5,
    });
    expect(
      CommissionPlan.validatePercents(CommissionPlan.defaultPercents),
      isNull,
    );
    final amounts = CommissionPlan.amountsFor(
      40000,
      CommissionPlan.defaultPercents,
    );
    expect(amounts['host'], 14000);
    expect(amounts['owner'], 8000);
    expect(amounts['agency'], 8000);
    expect(amounts['admin'], 2400);
    expect(amounts['superadmin'], 2000);
    expect(amounts['manager'], 1600);
    expect(amounts['globalmanager'], 2000);
    expect(amounts['bd'], 2000);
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

  test('agency salary 20 percent new, legacy 15 preserved', () {
    expect(AgencyMath.commissionPercent, 20);
    expect(AgencyMath.commissionEarnedBeans(100000), 7000);
    expect(AgencyMath.legacyCommissionPercent, 15);
    expect(AgencyMath.legacyCommissionEarnedBeans(40000), 6000);
    // Salary chart agency column follows 20/35 ratio.
    expect(
      SalaryTargets.chart.first.agencySalaryUsd,
      closeTo(2 * 20 / 35, 0.0001),
    );
    expect(
      SalaryTargets.chart.last.agencySalaryUsd,
      closeTo(1500 * 20 / 35, 0.0001),
    );
  });

  test('withdraw fee 5 percent owner example is exact', () {
    expect(DiamondExchangeService.feeDiamonds(80000), 4000);
    expect(DiamondExchangeService.netDiamonds(80000), 76000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(80000), 228000);
    expect(DiamondExchangeService.ownerFeeCoins(80000), 12000);
    expect(DiamondExchangeService.feeDiamonds(2000000), 100000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(2000000), 5700000);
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
    expect(rules, contains('match /commissionSettings/{uw}'));
    expect(rules, contains('match /commissionWallets/{u}'));
    expect(rules, contains('match /commissionEntries/{um}'));
    expect(rules, contains('z67(nd())'));
    expect(rules, contains('z48(nd())'));
    expect(rules, contains('function z38()'));
    // Lower roles cannot change settings: only Owner/Global.
    expect(rules, contains("allow create,update:if uw=='global'&&z38()"));
  });

  test('gift chain mirrors rules and reads nothing unreadable', () {
    final economy = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    // A normal sender cannot read other users' admin role docs
    // or commission wallets; reading either denied the gift.
    expect(economy, isNot(contains("collection('adminUsers')")));
    expect(economy, contains("'pendingCoins': FieldValue.increment(amount)"));
    expect(economy, contains("tags.contains('Global Manager')"));
    final rules = File('firestore.rules').readAsStringSync();
    // Rules classify by exact tag and walk the same parents.
    expect(rules, contains("function z51(a){let b=z50(a);"));
    expect(rules, isNot(contains('function z49(')));
    expect(rules, contains("get('hierarchyParentUid','')"));
    // Stale agency link falls back to Owner, never denies gift.
    expect(
      rules,
      contains(
        "exists(/databases/\$(v)/documents/users/"
        "\$(z113(c).get('hostAgencyId','')))",
      ),
    );
    // Split totals the gift for every size, host beans included.
    for (final gift in [1, 7, 99, 100, 999, 40000, 1314000]) {
      final amounts = CommissionPlan.amountsFor(
        gift,
        CommissionPlan.defaultPercents,
      );
      expect(amounts.values.fold(0, (a, b) => a + b), gift);
      expect(amounts['host'], gift * 35 ~/ 100);
    }
  });

  test('settings percents and owner uid parse like rules', () {
    final settings = CommissionSettings.fromMap({
      'percents': {'host': '40', 'owner': 28.0, 'agency': 12},
      'ownerUid': 'x1',
    });
    // Non-integer stored percents fall back to defaults in
    // rules, so the app must not use them either.
    expect(settings.percentFor('host'), 35);
    expect(settings.percentFor('owner'), 20);
    expect(settings.percentFor('agency'), 12);
    expect(settings.effectiveOwnerUid, 'owner');
  });

  test('agency target dollars use diamond rate', () {
    final entries = [
      const CommissionEntry(
        id: 'e1',
        uid: 'a1',
        role: 'agency',
        type: 'gift_commission',
        amountCoins: 20000,
        monthKey: '2026-12',
      ),
    ];
    expect(
      CommissionService.monthUsdFromEntries(entries, '2026-12', asBeans: true),
      1,
    );
    expect(
      CommissionService.monthUsdFromEntries(entries, '2026-12'),
      closeTo(1 / 3, 0.0001),
    );
    expect(
      CommissionService.monthUsdFromEntries(entries, '2026-11', asBeans: true),
      0,
    );
  });

  test('legacy agency claim fails closed, never double counts', () {
    final agency = File('lib/services/agency_service.dart').readAsStringSync();
    expect(agency, contains('entriesTruncated'));
    expect(agency, contains('Salary could not be checked'));
    expect(agency, isNot(contains('catch (_) {}')));
  });
}
