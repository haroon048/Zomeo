import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_config.dart';

void main() {
  test('empty config keeps catalog prices and entries ON', () {
    const config = AppConfig();
    expect(config.priceFor(svip: false, tier: 1, fallback: 100000), 100000);
    expect(config.priceFor(svip: true, tier: 5, fallback: 50000000), 50000000);
    expect(config.entryEnabled(svip: false, tier: 8), isTrue);
    expect(config.entryEnabled(svip: true, tier: 5), isTrue);
    expect(config.maintenanceMode, isFalse);
    expect(config.hasBanner, isFalse);
  });

  test('panel prices override the catalog per level', () {
    final config = AppConfig.fromMap({
      'vipPrices': {'1': 50000, '8': 9000000},
      'svipPrices': {'3': 123},
    });
    expect(config.priceFor(svip: false, tier: 1, fallback: 100000), 50000);
    expect(config.priceFor(svip: false, tier: 2, fallback: 250000), 250000);
    expect(config.priceFor(svip: true, tier: 3, fallback: 20000000), 123);
  });

  test('invalid panel prices are ignored', () {
    final config = AppConfig.fromMap({
      'vipPrices': {'1': 0, '2': -5, '9': 10, 'x': 10},
    });
    expect(config.priceFor(svip: false, tier: 1, fallback: 100000), 100000);
    expect(config.priceFor(svip: false, tier: 2, fallback: 250000), 250000);
  });

  test('entry ON/OFF works per VIP and SVIP level', () {
    final config = AppConfig.fromMap({
      'vipEntryEnabled': {'3': false},
      'svipEntryEnabled': {'5': false, '1': true},
    });
    expect(config.entryEnabled(svip: false, tier: 3), isFalse);
    expect(config.entryEnabled(svip: false, tier: 4), isTrue);
    expect(config.entryEnabled(svip: true, tier: 5), isFalse);
    expect(config.entryEnabled(svip: true, tier: 1), isTrue);
  });

  test('master entry switch turns every level off', () {
    final config = AppConfig.fromMap({
      'entryEffectsEnabled': false,
      'vipEntryEnabled': {'1': true},
    });
    expect(config.entryEnabled(svip: false, tier: 1), isFalse);
    expect(config.entryEnabled(svip: true, tier: 1), isFalse);
  });

  test('maintenance and banner settings parse', () {
    final config = AppConfig.fromMap({
      'maintenanceMode': true,
      'maintenanceMessage': 'Back soon.',
      'bannerTitle': 'Event',
      'bannerText': 'Double coins today.',
      'notice': 'Be kind.',
    });
    expect(config.maintenanceMode, isTrue);
    expect(config.maintenanceText, 'Back soon.');
    expect(config.hasBanner, isTrue);

    final hidden = AppConfig.fromMap({
      'bannerEnabled': false,
      'bannerText': 'Double coins today.',
    });
    expect(hidden.hasBanner, isFalse);
  });

  test('sending and receiving milestone badges unlock automatically', () {
    const defaults = AppConfig();
    expect(AppConfig.defaultSenderLevelThresholds, hasLength(70));
    expect(AppConfig.defaultReceiverLevelThresholds, hasLength(70));
    for (var level = 2; level <= 70; level++) {
      expect(
        AppConfig.defaultSenderLevelThresholds[level - 1],
        greaterThan(AppConfig.defaultSenderLevelThresholds[level - 2]),
      );
      expect(
        AppConfig.defaultReceiverLevelThresholds[level - 1],
        greaterThan(AppConfig.defaultReceiverLevelThresholds[level - 2]),
      );
    }
    // Exact client milestones: no badge before Level 1.
    expect(defaults.levelForCoins(receiving: false, coins: 29999), 0);
    expect(defaults.levelForCoins(receiving: false, coins: 30000), 1);
    expect(defaults.levelForCoins(receiving: false, coins: 220000), 10);
    expect(defaults.levelForCoins(receiving: false, coins: 150000000000), 70);
    expect(defaults.levelForCoins(receiving: true, coins: 49999), 0);
    expect(defaults.levelForCoins(receiving: true, coins: 50000), 1);
    expect(defaults.levelForCoins(receiving: true, coins: 360000), 10);
    expect(defaults.levelForCoins(receiving: true, coins: 180000000000), 70);

    // Panel values override the client defaults per level/side.
    final config = AppConfig.fromMap({
      'senderLevelThresholds': {'1': 100, '2': 5000, '3': 9000, '71': 1},
      'receiverLevelThresholds': {'1': 100, '2': 200, '3': 300},
    });
    expect(config.levelForCoins(receiving: false, coins: 99), 0);
    expect(config.levelForCoins(receiving: false, coins: 100), 1);
    expect(config.levelForCoins(receiving: false, coins: 5000), 2);
    expect(config.levelForCoins(receiving: false, coins: 9000), 3);
    expect(config.levelForCoins(receiving: true, coins: 250), 2);
    expect(config.levelForCoins(receiving: true, coins: 300), 3);
    expect(config.senderLevelThresholds.containsKey(71), isFalse);
  });

  test('rules validate VIP/SVIP price against appConfig', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('function effectiveStorePrice(itemId)'));
    expect(
      rules,
      contains('nd().price == effectiveStorePrice(itemId)'),
    );
    expect(
      rules,
      contains(
        'nd().amountCoins == '
        '-effectiveStorePrice(nd().relatedId)',
      ),
    );
    expect(rules, contains("'vipEntryEnabled','svipEntryEnabled'"));
    expect(rules, contains('allow create, update: if isGlobalManager()'));
    expect(rules, contains('function validLevelThresholdMap(value)'));
    expect(rules, contains("thresholdEntry(value, '70', 1)"));
    expect(rules, contains('value[key] <= 200000000000'));
    expect(
      rules,
      contains("'senderLevelThresholds','receiverLevelThresholds'"),
    );
  });
}
