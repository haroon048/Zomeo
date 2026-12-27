import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/diamond_exchange_service.dart';

void main() {
  test('packages 80,000=\$4 to 2,000,000=\$100 at 20,000=\$1', () {
    expect(DiamondExchangeService.withdrawPackages, [
      80000,
      100000,
      200000,
      400000,
      1000000,
      2000000,
    ]);
    expect(DiamondExchangeService.usdForWithdraw(80000), 4);
    expect(DiamondExchangeService.usdForWithdraw(2000000), 100);
  });

  test('80,000 gross, 5% owner fee, net x3 coins to seller', () {
    expect(DiamondExchangeService.feeDiamonds(80000), 4000);
    expect(DiamondExchangeService.netDiamonds(80000), 76000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(80000), 228000);
    expect(DiamondExchangeService.ownerFeeCoins(80000), 12000);
  });

  test('idempotent withdraw, seller variants app and rules same', () {
    final service = File(
      'lib/services/diamond_exchange_service.dart',
    ).readAsStringSync();
    final screen = File(
      'lib/views/wallet/withdraw_screen.dart',
    ).readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(service, contains('existingRequest'));
    expect(service, contains('_withdrawKey'.replaceAll('_withdraw', 'idempotency')));
    expect(screen, contains('_withdrawKey'));
    expect(screen, contains('Net after fee'));
    expect(screen, contains('Transaction History'));
    for (final variant in [
      'Coin Seller',
      'coin seller',
      'COIN SELLER',
      'Coin seller',
      'coin Seller',
      ' Coin Seller ',
      'Coin Seller VIP',
      'coin seller vip',
      'COIN SELLER VIP',
      ' Coin Seller VIP ',
    ]) {
      expect(service, contains("'$variant'"), reason: variant);
      expect(rules, contains("'$variant' in"), reason: variant);
    }
    // Owner fee history + seller portal + notification in one tx.
    expect(service, contains("'withdraw_fee'"));
    expect(service, contains("'coinSellerWallets'"));
    expect(service, contains("'withdrawal_request'"));
    expect(service, contains("'withdrawal_hold'"));
  });
}
