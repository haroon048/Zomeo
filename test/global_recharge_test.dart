import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/manager_service.dart';

void main() {
  final service = File('lib/services/manager_service.dart').readAsStringSync();
  final panel = File(
    'lib/views/admin/manager_panel_screen.dart',
  ).readAsStringSync();
  final rules = File('firestore.rules').readAsStringSync();

  String methodBody() {
    final start = service.indexOf('rechargeCoinSellerPortal({');
    final end = service.indexOf('expForAssignedLevel', start);
    return service.substring(start, end);
  }

  test('recharge rate is exact policy 1 Dollar = 60,000 Coins', () {
    expect(ManagerService.rechargeCoinsPerDollar, 60000);
    expect(ManagerService.rechargeCoinsForDollars(1), 60000);
    expect(ManagerService.rechargeCoinsForDollars(150), 9000000);
    expect(ManagerService.rechargeCoinsForDollars(1000), 60000000);
    expect(
      ManagerService.rechargeCoinsForDollars(ManagerService.rechargeMaxDollars),
      99960000,
    );
    expect(ManagerService.rechargeQuickDollars, contains(150));
  });

  test('send opens portal and credits separate seller wallet only', () {
    final body = methodBody();
    expect(body, contains("_requireGlobal(manager, 'send a Coin Seller"));
    expect(body, contains("'coinSellerWallets'"));
    expect(body, contains("'coinSellerWalletLedger'"));
    expect(body, contains("'manager_recharge'"));
    expect(body, contains("[...tags, 'Coin Seller']"));
    expect(body, contains("'coin_seller_recharge'"));
    // Personal wallet is never written by this flow.
    expect(body, isNot(contains("collection('wallets')")));
    // Already a Coin Seller: portal stays, only coins are added.
    expect(body, contains("lower.contains('coin seller vip')"));
    expect(body, contains('if (portalOpened)'));
  });

  test('rules enforce global-only exact-rate recharge', () {
    expect(rules, contains("nd().type=='manager_recharge'"));
    expect(rules, contains('nd().amountCoins%z141()==0'));
    expect(rules, contains("'coin_seller_recharge'"));
    // Minified rules: the manager_recharge ledger branch itself
    // requires the Global Manager check (z26) and exact rate.
    expect(
      rules,
      contains(
        "(nd().type=='manager_recharge'&&z26()&&"
        'x==nd().relatedId&&nd().amountCoins%z141()==0',
      ),
    );
  });

  test('panel card is global-only with dollar select and preview', () {
    expect(
      panel,
      contains('if (manager.isGlobalManager) _rechargeCard(manager)'),
    );
    expect(panel, contains('Recharge / Send — Coin Seller Portal'));
    expect(panel, contains('rechargeQuickDollars'));
    expect(panel, contains('Or type custom dollars'));
    expect(panel, contains('const CoinIcon(size: 26)'));
    expect(panel, contains('Send Recharge'));
    expect(panel, contains('No payment is'));
  });
}
