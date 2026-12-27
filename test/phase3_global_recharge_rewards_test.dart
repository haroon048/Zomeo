import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final service = File('lib/services/manager_service.dart').readAsStringSync();
  final panel = File(
    'lib/views/admin/manager_panel_screen.dart',
  ).readAsStringSync();
  final rules = File('firestore.rules').readAsStringSync();

  String body(String start, String end) {
    final a = service.indexOf(start);
    final b = service.indexOf(end, a);
    return service.substring(a, b);
  }

  test('recharge and reward cards are Global only, not Manager', () {
    expect(panel, contains('if (manager.isGlobalManager) _rechargeCard'));
    expect(panel, contains('if (manager.isGlobalManager) _rewardPackagesCard'));
    // Load Coin Seller Wallet button also hidden from a Manager.
    expect(panel, contains('if (manager.isGlobalManager) ...['));
    expect(
      body('rechargeCoinSellerPortal({', 'expForAssignedLevel'),
      contains("_requireGlobal(manager, 'send a Coin Seller recharge')"),
    );
    expect(
      body('sendRewardPackage({', 'grantFreeCoins'),
      contains("_requireGlobal(manager, 'send reward packages')"),
    );
    expect(
      body('loadCoinSellerWallet({', 'rechargeCoinsPerDollar'),
      contains("_requireGlobal(manager, 'load a Coin Seller wallet')"),
    );
  });

  test('reward send is idempotent and confirms DP name ID', () {
    final reward = body('sendRewardPackage({', 'grantFreeCoins');
    expect(reward, contains('idempotencyKey'));
    expect(reward, contains('existingReward'));
    expect(reward, contains('100000 + package.coins'));
    expect(panel, contains('_rewardKey'));
    // DP avatar row on the reward card.
    final card = panel.substring(panel.indexOf('_rewardPackagesCard'));
    expect(card, contains('CircleAvatar'));
    expect(card, contains('target.avatarUrl'));
  });

  test('load opens portal, separate wallet, ledger + notification', () {
    final load = body('loadCoinSellerWallet({', 'rechargeCoinsPerDollar');
    expect(load, contains("[...tags, 'Coin Seller']"));
    expect(load, contains("'coinSellerWallets'"));
    expect(load, contains("'manager_load'"));
    expect(load, contains("'coin_seller_load'"));
    expect(load, isNot(contains("collection('wallets')")));
    expect(rules, contains("'coin_seller_load'"));
    expect(rules, contains("ga(z78(nd().relatedId)).type=='manager_load'"));
    // Global can read a wallet ledger entry for the reward retry check.
    expect(rules, contains('match /walletLedger/{x}{\nallow get:if z26()'));
  });
}
