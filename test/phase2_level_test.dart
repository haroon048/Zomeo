import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/services/manager_service.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  test('assign LV0-70 both sides reads back exact, never swapped', () {
    const config = AppConfig();
    for (var level = 0; level <= AppConfig.maxLevel; level++) {
      final sent = ManagerService.expForAssignedLevel(
        config,
        receiving: false,
        level: level,
      );
      final received = ManagerService.expForAssignedLevel(
        config,
        receiving: true,
        level: level,
      );
      expect(
        config.levelForCoins(receiving: false, coins: sent),
        level,
        reason: 'sending LV$level',
      );
      expect(
        config.levelForCoins(receiving: true, coins: received),
        level,
        reason: 'receiving LV$level',
      );
    }
    // Sending and receiving thresholds differ, so a swap would
    // show a different level: LV70 sending Exp is not LV70
    // receiving Exp.
    final sent70 = ManagerService.expForAssignedLevel(
      config,
      receiving: false,
      level: 70,
    );
    final received70 = ManagerService.expForAssignedLevel(
      config,
      receiving: true,
      level: 70,
    );
    expect(sent70, isNot(received70));
    expect(config.levelForCoins(receiving: true, coins: sent70), lessThan(70));
  });

  test('milestones are cumulative up to LV70', () {
    expect(MilestoneLevelBadge.earnedMilestones(9), isEmpty);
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

  test('fresh ID wallet, loaded zero and no static level display', () {
    final live = File('lib/widgets/live_identity.dart').readAsStringSync();
    // Loaded missing wallet (null data, active) is genuine LV0;
    // only waiting/error show the placeholder.
    expect(live, contains('ConnectionState.waiting'));
    expect(live, contains('snapshot.hasError'));
    expect(live, isNot(contains('if (!snapshot.hasData)')));

    final settings = File(
      'lib/views/settings/settings_screen.dart',
    ).readAsStringSync();
    expect(settings, contains('LiveLevelText('));
    expect(settings, isNot(contains("'Level \${user.level}'")));

    final admin = File(
      'lib/views/admin/admin_panel_screen.dart',
    ).readAsStringSync();
    expect(admin, contains('LiveWalletLevels('));
    expect(admin, isNot(contains('Level \${user.level}')));

    final level = File('lib/views/level/level_screen.dart').readAsStringSync();
    expect(level, contains('ownWalletReady'));
    expect(level, contains('Lv --'));

    // Assign flow: fresh wallet creation + exact totals write.
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, contains("'totalGiftSent': sentTotal"));
    expect(manager, contains("'totalGiftReceived': receivedTotal"));
    expect(manager, contains('manager_level'));
  });
}
