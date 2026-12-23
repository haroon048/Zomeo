import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/providers/app_state.dart';

WalletModel walletWith(int coins) => WalletModel(
  uid: 'me',
  nickname: 'Me',
  country: 'PK',
  level: 1,
  coins: coins,
  beans: 0,
  totalGiftSent: 0,
  totalGiftReceived: 0,
  lastDailyCheckInDate: '',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('combo counts taps, total, fly and x10 milestone', (
    tester,
  ) async {
    final state = AppState();
    final gift = EconomyCatalog.gifts.first;
    state.wallet = walletWith(gift.price * 30);
    state.startGiftCombo([(uid: 'u1', name: 'One')], gift: gift, quantity: 1);
    expect(state.giftComboActive, isTrue);
    expect(state.giftComboCount, 1);
    expect(state.giftComboTotalCoins, gift.price);
    expect(state.giftComboFlies, hasLength(1));

    for (var i = 0; i < 9; i++) {
      expect(state.tapGiftCombo(), isNull);
    }
    expect(state.giftComboCount, 10);
    expect(state.giftComboTotalCoins, gift.price * 10);
    expect(state.giftComboMilestone, 10);
    expect(state.giftComboFlies.length, greaterThan(1));

    state.endGiftCombo();
    expect(state.giftComboActive, isFalse);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('combo stops with clear message when coins run out', (
    tester,
  ) async {
    final state = AppState();
    final gift = EconomyCatalog.gifts.first;
    // Exactly the first send: the next tap has nothing left once
    // the in-flight reservation is counted.
    state.wallet = walletWith(gift.price);
    state.startGiftCombo([(uid: 'u1', name: 'One')], gift: gift, quantity: 1);
    final error = state.tapGiftCombo();
    expect(error, contains('Not enough coins'));
    expect(state.giftComboActive, isFalse);
    await tester.pump(const Duration(seconds: 7));
  });
}
