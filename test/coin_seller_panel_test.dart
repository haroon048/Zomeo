import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/salary_plan.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/services/coin_seller_service.dart';

UserProfile profile({
  List<String> tags = const [],
  String equippedFrameId = '',
}) {
  return UserProfile(
    uid: 'seller1',
    email: 'seller@example.com',
    nickname: 'Seller',
    gender: 'Male',
    country: 'PK',
    level: 1,
    bio: '',
    isAnonymous: false,
    tags: tags,
    equippedFrameId: equippedFrameId,
  );
}

void main() {
  test('coin seller access follows tag or equipped frame', () {
    expect(
      CoinSellerService.isCoinSellerProfile(profile(tags: ['Coin Seller'])),
      isTrue,
    );
    expect(
      CoinSellerService.isCoinSellerProfile(profile(tags: ['coin seller vip'])),
      isTrue,
    );
    expect(
      CoinSellerService.isCoinSellerProfile(
        profile(equippedFrameId: 'coin-seller-frame'),
      ),
      isTrue,
    );
    expect(CoinSellerService.isCoinSellerProfile(profile()), isFalse);
    expect(CoinSellerService.isCoinSellerProfile(null), isFalse);
  });

  test('recharge packs carry exact coins commission and VIP reward', () {
    final expected = <(int, int, int, int, int)>[
      (150, 6000000, 300000, 6, 30),
      (300, 12000000, 600000, 6, 90),
      (500, 20000000, 1000000, 7, 7),
      (1000, 40000000, 2000000, 7, 30),
      (1500, 60000000, 3000000, 7, 0),
    ];
    expect(DepositReward.sheet.length, expected.length);
    for (var i = 0; i < expected.length; i++) {
      final pack = DepositReward.sheet[i];
      final want = expected[i];
      expect(pack.depositUsd, want.$1);
      expect(pack.baseCoins, want.$2);
      expect(pack.commissionCoins, want.$3);
      expect(pack.totalCoins, want.$2 + want.$3);
      expect(pack.vipTier, want.$4);
      expect(pack.vipDays, want.$5);
    }
    // Custom dollar recharge: 1 Dollar = 40,000 Coins.
    expect(CoinSellerService.coinsForDollars(1), 40000);
    expect(CoinSellerService.coinsForDollars(25), 1000000);
  });

  test('coin seller manual VIP is capped at VIP 4', () {
    expect(CoinSellerService.maxManualVipTier, 4);
    expect(CoinSellerService.manualVipDays, 30);
  });

  test('panel is wired in Me and rules guard the sale', () {
    final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
    expect(me, contains('Coin Seller Panel'));
    expect(me, contains('canSeeCoinSellerPanel'));
    expect(me, contains('CoinSellerPanelScreen'));

    final screen = File(
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
    ).readAsStringSync();
    expect(screen, contains('Coins Recharge'));
    expect(screen, contains('VIP 1 to VIP 4'));
    expect(screen, contains('Recent Sales'));
    expect(screen, contains('assets/tags/coin-seller-tag.webp'));

    final service = File(
      'lib/services/coin_seller_service.dart',
    ).readAsStringSync();
    expect(service, contains("'coin_seller_sale'"));
    expect(service, contains("'coin_recharge'"));
    expect(service, contains('coinSellerSales'));

    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('function isCoinSeller()'));
    expect(rules, contains("hasProfileTag('Coin Seller')"));
    expect(rules, contains('match /coinSellerSales/{saleId}'));
    expect(rules, contains('validCoinSellerAmounts'));
    expect(rules, contains('data.baseCoins == data.depositUsd * 40000'));
    expect(rules, contains('data.vipTier >= 1 && data.vipTier <= 4'));
    expect(rules, contains("'coin_seller_recharge'"));
    // Separate Coin Seller wallet: sale deducts there, never the
    // personal wallet; manager load + own move-in are the only
    // ways the balance grows.
    expect(service, contains("collection('coinSellerWallets')"));
    expect(service, contains('sellerWalletStream'));
    expect(service, contains('moveOwnCoins'));
    expect(service, contains("collection('coinSellerWalletLedger')"));
    expect(rules, contains('match /coinSellerWallets/{uid}'));
    expect(rules, contains('match /coinSellerWalletLedger/{ledgerId}'));
    expect(rules, contains("'manager_load'"));
    expect(rules, contains("'own_move_in'"));
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, contains('loadCoinSellerWallet'));
    final panel = File(
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('Coin Seller wallet'));
    // Personal ID coins never show in the Coin Seller panel.
    expect(panel, isNot(contains('Personal wallet')));
    expect(panel, isNot(contains('personal balance')));
    // Legacy numeric zomeoId / non-int level must not deny a sale:
    // app mirrors the ID as text, rules compare type-safely.
    expect(service, contains('_storedId'));
    expect(rules, contains('storedIdText'));
    expect(rules, contains('storedText'));
    expect(panel, contains('Load Coin Seller Wallet'));
    expect(panel, contains('CoinIcon'));
    // Transfer to a fresh ID creates the recipient wallet in the
    // same transaction instead of failing.
    expect(service, contains('100000 + totalCoins'));
    // Other user's profile level badges: one stable wallet stream
    // object per uid (never a broadcast controller that dies on
    // its first permission error).
    final economy = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    expect(economy, isNot(contains('asBroadcastStream')));
    expect(economy, contains('_walletStreams.putIfAbsent'));
    // Pack amounts in rules match the app sheet exactly.
    for (final pack in DepositReward.sheet) {
      expect(rules, contains('data.depositUsd == ${pack.depositUsd}'));
      expect(rules, contains('data.baseCoins == ${pack.baseCoins}'));
      expect(
        rules,
        contains('data.commissionCoins == ${pack.commissionCoins}'),
      );
    }
  });

  test('transfer screen matches design and transfer is guarded', () {
    expect(CoinSellerService.transferQuickAmounts, [1000, 5000, 10000]);
    expect(CoinSellerService.maxNoteLength, 100);
    expect(CoinSellerService.transferError(0, 5000), isNotNull);
    expect(CoinSellerService.transferError(6000, 5000), contains('6000'));
    expect(CoinSellerService.transferError(5000, 5000), isNull);

    final screen = File(
      'lib/views/coin_seller/transfer_coins_screen.dart',
    ).readAsStringSync();
    for (final label in [
      'Transfer Coins',
      'Coin Seller Wallet Balance',
      'Available to Transfer',
      'Recipient',
      'Enter User ID',
      'Search',
      'Enter Coins Amount',
      'You will send',
      'Transfer Fee',
      'FREE',
      'Add a Note (Optional)',
      'Write a message...',
      'Total Deduction',
      'Confirm Transfer',
      'Secure & Instant Transfer',
    ]) {
      expect(screen, contains(label), reason: label);
    }
    final panel = File(
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('TransferCoinsScreen'));

    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'kind', 'note', 'createdAt'"));
    expect(rules, contains("in ['recharge', 'transfer', 'vip_grant']"));
    expect(rules, contains(".get('note', '').size() <= 100"));
  });
}
