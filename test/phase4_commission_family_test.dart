import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/commission_plan.dart';
import 'package:zomeo/services/phase2_service.dart';

void main() {
  test('phase4 defaults: screenshot percents, rate 60000, pool 35', () {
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
    const settings = CommissionSettings();
    expect(settings.coinsPerDollar, 60000);
    expect(settings.diamondPoolPercent, 35);
    expect(settings.coinsPerDiamond, 3);
    // Bonus amount invent nahi: default 0, client confirm flag.
    for (final role in CommissionPlan.monthlyTargetsUsd.keys) {
      expect(settings.bonusFor(role), 0);
    }
  });

  test('diamond pool: 100000 sending = 35000 diamonds, split pool par', () {
    expect(CommissionPlan.diamondPoolFor(100000, 35), 35000);
    final amounts = CommissionPlan.amountsForSending(
      100000,
      CommissionPlan.defaultPercents,
    );
    expect(amounts['host'], 12250);
    expect(amounts['owner'], 7000);
    expect(amounts['agency'], 7000);
    expect(amounts['admin'], 2100);
    expect(amounts['superadmin'], 1750);
    expect(amounts['manager'], 1400);
    expect(amounts['globalmanager'], 1750);
    expect(amounts['bd'], 1750);
    expect(amounts.values.fold(0, (a, b) => a + b), 35000);
    for (final gift in [1, 99, 999, 100000, 1314000]) {
      final a = CommissionPlan.amountsForSending(
        gift,
        CommissionPlan.defaultPercents,
      );
      expect(
        a.values.fold(0, (x, y) => x + y),
        CommissionPlan.diamondPoolFor(gift, 35),
      );
    }
  });

  test('settings rate/pool parse like rules, editable total 100', () {
    final s = CommissionSettings.fromMap({
      'coinsPerDollar': 50000,
      'diamondPoolPercent': 40,
      'percents': CommissionPlan.defaultPercents,
    });
    expect(s.coinsPerDollar, 50000);
    expect(s.diamondPoolPercent, 40);
    final bad = CommissionSettings.fromMap({
      'coinsPerDollar': '60000',
      'diamondPoolPercent': 0,
    });
    expect(bad.coinsPerDollar, 60000);
    expect(bad.diamondPoolPercent, 35);
    expect(
      CommissionPlan.validatePercents({
        ...CommissionPlan.defaultPercents,
        'host': 50,
      }),
      contains('exactly 100%'),
    );
  });

  test('gift chain, claim diamonds, withdraw upper, panels wired', () {
    final economy = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    expect(economy, contains('amountsForSending'));
    expect(economy, contains('diamondPoolPercent'));
    final commission = File(
      'lib/views/commission/commission_screen.dart',
    ).readAsStringSync();
    expect(commission, contains('Claim to My Diamonds'));
    expect(commission, contains('Coin rate (coins per 1 Dollar)'));
    expect(commission, isNot(contains('Claim to My Coins')));
    final withdraw = File(
      'lib/services/diamond_exchange_service.dart',
    ).readAsStringSync();
    expect(withdraw, contains('hierarchyParentUid'));
    expect(withdraw, contains('feeRole'));
    expect(withdraw, contains('coinsPerDiamond'));
    final giftSheet = File('lib/views/room/gift_sheet.dart').readAsStringSync();
    expect(giftSheet, contains('amountsForSending'));
    expect(giftSheet, contains('diamond pool'));
    for (final path in [
      'lib/views/host/host_center_screen.dart',
      'lib/views/agency/agency_screen.dart',
      'lib/views/admin/bd_center_screen.dart',
      'lib/views/admin/admin_panel_screen.dart',
      'lib/views/admin/super_admin_panel_screen.dart',
      'lib/views/admin/manager_role_panel_screen.dart',
      'lib/views/admin/manager_panel_screen.dart',
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
      'lib/views/coin_reseller/coin_reseller_panel_screen.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('PanelRecordsCard'),
        reason: path,
      );
    }
    final records = File(
      'lib/widgets/panel_records_card.dart',
    ).readAsStringSync();
    expect(records, contains('Total sending'));
    expect(records, contains('My hosts ki sending'));
    expect(records, contains('Meri agencies aur un ki sending'));
    expect(records, contains('Agencies record'));
  });

  test('family 200k, DP, duplicate name, disband wired', () {
    expect(Phase2Service.familyCreateCoins, 200000);
    expect(Phase2Service.familyNameError('ab'), isNotNull);
    expect(Phase2Service.familyNameError('Sweet Family'), isNotNull);
    expect(Phase2Service.familyNameError('Royal Family'), isNull);
    expect(Phase2Service.familyNameKey('  Royal   Family '), 'royal family');
    final service = File('lib/services/phase2_service.dart').readAsStringSync();
    expect(service, contains('createFamily'));
    expect(service, contains("'type': 'family_create'"));
    expect(service, contains('familyNames'));
    expect(service, contains('disbandFamily'));
    expect(service, contains('200,000 coins'));
    final screen = File(
      'lib/views/family/family_screen.dart',
    ).readAsStringSync();
    expect(screen, contains('Create Family — 200,000 coins'));
    expect(screen, contains('Change Family DP'));
    expect(screen, contains('Disband family'));
    final ranking = File(
      'lib/views/rankings/family_ranking_screen.dart',
    ).readAsStringSync();
    expect(ranking, contains('familiesStream'));
    expect(ranking, contains('_familyDp'));
    final moments = File(
      'lib/views/moments/moments_screen.dart',
    ).readAsStringSync();
    expect(moments, contains('familyAvatarUrl'));
  });

  test('rules mirror rate, pool, family create', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('function z141()'));
    expect(rules, contains('function z142()'));
    expect(rules, contains("a=='host'?35"));
    expect(rules, contains('math.floor(a*z142() / 100)'));
    expect(rules, contains('a.baseCoins==a.depositUsd*z141()'));
    expect(rules, contains('match /familyNames/{ug}'));
    expect(rules, contains("ga(z122(lt())).type=='family_create'"));
    expect(rules, contains('amountCoins==-200000'));
    // Rate hardcode 40000 recharge mein nahi bacha.
    expect(rules, isNot(contains('%40000')));
    expect(rules, isNot(contains('depositUsd*40000')));
  });
}
