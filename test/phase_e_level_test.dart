import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/manager_service.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/widgets/live_identity.dart';
import 'package:zomeo/widgets/profile_badges.dart';

WalletModel wallet({int sent = 0, int received = 0}) => WalletModel(
  uid: 'u1',
  nickname: 'Haroon',
  country: 'PK',
  coins: 0,
  beans: 0,
  totalGiftSent: sent,
  totalGiftReceived: received,
  level: 1,
  lastDailyCheckInDate: '',
);

void main() {
  test('assigned LV70 reads 70 from wallet totals everywhere', () {
    const config = AppConfig();
    final sent = ManagerService.expForAssignedLevel(
      config,
      receiving: false,
      level: 70,
    );
    final received = ManagerService.expForAssignedLevel(
      config,
      receiving: true,
      level: 70,
    );
    final state = AppState();
    final w = wallet(sent: sent, received: received);
    // Room chip/chat/popup, profile, Fans and rankings all call
    // these two helpers on the same wallet document.
    expect(state.senderLevelForWallet(w), 70);
    expect(state.receiverLevelForWallet(w), 70);
    expect(state.senderLevelForWallet(wallet()), 0);
    expect(state.receiverLevelForWallet(wallet()), 0);
    // Gift Exp on top of an assigned level keeps counting.
    final afterGift = wallet(sent: sent + 5000, received: received);
    expect(state.senderLevelForWallet(afterGift), 70);
    // Threshold boundary: one coin below LV1 is LV0, at LV1 is 1.
    final lv1 = config.levelThreshold(receiving: false, level: 1);
    expect(state.senderLevelForWallet(wallet(sent: lv1 - 1)), 0);
    expect(state.senderLevelForWallet(wallet(sent: lv1)), 1);
  });

  test('milestones are cumulative on both sides', () {
    expect(MilestoneLevelBadge.earnedMilestones(0), isEmpty);
    expect(MilestoneLevelBadge.earnedMilestones(30), [10, 20, 30]);
    expect(MilestoneLevelBadge.earnedMilestones(70), [
      10,
      20,
      30,
      40,
      50,
      60,
      70,
    ]);
  });

  testWidgets('loading wallet shows LV --, genuine zero shows LV 0', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: const Scaffold(
          body: ProfileTags(level: 70, charm: 70, levelsReady: false),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('LV --'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
    expect(find.byType(MilestoneLevelBadge), findsNothing);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: const Scaffold(body: ProfileTags(level: 0, charm: 0)),
      ),
    );
    await tester.pump();
    expect(find.text('LV 0'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });

  testWidgets('own level placeholder until wallet ready, then real', (
    tester,
  ) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            body: LiveWalletLevels(
              uid: '',
              builder: (context, sender, receiver, _) =>
                  Text('Lv ${sender ?? '--'}'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Lv --'), findsOneWidget);
    expect(state.ownWalletReady, isFalse);
  });

  test('no static level display remains on live surfaces', () {
    String read(String path) => File(path).readAsStringSync();
    expect(
      read('lib/views/rankings/family_ranking_screen.dart'),
      isNot(contains('Lv \${member.level}')),
    );
    expect(
      read('lib/views/family/family_screen.dart'),
      isNot(contains('Lv \${member.level}')),
    );
    expect(
      read('lib/views/settings/blocked_screen.dart'),
      isNot(contains('Lv \${blocked.level}')),
    );
    expect(
      read('lib/views/moments/moments_screen.dart'),
      isNot(contains('Lv \${moment.authorLevel}')),
    );
    for (final path in [
      'lib/views/rankings/family_ranking_screen.dart',
      'lib/views/family/family_screen.dart',
      'lib/views/settings/blocked_screen.dart',
      'lib/views/moments/moments_screen.dart',
      'lib/views/room/room_information_screen.dart',
      'lib/views/profile/follows_screen.dart',
      'lib/views/profile/user_profile_screen.dart',
    ]) {
      expect(read(path), contains('LiveWalletLevels'), reason: path);
    }
    final room = read('lib/views/room/room_screen.dart');
    expect(room, contains('levelsReady: ready'));
    expect(room, isNot(contains('senderLevelForWallet(snapshot.data)')));
    final state = read('lib/providers/app_state.dart');
    expect(state, contains('level: senderLevel'));
    expect(state, contains('level: senderLevelForWallet(value)'));
    expect(state, isNot(contains('profileLevel')));
    expect(
      read('lib/views/profile/me_screen.dart'),
      contains('state.ownWalletReady'),
    );
    expect(
      read('lib/views/room/gift_sheet.dart'),
      contains('Sending level loading'),
    );
  });
}
