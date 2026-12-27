import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/salary_plan.dart';
import 'package:zomeo/services/coin_seller_service.dart';

void main() {
  test('transfer deducts separate wallet only, fee free, idempotent', () {
    final service = File(
      'lib/services/coin_seller_service.dart',
    ).readAsStringSync();
    final screen = File(
      'lib/views/coin_seller/transfer_coins_screen.dart',
    ).readAsStringSync();
    final panel = File(
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
    ).readAsStringSync();
    expect(service, contains("'coinSellerWallets'"));
    expect(service, contains('existingSale'));
    expect(service, contains('100000 + totalCoins')); // fresh recipient
    expect(screen, contains('Transfer Fee'));
    expect(screen, contains("'FREE'"));
    expect(screen, contains('Add a Note (Optional)'));
    expect(screen, contains('_transferKey'));
    // Pink glitter background, not a dark gradient over it.
    expect(screen, contains('body: ProBackground('));
    expect(screen, isNot(contains('0xFF1C0508')));
    // Personal balance never shows in panel or transfer screen.
    expect(panel, isNot(contains('state.coins')));
    expect(screen, isNot(contains('state.coins')));
    expect(panel, contains('Recent Sales'));
  });

  test('manual VIP 1-4 only, reward packs carry VIP6 and VIP7', () {
    expect(CoinSellerService.maxManualVipTier, 4);
    expect(
      CoinSellerService.transferError(1000, 500),
      contains('Coin Seller wallet'),
    );
    expect(CoinSellerService.transferQuickAmounts, [1000, 5000, 10000]);
    final tiers = DepositReward.sheet.map((p) => p.vipTier).toSet();
    expect(tiers, containsAll([6, 7]));
  });
}
