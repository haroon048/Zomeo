import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/wallet/diamond_exchange_screen.dart';
import 'package:zomeo/views/wallet/withdraw_screen.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/models/withdrawal_request.dart';
import 'package:zomeo/services/diamond_exchange_service.dart';

void main() {
  test('diamond exchange exact tiers 2 diamond = 1 coin', () {
    expect(DiamondExchangeService.diamondsPerCoin, 2);
    expect(DiamondExchangeService.tiers, [
      1000,
      2000,
      5000,
      10000,
      20000,
      50000,
      100000,
      200000,
      500000,
      1000000,
    ]);
    expect(DiamondExchangeService.coinsFor(1000), 500);
    expect(DiamondExchangeService.coinsFor(20000), 10000);
    expect(DiamondExchangeService.coinsFor(1000000), 500000);
    expect(DiamondExchangeService.exchangeError(1000, 1000), isNull);
    expect(DiamondExchangeService.exchangeError(1000, 999), isNotNull);
    expect(DiamondExchangeService.exchangeError(1500, 999999), isNotNull);
  });

  test('withdraw rate 20000 diamonds = 1 dollar via coin seller', () {
    expect(WithdrawalRequest.diamondsPerDollar, 20000);
    const request = WithdrawalRequest(
      id: 'r1',
      uid: 'u1',
      nickname: 'Host',
      beansAmount: 40000,
      method: 'Easypaisa',
      accountLastDigits: '1234',
      accountTitle: 'Host Name',
      status: 'pending',
      coinSellerUid: 'seller1',
      coinSellerName: 'Seller',
      coinSellerZomeoId: '1001',
    );
    expect(request.usdValue, 2);
    expect(request.coinSellerUid, 'seller1');
    final parsed = WithdrawalRequest.fromMap('r1', {
      'uid': 'u1',
      'beansAmount': 20000,
      'coinSellerUid': 'seller1',
      'coinSellerName': 'Seller',
      'coinSellerZomeoId': 1001,
    });
    expect(parsed.usdValue, 1);
    expect(parsed.coinSellerZomeoId, '1001');
  });

  test('withdraw packages net coins after 5 percent owner fee', () {
    expect(DiamondExchangeService.withdrawPackages, [
      80000,
      100000,
      200000,
      400000,
      1000000,
      2000000,
    ]);
    expect(DiamondExchangeService.withdrawMinimum, 80000);
    expect(DiamondExchangeService.coinsForWithdraw(80000), 240000);
    expect(DiamondExchangeService.coinsForWithdraw(2000000), 6000000);
    expect(DiamondExchangeService.usdForWithdraw(80000), 4);
    expect(DiamondExchangeService.usdForWithdraw(100000), 5);
    expect(DiamondExchangeService.usdForWithdraw(200000), 10);
    expect(DiamondExchangeService.usdForWithdraw(400000), 20);
    expect(DiamondExchangeService.usdForWithdraw(1000000), 50);
    expect(DiamondExchangeService.usdForWithdraw(2000000), 100);
    expect(DiamondExchangeService.withdrawError(80000, 80000), isNull);
    expect(
      DiamondExchangeService.withdrawError(80000, 79999),
      contains('Insufficient diamond balance'),
    );
    expect(DiamondExchangeService.withdrawError(50000, 999999), isNotNull);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'withdrawal_coins'"));
    expect(rules, contains('[80000,100000,200000,400000,1000000,2000000]'));
    expect(DiamondExchangeService.feeDiamonds(80000), 4000);
    expect(DiamondExchangeService.netDiamonds(80000), 76000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(80000), 228000);
    expect(DiamondExchangeService.ownerFeeCoins(80000), 12000);
    expect(rules, contains("ng('feePercent',-1)==z43()"));
    expect(rules, contains("'ownerFeeCoins'"));
  });

  test('diamond exchange and coin seller withdraw wiring in rules', () {
    final rules = File('firestore.rules').readAsStringSync();
    final screen = File(
      'lib/views/wallet/diamond_exchange_screen.dart',
    ).readAsStringSync();
    final withdraw = File(
      'lib/views/wallet/withdraw_screen.dart',
    ).readAsStringSync();
    final panel = File(
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
    ).readAsStringSync();

    expect(screen, contains('2 Diamond = '));
    expect(screen, contains('Your Diamonds'));
    expect(screen, contains('WithdrawScreen'));
    expect(withdraw, contains('1 Dollar'));
    expect(withdraw, contains('20,000 Diamonds'));
    expect(withdraw, contains('FIRST PACKAGE'));
    expect(withdraw, contains('findCoinSellerById'));
    expect(withdraw, contains('Confirm Withdraw'));
    expect(withdraw, contains('Transaction History'));
    expect(panel, contains('Withdrawal Requests'));
    expect(panel, contains('coinSellerWithdrawalsStream'));

    expect(rules, contains("'diamond_exchange'"));
    expect(
      rules,
      contains(
        '[-1000,-2000,-5000,-10000,-20000,-50000,-100000,'
        '-200000,-500000,-1000000]',
      ),
    );
    expect(rules, contains("'coinSellerUid','coinSellerName'"));
    expect(
      rules,
      contains("'Coin Seller' in z113(nd().coinSellerUid).get('tags',[])"),
    );
    expect(rules, contains("'withdrawal_request'"));
  });

  testWidgets('diamond exchange and withdraw screens render', (tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: DiamondExchangeScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Diamond Exchange'), findsOneWidget);
    expect(find.text('Your Diamonds'), findsOneWidget);
    expect(find.text('1,000'), findsWidgets);
    expect(find.text('Exchange'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: WithdrawScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Withdraw Diamonds'), findsOneWidget);
    expect(find.text('FIRST PACKAGE'), findsOneWidget);
    expect(find.text('80,000'), findsOneWidget);
    expect(find.text('\$4'), findsOneWidget);
    expect(find.text('Withdraw'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('legacy string wallet amounts read as real balances', () {
    final wallet = WalletModel.fromMap('u1', {
      'coins': '12500',
      'beans': '80000',
      'totalGiftSent': '40000',
      'totalGiftReceived': '160000',
    });
    expect(wallet.coins, 12500);
    expect(wallet.beans, 80000);
    expect(wallet.totalGiftSent, 40000);
    expect(wallet.totalGiftReceived, 160000);
    // The exchange the screen offers must match the balance the
    // service will deduct from, never a false insufficient popup.
    expect(DiamondExchangeService.exchangeError(50000, wallet.beans), isNull);
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains(
        "ga(z122(lt())).type=='diamond_exchange'&&"
        "ga(z122(lt())).amountBeans in[-1000,",
      ),
    );
    expect(rules, contains("nd().coins==z22(od(),'coins',0)+ga(z122(lt()))"));
    expect(rules, contains("nd().beans==z22(od(),'beans',0)+ga(z122(lt()))"));
  });
  test('withdraw gross fee net adds back for every package', () {
    for (final diamonds in DiamondExchangeService.withdrawPackages) {
      final fee = DiamondExchangeService.feeDiamonds(diamonds);
      final net = DiamondExchangeService.netDiamonds(diamonds);
      expect(fee, diamonds * 5 ~/ 100);
      expect(net + fee, diamonds);
      // Seller net coins + Owner fee coins = gross diamonds x2.
      expect(
        DiamondExchangeService.sellerCoinsForWithdraw(diamonds) +
            DiamondExchangeService.ownerFeeCoins(diamonds),
        diamonds * 3,
      );
      expect(
        DiamondExchangeService.usdForWithdraw(diamonds),
        diamonds ~/ 20000,
      );
    }
    expect(DiamondExchangeService.withdrawError(80000, 79999), isNotNull);
    // Tag variants the search accepts must also pass the rules,
    // or a confirmed seller fails at Confirm Withdraw.
    final rules = File('firestore.rules').readAsStringSync();
    for (final tag in [
      'Coin Seller',
      'coin seller',
      'COIN SELLER',
      ' Coin Seller ',
      'Coin Seller VIP',
      'coin seller vip',
      'COIN SELLER VIP',
    ]) {
      expect(rules, contains("'$tag' in z113(nd().coinSellerUid)"));
    }
    final service = File(
      'lib/services/diamond_exchange_service.dart',
    ).readAsStringSync();
    // Increment, never read: a normal user cannot read the
    // Coin Seller portal or Owner commission wallet, so a read
    // here would permission-deny every withdrawal.
    expect(service, contains("'coins': FieldValue.increment(coins)"));
    expect(service, contains("'pendingCoins': FieldValue.increment(ownerFee)"));
    expect(service, isNot(contains('transaction.get(sellerWalletRef)')));
    expect(service, isNot(contains('transaction.get(ownerWalletRef)')));
  });
}
