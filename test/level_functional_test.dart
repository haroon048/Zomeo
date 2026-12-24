import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/providers/app_state.dart';

void main() {
  test('gift totals cross Sending and Receiving level thresholds', () {
    const config = AppConfig();
    expect(config.levelForCoins(receiving: false, coins: 29999), 0);
    expect(config.levelForCoins(receiving: false, coins: 30000), 1);
    expect(config.levelForCoins(receiving: true, coins: 49999), 0);
    expect(config.levelForCoins(receiving: true, coins: 50000), 1);
  });

  test('wallet copyWith moves gift totals without losing balance', () {
    const wallet = WalletModel(
      uid: 'u1',
      nickname: 'Haroon',
      country: 'PK',
      level: 1,
      coins: 70000,
      beans: 10,
      totalGiftSent: 0,
      totalGiftReceived: 0,
      lastDailyCheckInDate: '',
    );
    final moved = wallet.copyWith(
      totalGiftSent: wallet.totalGiftSent + 30000,
      totalGiftReceived: wallet.totalGiftReceived + 50000,
    );
    expect(moved.coins, 70000);
    expect(moved.totalGiftSent, 30000);
    expect(moved.totalGiftReceived, 50000);
  });

  test('pending gift Exp survives stale wallet snapshot, never doubles', () {
    // Gift of 30,000 sent from 0: stale snapshot (0) keeps full Exp,
    // committed snapshot (30,000) adds nothing extra.
    expect(
      AppState.pendingGiftContribution(base: 0, amount: 30000, walletTotal: 0),
      30000,
    );
    expect(
      AppState.pendingGiftContribution(
        base: 0,
        amount: 30000,
        walletTotal: 30000,
      ),
      0,
    );
    expect(
      AppState.pendingGiftContribution(
        base: 12000,
        amount: 500,
        walletTotal: 12000,
      ),
      500,
    );
    const config = AppConfig();
    expect(
      config.levelForCoins(
        receiving: false,
        coins:
            0 +
            AppState.pendingGiftContribution(
              base: 0,
              amount: 30000,
              walletTotal: 0,
            ),
      ),
      1,
    );
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('effectiveTotalGiftSent'));
    expect(state, contains('_pruneReflectedGiftTotals'));
    final sheet = File('lib/views/room/gift_sheet.dart').readAsStringSync();
    expect(sheet, contains('state.effectiveTotalGiftSent'));
  });

  test('room and follows tags read live wallet levels, not static level', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    final follows = File(
      'lib/views/profile/follows_screen.dart',
    ).readAsStringSync();
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(room, contains('_liveProfileTags'));
    expect(room, contains('state.senderLevelForWallet(snapshot.data)'));
    expect(room, contains('state.receiverLevelForWallet(snapshot.data)'));
    expect(room, isNot(contains('charm: isSelfMsg ? state.receiverLevel : 0')));
    expect(follows, contains('state.senderLevelForWallet'));
    expect(follows, isNot(contains('LevelPill(level: profile?.level')));
    expect(state, contains('_optimisticGiftTotals'));
  });
}
