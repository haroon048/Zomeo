import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/commission_plan.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/services/settlement_service.dart';

void main() {
  test('phase5 targets default client spec, editable, bonus 0', () {
    const settings = CommissionSettings();
    expect(settings.targetFor('host'), 200);
    expect(settings.targetFor('agency'), 1000);
    expect(settings.targetFor('admin'), 5000);
    expect(settings.targetFor('superadmin'), 20000);
    expect(settings.targetFor('manager'), 50000);
    expect(settings.targetFor('globalmanager'), 100000);
    // BD/Owner target policy mein nahi: no gate, pending trap nahi.
    expect(settings.targetFor('bd'), isNull);
    expect(settings.targetFor('owner'), isNull);
    for (final role in CommissionPlan.monthlyTargetsUsd.keys) {
      expect(settings.bonusFor(role), 0);
    }
    final edited = CommissionSettings.fromMap({
      'targetsUsd': {'host': 300, 'agency': 'bad'},
    });
    expect(edited.targetFor('host'), 300);
    expect(edited.targetFor('agency'), 1000);
    expect(edited.toMap()['targetsUsd'], containsPair('host', 300));
  });

  test('settlement target decision: complete valid, incomplete pending', () {
    // Host $200 = 4,000,000 diamonds at 20,000 = $1.
    expect(
      SettlementService.targetMet(earnedDiamonds: 4000000, targetUsd: 200),
      isTrue,
    );
    expect(
      SettlementService.targetMet(earnedDiamonds: 3999999, targetUsd: 200),
      isFalse,
    );
    expect(
      SettlementService.targetMet(earnedDiamonds: 0, targetUsd: null),
      isTrue,
    );
    expect(SettlementService.isMonthKey('2026-12'), isTrue);
    expect(SettlementService.isMonthKey('2026-13'), isFalse);
    expect(SettlementService.recentMonthKeys(DateTime.utc(2026, 12, 28)), [
      '2026-12',
      '2026-11',
      '2026-10',
    ]);
  });

  test('legacy balances stay valid, pending defaults 0 (migration safe)', () {
    final wallet = WalletModel.fromMap('u1', {'beans': 5000, 'coins': 10});
    expect(wallet.beans, 5000);
    expect(wallet.pendingBeans, 0);
    final commission = CommissionWallet.fromMap('u1', {
      'balanceCoins': 7000,
      'totalEarnedCoins': 7000,
    });
    expect(commission.balanceCoins, 7000);
    expect(commission.pendingCoins, 0);
  });

  test('gift/withdraw commission pending, claim/withdraw valid only', () {
    final economy = File('lib/services/economy_service.dart').readAsStringSync();
    expect(economy, contains("'pendingBeans':"));
    expect(economy, contains("'pendingCoins': FieldValue.increment(amount)"));
    expect(economy, contains("'balanceCoins': FieldValue.increment(0)"));
    final exchange = File(
      'lib/services/diamond_exchange_service.dart',
    ).readAsStringSync();
    expect(exchange, contains("'pendingCoins': FieldValue.increment(ownerFee)"));
    // Withdraw/exchange deduct valid beans only.
    expect(exchange, contains("final beans = _storedInt(wallet.data(), 'beans')"));
    final commission = File(
      'lib/services/commission_service.dart',
    ).readAsStringSync();
    expect(commission, contains('pending monthly settlement'));
    final settlement = File(
      'lib/services/settlement_service.dart',
    ).readAsStringSync();
    expect(settlement, contains('canManageSettings'));
    expect(settlement, contains("collection('settlements')"));
    expect(settlement, contains('runTransaction'));
    expect(settlement, contains('pending_target'));
  });

  test('rules: pending fields, settlement, targets enforce', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'pendingBeans'"));
    expect(rules, contains("'pendingCoins'"));
    expect(rules, contains('match /settlements/{st}{'));
    expect(rules, contains("'targetsUsd'"));
    expect(rules, contains("ga(z122(lt())).type=='settlement'"));
    expect(rules, contains("ga(z70(lt())).type=='settlement'"));
    // Raw rules wording UI mein kabhi nahi.
    for (final path in [
      'lib/widgets/settlement_card.dart',
      'lib/views/commission/commission_screen.dart',
    ]) {
      final source = File(path).readAsStringSync().toLowerCase();
      expect(source, isNot(contains('permission-denied')), reason: path);
      expect(source, isNot(contains('firestore')), reason: path);
    }
  });
}
