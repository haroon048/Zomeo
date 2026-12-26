import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/agency_data.dart';
import 'package:zomeo/models/salary_plan.dart';
import 'package:zomeo/widgets/salary_targets_card.dart';

void main() {
  test('final policy dollar rate and distribution are exact', () {
    expect(DollarMath.coinsPerDollar, 40000);
    expect(DollarMath.diamondsPerDollar, 20000);
    expect(DollarMath.usdFromCoins(40000), '\$1.00');
    expect(DollarMath.usdFromDiamonds(150000), '\$7.50');
    final d = DollarMath.distribute(40000);
    expect(d.hostDiamonds, 20000);
    expect(d.ownerCoins, 7200);
    expect(d.agencyCoins, 4800);
    expect(d.adminCoins, 2400);
    expect(d.superAdminCoins, 2000);
    expect(d.managerCoins, 1600);
    expect(d.globalManagerCoins, 1200);
    expect(d.bdCoins, 800);
    expect(d.total, 40000);
    expect(DollarMath.distribute(999).total, 999);
    // Gift credit and agency salary follow the same policy.
    expect(EconomyCatalog.beansForGift(40000), 20000);
    expect(AgencyMath.hostBeansIncome(40000), 20000);
    expect(AgencyMath.commissionEarnedBeans(40000), 4800);
    expect(AgencyMath.commissionPercent, 12);
    expect(AgencyMath.legacyCommissionEarnedBeans(40000), 6000);
  });

  test('salary target chart T1-T25 matches the poster', () {
    expect(SalaryTargets.chart.length, 25);
    expect(SalaryTargets.chart.first.id, 'T1');
    expect(SalaryTargets.chart.first.hostSalaryUsd, 2);
    expect(SalaryTargets.chart.first.agencySalaryUsd, 0.48);
    expect(SalaryTargets.chart[9].id, 'T10');
    expect(SalaryTargets.chart[9].hostSalaryUsd, 40);
    expect(SalaryTargets.chart.last.id, 'T25');
    expect(SalaryTargets.chart.last.hostSalaryUsd, 1500);
    expect(SalaryTargets.chart.last.agencySalaryUsd, 360);
    expect(SalaryTargets.chart.last.totalSalaryUsd, 1860);
    // 150,000 diamonds = $7.50 host salary: T3 reached, T4 next.
    expect(SalaryTargets.achieved(150000)?.id, 'T3');
    expect(SalaryTargets.next(150000)?.id, 'T4');
    expect(SalaryTargets.achieved(0), isNull);
    expect(SalaryTargets.next(30000000), isNull);
  });

  test('deposit reward sheet matches the poster', () {
    expect(DepositReward.sheet.length, 5);
    expect(DepositReward.sheet.first.totalCoins, 6300000);
    expect(DepositReward.sheet.first.vipReward, 'VIP6 • 30 days');
    expect(DepositReward.sheet.last.totalCoins, 63000000);
    expect(DepositReward.sheet.last.vipReward, 'VIP7 • Permanent');
    for (final r in DepositReward.sheet) {
      expect(r.baseCoins, r.depositUsd * 40000);
    }
  });

  testWidgets('salary card shows dollars, distribution and chart', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SalaryTargetsCard(
              scope: SalaryTargets.hostScope,
              progressDiamonds: 150000,
              salaryDiamonds: 150000,
              formatNumber: (v) => '$v',
            ),
          ),
        ),
      ),
    );
    expect(find.text('Host Salary in Dollars'), findsOneWidget);
    expect(find.textContaining('Coin distribution (100%)'), findsOneWidget);
    expect(find.textContaining('Salary Target Chart T1–T25'), findsOneWidget);
    expect(find.textContaining('Target achieved: T3'), findsOneWidget);
    expect(find.textContaining('Next target T4'), findsOneWidget);
    expect(find.text('T25'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('rules distribute hierarchy commission, agency 12%', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules.contains(
        "nd().beansEarned == commissionAmount(nd().totalCoins, 'host')",
      ),
      isTrue,
    );
    expect(rules.contains('validGiftCommission(nd())'), isTrue);
    // Legacy agency cap stays 15% for pre-commission gifts only.
    expect(rules.contains('return math.floor(total * 15 / 100);'), isTrue);
    final service = File('lib/services/agency_service.dart').readAsStringSync();
    expect(service.contains('hostMonthGiftBeans'), isTrue);
    expect(service.contains('claimSalary'), isTrue);
  });
}
