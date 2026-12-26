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
    expect(
      rules,
      contains(
        "ak().hasOnly(['totalGiftSent','totalGiftReceived',"
        "'lastTransactionId','updatedAt'])",
      ),
    );
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains("_requireGlobal(manager, 'assign levels')"));
  });
}
