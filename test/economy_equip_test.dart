import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';

void main() {
  test('all frame catalog entries match firestore rules maps', () {
    final rules = File('firestore.rules').readAsStringSync();
    final frames = EconomyCatalog.storeItemsFor('Frame');
    expect(frames.length, 15);
    for (final frame in frames) {
      expect(rules, contains("'${frame.id}': ${frame.price}"));
      expect(rules, contains("'${frame.id}': '${frame.name}'"));
      expect(rules, contains("'${frame.id}': 'Frame'"));
      expect(rules, contains("'${frame.id}': true"));
      expect(frame.equipField, 'equippedFrameId');
    }
  });

  test('equip and purchase denial guards stay in place', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains("field in data && data[field] is string ? data[field] : ''"),
    );
    expect(rules, contains("resource.data.get('lastTransactionId', '')"));
    expect(rules, contains("duration.value(1, 'd')"));
    final service = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    expect(service, contains('You cannot buy frames or items in guest mode'));
    expect(service, contains('_invalidEquippedClears'));
    expect(service, contains('_requirePurchaseSession'));
    expect(service, contains("error.code != 'permission-denied'"));
    expect(rules, contains("resource.data.get('lastTransactionId', '')"));
    expect(
      rules,
      contains("!(resource.data.get('expiresAt', null) is timestamp)"),
    );
    expect(service, contains("FieldValue.delete()"));
  });

  test('purchase retries permission-denied with rules-safe shapes', () {
    final service = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    // Canonical catalog payload, minimal wallet update first, shifted
    // expiry windows for skewed phone clocks, legacy uid repair last.
    expect(service, contains('EconomyCatalog.storeItemById(item.id)'));
    expect(service, contains('repairWalletUid'));
    expect(service, contains('expiryOffsets'));
    expect(service, contains('_stringValue(profileData['));
    expect(service, contains('safeLabel'));
  });
}
