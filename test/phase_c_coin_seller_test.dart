import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/coin_seller_service.dart';

// Phase C issue 9 regression guards: separate seller wallet,
// intent-bound idempotency, legacy identity/type tolerance, and
// seller tag variants matching between app and rules.
void main() {
  final service = File(
    'lib/services/coin_seller_service.dart',
  ).readAsStringSync();
  final manager = File('lib/services/manager_service.dart').readAsStringSync();
  final transfer = File(
    'lib/views/coin_seller/transfer_coins_screen.dart',
  ).readAsStringSync();
  final panel = File(
    'lib/views/coin_seller/coin_seller_panel_screen.dart',
  ).readAsStringSync();
  final rules = File('firestore.rules').readAsStringSync();

  test('seller tag variants match app and rules', () {
    for (final tag in [
      'Coin Seller',
      'coin seller',
      'COIN SELLER',
      'Coin Seller VIP',
      ' coin seller vip ',
    ]) {
      expect(CoinSellerService.hasCoinSellerTag([tag]), isTrue, reason: tag);
    }
    expect(CoinSellerService.hasCoinSellerTag(['Host']), isFalse);
    for (final variant in [
      "'Coin Seller'",
      "'coin seller'",
      "'COIN SELLER'",
      "'Coin Seller VIP'",
      "'coin-seller-frame'",
    ]) {
      expect(rules, contains(variant), reason: variant);
    }
  });

  test('transfer key is bound to recipient amount and note', () {
    expect(transfer, contains("final intent = '\${recipient.uid}|\$_amount|\$note';"));
    expect(transfer, contains('if (_transferIntent != intent)'));
    expect(panel, contains('if (_saleIntent != intent)'));
    expect(panel, contains('if (_moveIntent != intent)'));
  });

  test('same key with different details never reports old sale', () {
    expect(service, contains('found.buyerUid != buyer.uid'));
    expect(service, contains('found.totalCoins != totalCoins'));
    expect(service, contains('already completed with different'));
  });

  test('move own coins and global load are idempotent', () {
    expect(service, contains('existingMove.exists'));
    expect(manager, contains('existingLoad.exists'));
    expect(manager, contains('existingRecharge.exists'));
  });

  test('legacy identity clips to sale and wallet rules caps', () {
    expect(service, contains("'sellerName': _clip(sellerName, 80)"));
    expect(service, contains("'buyerZomeoId': _clip(buyerZomeoId, 20)"));
    expect(service, contains("'nickname': _clip(buyerName, 80)"));
    expect(service, contains(".clamp(0, 100)"));
  });

  test('recipient search finds legacy numeric zomeoId', () {
    expect(manager, contains("where('zomeoId', isEqualTo: numericId)"));
  });

  test('seller wallet totals tolerate legacy string values in rules', () {
    expect(rules, contains("z22(od(),'totalLoaded',0)"));
    expect(rules, contains("z22(od(),'totalSold',0)"));
    expect(rules, isNot(contains("og('totalLoaded',0)")));
  });

  test('personal balance never shows in seller panel or transfer', () {
    expect(panel, isNot(contains('state.coins')));
    expect(transfer, isNot(contains('state.coins')));
    expect(panel, contains('sellerWallet.coins'));
    expect(transfer, contains('sellerWalletStream'));
  });

  test('insufficient and wrong ID errors are professional', () {
    expect(
      CoinSellerService.transferError(5000, 100),
      contains('Coin Seller wallet'),
    );
    expect(service, contains('This ID was not found. Check the ID'));
  });
}
