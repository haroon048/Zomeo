import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/services/manager_service.dart';

void main() {
  test('assigned level Exp lands exactly on that level, 0 clears it', () {
    const config = AppConfig();
    for (final receiving in [false, true]) {
      expect(
        ManagerService.expForAssignedLevel(
          config,
          receiving: receiving,
          level: 0,
        ),
        0,
      );
      for (final level in [1, 10, 25, 50, 70]) {
        final exp = ManagerService.expForAssignedLevel(
          config,
          receiving: receiving,
          level: level,
        );
        expect(
          config.levelForCoins(receiving: receiving, coins: exp),
          level,
          reason: 'receiving=$receiving level=$level',
        );
      }
    }
    // Client thresholds: Sending LV1 = 30,000, Receiving LV1 = 50,000.
    expect(
      ManagerService.expForAssignedLevel(config, receiving: false, level: 1),
      30000,
    );
    expect(
      ManagerService.expForAssignedLevel(config, receiving: true, level: 1),
      50000,
    );
  });

  test('panel shows all levels and rules allow only Global Manager', () {
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('Assign Level to ID'));
    expect(panel, contains('for (var level = 0; level <= AppConfig.maxLevel'));
    expect(panel, contains('assignLevels'));

    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'manager_level'"));
    // Minified rules: Global-only wallet total update + ledger.
    expect(
      rules,
      contains(
        "allow update:if z26()&&ak().hasOnly(['totalGiftSent',"
        "'totalGiftReceived','lastTransactionId','updatedAt'])",
      ),
    );
    expect(rules, contains("nd().type=='manager_level'&&z26()"));
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains("_requireGlobal(manager, 'assign levels')"));
  });

  test('every level surface reads the live wallet, not static level', () {
    String read(String path) => File(path).readAsStringSync();
    final roomInfo = read('lib/views/room/room_information_screen.dart');
    final rankings = read('lib/views/rankings/rankings_screen.dart');
    final panel = read('lib/views/admin/manager_panel_screen.dart');
    final profile = read('lib/views/profile/user_profile_screen.dart');
    final follows = read('lib/views/profile/follows_screen.dart');
    final room = read('lib/views/room/room_screen.dart');
    // Assigned Exp lives in the wallet; static profile/member/
    // wallet.level fields never change on assign, so no surface
    // may display them as the level.
    expect(roomInfo, contains('senderLevelForWallet(snapshot.data)'));
    expect(roomInfo, isNot(contains('Lv\${m.level}')));
    expect(roomInfo, isNot(contains('Lv\${room.hostLevel}')));
    expect(rankings, contains('senderLevelForWallet(wallet)'));
    expect(rankings, contains('receiverLevelForWallet(wallet)'));
    expect(rankings, isNot(contains('Lv \${wallet.level}')));
    expect(panel, isNot(contains('Lv\${_target!.level}')));
    // Panel selection clears after apply/failure so a preview
    // never looks applied when the write did not land.
    expect(panel, contains('_assignSendingLevel = null'));
    expect(panel, contains('Level could not be assigned'));
    // Profile, Fans/Friends and room seat/chat already stream
    // the same wallet the assign writes.
    expect(profile, contains('walletStream('));
    expect(follows, contains('senderLevelForWallet(wallet)'));
    expect(room, contains('_liveProfileTags'));
    final rules = read('firestore.rules');
    expect(rules, contains("z19('Global Manager')&&!z19('Manager')"));
    // Panel read-back never guesses LV0 while loading or on error,
    // and Apply is confirmed before the write.
    expect(panel, contains('Loading current level...'));
    expect(panel, contains('Current level could not load.'));
    expect(panel, contains("'Assign level?'"));
    expect(panel, contains('friendlyErrorText('));
  });
  test('every level 0-70 assigns and reads back exactly', () {
    const config = AppConfig();
    for (final receiving in [false, true]) {
      for (var level = 0; level <= AppConfig.maxLevel; level++) {
        final exp = ManagerService.expForAssignedLevel(
          config,
          receiving: receiving,
          level: level,
        );
        expect(
          config.levelForCoins(receiving: receiving, coins: exp),
          level,
          reason: 'receiving=$receiving level=$level exp=$exp',
        );
        expect(exp, lessThanOrEqualTo(AppConfig.maxLevelThreshold));
      }
    }
  });

  test('custom zero/equal thresholds still assign exact levels', () {
    // Panel could save Level 1 = 0 or equal neighbours before;
    // assigned LV0 must read back LV0 and LV1 must read back LV1.
    const config = AppConfig(
      senderLevelThresholds: {1: 0, 2: 0, 3: 100},
      receiverLevelThresholds: {1: 0},
    );
    for (final receiving in [false, true]) {
      for (final level in [0, 1, 2, 3, 10, 70]) {
        final exp = ManagerService.expForAssignedLevel(
          config,
          receiving: receiving,
          level: level,
        );
        expect(
          config.levelForCoins(receiving: receiving, coins: exp),
          level,
          reason: 'receiving=$receiving level=$level exp=$exp',
        );
      }
    }
    expect(config.levelForCoins(receiving: false, coins: 0), 0);
  });

  test('fresh ID wallet creation is clamped to wallet rules', () {
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    final assign = service.substring(
      service.indexOf('Future<void> assignLevels'),
      service.indexOf('Future<String> setUserRole'),
    );
    // Fresh wallet: welcome balance + assigned Exp, one transaction
    // with the manager_level ledger the rules require.
    expect(assign, contains("'coins': 100000"));
    expect(assign, contains("'totalGiftSent': sentTotal"));
    expect(assign, contains("'totalGiftReceived': receivedTotal"));
    expect(assign, contains("'type': 'manager_level'"));
    expect(assign, contains('.clamp(0, 100)'));
    expect(assign, contains('substring(0, 80)'));
    expect(assign, contains('substring(0, 40)'));
    // Existing wallet: only totals + ledger change, coins untouched.
    expect(assign, isNot(contains("'coins': coins")));
  });
}
