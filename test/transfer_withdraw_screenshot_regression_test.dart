import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/commission_plan.dart';
import 'package:zomeo/services/coin_seller_service.dart';
import 'package:zomeo/services/diamond_exchange_service.dart';
import 'package:zomeo/services/error_text.dart';

void main() {
  test('screenshot transfer 100000 wallet to ID 1001 for 1000', () {
    expect(CoinSellerService.transferError(1000, 100000), isNull);

    final service = File(
      'lib/services/coin_seller_service.dart',
    ).readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();

    // Idempotency reads the sale before it exists. Rules must let a
    // signed-in seller read that missing document, otherwise every
    // non-Global Coin Seller transfer permission-denies at the read.
    expect(rules, contains('allow get:if z0()&&resource==null;'));
    // Legacy numeric IDs stored as float must mirror as text.
    expect(rules, contains("a.get(b,'')is float"));
    expect(service, contains("'uid': seller.uid"));
    expect(service, contains("'uid': buyer.uid"));
    // Access proof matches the app: role case/spacing variants and
    // Coin Seller tag case variants must not deny a valid seller.
    expect(rules, contains(r"matches('^global[ _]?manager$')"));
    expect(rules, contains("z19('COIN SELLER')"));
    // Receipt identity is bounded, not exact-stored compared.
    expect(rules, contains('nd().sellerName is string'));
    expect(rules, contains('function z22(a,b,c)'));
  });

  test('screenshot withdraw 2294948 diamonds 80000 package fee net', () {
    expect(DiamondExchangeService.withdrawError(80000, 2294948), isNull);
    expect(DiamondExchangeService.feeDiamonds(80000), 4000);
    expect(DiamondExchangeService.netDiamonds(80000), 76000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(80000), 228000);
    expect(DiamondExchangeService.ownerFeeCoins(80000), 12000);

    final service = File(
      'lib/services/diamond_exchange_service.dart',
    ).readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();

    // The withdrawal_hold ledger rule used to demand gross coins
    // (80,000 x 2) while the transaction writes net coins after
    // the Owner fee (76,000 x 2). That mismatch denied withdraw.
    expect(rules, isNot(contains('== -nd().amountBeans * 2')));
    expect(rules, contains("get('netDiamonds',0)*math.floor(z141() / 20000)"));
    // A normal user cannot read the Coin Seller / Owner wallets,
    // so withdraw must credit them with increments, not reads.
    expect(service, contains("'coins': FieldValue.increment(coins)"));
    expect(service, contains("'pendingCoins': FieldValue.increment(ownerFee)"));
    expect(service, isNot(contains('transaction.get(sellerWalletRef)')));
    expect(service, isNot(contains('transaction.get(ownerWalletRef)')));
    // Identity fields mirror stored types exactly like rules.
    expect(service, contains('_storedText(ownProfile.data(), \'nickname\')'));
    expect(service, contains('_storedId(sellerProfile.data(), \'zomeoId\')'));
    expect(rules, contains("'owner'"));
    expect(rules, contains("get('ownerUid','')"));
  });

  test('commission fee settings parse like rules', () {
    expect(
      CommissionSettings.fromMap({
        'withdrawFeePercent': 5.0,
      }).withdrawFeePercent,
      5,
    );
    expect(
      CommissionSettings.fromMap({
        'withdrawFeePercent': '7',
      }).withdrawFeePercent,
      7,
    );
    expect(
      CommissionSettings.fromMap({'withdrawFeePercent': 25}).withdrawFeePercent,
      CommissionPlan.defaultWithdrawFeePercent,
    );
    expect(
      CommissionSettings.fromMap({'ownerUid': ''}).effectiveOwnerUid,
      CommissionPlan.ownerPoolUid,
    );
  });

  test('permission quota and balance errors are distinct', () {
    final permission = friendlyErrorText(
      'Transfer failed',
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'Missing or insufficient permissions.',
      ),
    );
    expect(
      permission,
      'Transfer could not be completed. Please try again in a moment.',
    );
    expect(permission, isNot(contains('Firestore')));
    expect(permission, isNot(contains('rules')));
    expect(permission, isNot(contains('publish')));
    expect(permission, isNot(contains('screenshot')));

    final quota = friendlyErrorText(
      'Withdraw could not be completed',
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'resource-exhausted',
        message: 'Quota exceeded.',
      ),
    );
    expect(quota, contains('daily limit has been reached'));
    expect(quota, isNot(contains('permission')));

    final balance = friendlyErrorText(
      'Transfer failed',
      const CoinSellerException(
        'You have 100 coins in your Coin Seller wallet. '
        'This transfer needs 1000 coins.',
      ),
    );
    expect(balance, contains('You have 100 coins'));
    expect(balance, isNot(contains('CoinSellerException')));
  });
}
