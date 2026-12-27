import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/coin_reseller_service.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  final manager = File('lib/services/manager_service.dart').readAsStringSync();
  final service = File(
    'lib/services/coin_reseller_service.dart',
  ).readAsStringSync();
  final panel = File(
    'lib/views/admin/manager_panel_screen.dart',
  ).readAsStringSync();
  final resellerPanel = File(
    'lib/views/coin_reseller/coin_reseller_panel_screen.dart',
  ).readAsStringSync();
  final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
  final state = File('lib/providers/app_state.dart').readAsStringSync();
  final chat = File('lib/views/messages/chat_screen.dart').readAsStringSync();
  final rules = File('firestore.rules').readAsStringSync();

  test('tag helpers and transfer limits', () {
    expect(CoinResellerService.hasCoinResellerTag(['Coin Reseller']), isTrue);
    expect(CoinResellerService.hasCoinResellerTag([' coin reseller ']), isTrue);
    expect(CoinResellerService.hasCoinResellerTag(['Coin Seller']), isFalse);
    expect(CoinResellerService.transferError(1000, 500), contains('Reseller'));
    expect(CoinResellerService.transferQuickAmounts, [1000, 5000, 10000]);
  });

  test('global panel gives/removes tag and loads separate wallet', () {
    expect(panel, contains('if (manager.isGlobalManager) _coinResellerCard'));
    expect(panel, contains("'Coin Reseller',"));
    expect(panel, contains('Give Coin Reseller Tag'));
    expect(panel, contains('Load Coin Reseller Wallet'));
    expect(manager, contains('setCoinResellerTag'));
    expect(manager, contains('loadCoinResellerWallet'));
    expect(
      manager,
      contains("_requireGlobal(manager, 'grant or remove the Coin Reseller tag')"),
    );
    expect(manager, contains("'coinResellerWallets'"));
    expect(manager, contains("'coin_reseller_load'"));
  });

  test('lower panel can never grant coin seller or reseller tag', () {
    expect(manager, contains("'coin seller',"));
    expect(manager, contains("'coin reseller',"));
    expect(
      rules,
      contains(
        "(z26()||(('Coin Reseller' in og('tags',[]))==('Coin Reseller' in ng('tags',[]))))",
      ),
    );
    expect(
      rules,
      contains(
        "(z26()||(('Coin Seller' in og('tags',[]))==('Coin Seller' in ng('tags',[]))))",
      ),
    );
    // Agency host flow can only add Host, not a money tag.
    expect(rules, contains("removeAll(og('tags',[])).hasOnly(['Host'])"));
  });

  test('panel in Me only with tag, wallet transfer recent sales', () {
    expect(state, contains('canSeeCoinResellerPanel'));
    expect(state, contains("hasRoleTag('coin reseller')"));
    expect(me, contains('if (state.canSeeCoinResellerPanel)'));
    expect(me, contains("'Coin Reseller Panel'"));
    expect(resellerPanel, contains('Coin Reseller Wallet'));
    expect(resellerPanel, contains('Recent Sales'));
    expect(resellerPanel, contains('Transfer Fee: FREE'));
    expect(resellerPanel, isNot(contains('state.coins')));
    expect(service, contains("'coinResellerSales'"));
    expect(service, contains('existingSale'));
    expect(service, contains('100000 + coins')); // fresh recipient
    expect(service, isNot(contains("collection('coinSellerWallets')")));
  });

  test('tag shows profile chat room, rules collections complete', () {
    final badges = File('lib/widgets/profile_badges.dart').readAsStringSync();
    expect(badges, contains("'coin reseller' => ("));
    expect(chat, contains("label: 'Coin Reseller'"));
    expect(rules, contains('match /coinResellerWallets/{u}'));
    expect(rules, contains('match /coinResellerWalletLedger/{x}'));
    expect(rules, contains('match /coinResellerSales/{ue}'));
    expect(rules, contains("'coin_reseller_transfer'"));
    expect(rules, contains("'coin_reseller_recharge'"));
    expect(rules, contains('function z137()'));
  });

  testWidgets('professional text tag renders readable', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: RoleTagPill(label: 'Coin Reseller', height: 24),
          ),
        ),
      ),
    );
    expect(find.text('Coin Reseller'), findsOneWidget);
  });
}
