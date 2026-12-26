import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/wallet/diamond_exchange_screen.dart';
import 'package:zomeo/views/wallet/withdraw_screen.dart';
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
    expect(DiamondExchangeService.coinsForWithdraw(80000), 160000);
    expect(DiamondExchangeService.coinsForWithdraw(2000000), 4000000);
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
    expect(
      rules,
      contains('[80000, 100000, 200000, 400000, 1000000, 2000000]'),
    );
    expect(DiamondExchangeService.feeDiamonds(80000), 4000);
    expect(DiamondExchangeService.netDiamonds(80000), 76000);
    expect(DiamondExchangeService.sellerCoinsForWithdraw(80000), 152000);
    expect(DiamondExchangeService.ownerFeeCoins(80000), 8000);
    expect(rules, contains('commissionFeePercent()'));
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
        '[-1000, -2000, -5000, -10000, -20000, -50000, '
        '-100000, -200000, -500000, -1000000]',
      ),
    );
    expect(rules, contains("'coinSellerUid', 'coinSellerName'"));
    expect(rules, contains("'Coin Seller' in profileData(nd().coinSellerUid)"));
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
}
