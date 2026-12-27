import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/agency_data.dart';
import 'package:zomeo/models/salary_plan.dart';
import 'package:zomeo/widgets/salary_targets_card.dart';

void main() {
  test('final policy dollar rate and distribution are exact', () {
    expect(DollarMath.coinsPerDollar, 60000);
    expect(DollarMath.diamondsPerDollar, 20000);
    expect(DollarMath.usdFromCoins(60000), '\$1.00');
    expect(DollarMath.usdFromDiamonds(150000), '\$7.50');
    final d = DollarMath.distribute(60000);
    // Pool = 60000 x 35% = 21000 diamonds, split pool par.
    expect(d.hostDiamonds, 7350);
    expect(d.ownerCoins, 4200);
    expect(d.agencyCoins, 4200);
    expect(d.adminCoins, 1260);
    expect(d.superAdminCoins, 1050);
    expect(d.managerCoins, 840);
    expect(d.globalManagerCoins, 1050);
    expect(d.bdCoins, 1050);
    expect(d.total, 21000);
    expect(DollarMath.distribute(999).total, 349);
    // Gift credit and agency salary follow the same policy.
    expect(EconomyCatalog.beansForGift(60000), 7350);
    expect(AgencyMath.hostBeansIncome(60000), 7350);
    expect(AgencyMath.commissionEarnedBeans(60000), 4200);
    expect(AgencyMath.commissionPercent, 20);
    expect(AgencyMath.legacyCommissionEarnedBeans(40000), 6000);
  });

  test('salary target chart T1-T25 matches the poster', () {
    expect(SalaryTargets.chart.length, 25);
    expect(SalaryTargets.chart.first.id, 'T1');
    expect(SalaryTargets.chart.first.hostSalaryUsd, 2);
    expect(SalaryTargets.chart.first.agencySalaryUsd, closeTo(2 * 20 / 35, 0.0001));
    expect(SalaryTargets.chart[9].id, 'T10');
    expect(SalaryTargets.chart[9].hostSalaryUsd, 40);
    expect(SalaryTargets.chart.last.id, 'T25');
    expect(SalaryTargets.chart.last.hostSalaryUsd, 1500);
    expect(
      SalaryTargets.chart.last.agencySalaryUsd,
      closeTo(1500 * 20 / 35, 0.0001),
    );
    // 150,000 diamonds = $7.50 host salary: T3 reached, T4 next.
    expect(SalaryTargets.achieved(150000)?.id, 'T3');
    expect(SalaryTargets.next(150000)?.id, 'T4');
    expect(SalaryTargets.achieved(0), isNull);
    expect(SalaryTargets.next(30000000), isNull);
  });

  test('deposit reward sheet matches the poster', () {
    expect(DepositReward.sheet.length, 5);
    expect(DepositReward.sheet.first.totalCoins, 9450000);
    expect(DepositReward.sheet.first.vipReward, 'VIP6 • 30 days');
    expect(DepositReward.sheet.last.totalCoins, 94500000);
    expect(DepositReward.sheet.last.vipReward, 'VIP7 • Permanent');
    for (final r in DepositReward.sheet) {
      expect(r.baseCoins, r.depositUsd * 60000);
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

  test('rules distribute hierarchy commission, agency 20%', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules.contains("nd().beansEarned==z66(nd().totalCoins,'host')"),
      isTrue,
    );
    expect(rules.contains('z67(nd())'), isTrue);
    // Legacy agency cap stays 15% for pre-commission gifts only.
    expect(rules.contains('math.floor(b*15 / 100)'), isTrue);
    final service = File('lib/services/agency_service.dart').readAsStringSync();
    expect(service.contains('hostMonthGiftBeans'), isTrue);
    expect(service.contains('claimSalary'), isTrue);
  });
}
