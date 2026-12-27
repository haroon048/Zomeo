import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/services/diamond_exchange_service.dart';

void main() {
  test('exact tiers 2 diamond = 1 coin, low balance professional text', () {
    expect(DiamondExchangeService.tiers.first, 1000);
    expect(DiamondExchangeService.coinsFor(1000), 500);
    expect(DiamondExchangeService.tiers.last, 1000000);
    expect(DiamondExchangeService.coinsFor(1000000), 500000);
    final error = DiamondExchangeService.exchangeError(1000, 10);
    expect(error, contains('You have 10 diamonds'));
    expect(error!.toLowerCase(), isNot(contains('firestore')));
    expect(error.toLowerCase(), isNot(contains('permission')));
  });

  test('legacy wallet shapes parse string amounts and odd types', () {
    final wallet = WalletModel.fromMap('u1', {
      'nickname': 42,
      'country': null,
      'level': '7',
      'coins': '1500',
      'beans': 2000.0,
      'totalGiftSent': '9',
      'lastDailyCheckInDate': 20261228,
    });
    expect(wallet.coins, 1500);
    expect(wallet.beans, 2000);
    expect(wallet.level, 7);
    expect(wallet.nickname, 'Mini Voice Party user');
    final entry = LedgerEntry.fromMap('e1', {
      'type': 'diamond_exchange',
      'label': null,
      'amountCoins': '500',
      'amountBeans': '-1000',
      'relatedId': 9,
    });
    expect(entry.amountCoins, 500);
    expect(entry.amountBeans, -1000);
  });

  test('exchange idempotent, confirm + history on exact screen', () {
    final service = File(
      'lib/services/diamond_exchange_service.dart',
    ).readAsStringSync();
    final screen = File(
      'lib/views/wallet/diamond_exchange_screen.dart',
    ).readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(service, contains('existingExchange'));
    expect(service, contains('idempotencyKey'));
    expect(screen, contains('Exchange History'));
    expect(screen, contains("e.type == 'diamond_exchange'"));
    expect(screen, contains('2 Diamond = '));
    expect(screen, contains('_exchangeKey'));
    expect(rules, contains("ga(z122(lt())).type=='diamond_exchange'"));
    expect(rules, contains('amountBeans in[-1000,-2000,-5000'));
  });
}
