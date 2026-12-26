import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/error_text.dart';

void main() {
  test('quota error never shows raw Firestore text', () {
    final text = friendlyErrorText(
      'Purchase could not complete',
      Exception(
        '[cloud_firestore/resource-exhausted] '
        'RESOURCE_EXHAUSTED: Quota exceeded.',
      ),
    );
    expect(text, contains('daily limit has been reached'));
    expect(text, isNot(contains('RESOURCE_EXHAUSTED')));
    expect(text, isNot(contains('cloud_firestore')));
    expect(text, isNot(contains('Quota')));
  });

  test('RangeError never shows raw internal text', () {
    final text = friendlyErrorText(
      'Seat update failed',
      RangeError.range(5, 0, 4, 'length'),
    );
    expect(text, contains('Seat update could not be completed'));
    expect(text, isNot(contains('RangeError')));
    expect(text, isNot(contains('Invalid value')));
    expect(text, isNot(contains('inclusive range')));
    final wrapped = friendlyErrorText(
      'Room mode could not save',
      Exception(
        'RangeError (length): Invalid value: '
        'Not in inclusive range 0..4: 5',
      ),
    );
    expect(wrapped, isNot(contains('RangeError')));
    expect(wrapped, isNot(contains('0..4')));
  });

  test('permission error never shows internal wording', () {
    final text = friendlyErrorText(
      'Transfer failed',
      Exception(
        '[cloud_firestore/permission-denied] Missing or insufficient '
        'permissions.',
      ),
    );
    expect(
      text,
      'Transfer could not be completed. Please try again in a moment.',
    );
    expect(text, isNot(contains('Firestore')));
    expect(text, isNot(contains('rules')));
    expect(text, isNot(contains('publish')));
    expect(text, isNot(contains('screenshot')));
    expect(text, isNot(contains('permission')));
  });

  test('domain message stays clean without exception prefix', () {
    final text = friendlyErrorText(
      'Purchase could not complete',
      Exception('EconomyException: Not enough coins for this item'),
    );
    expect(text, isNot(contains('EconomyException')));
    expect(text, contains('Not enough coins'));
  });

  test('no internal wording in user-facing strings', () {
    final banned = [
      'Firestore rules',
      'server rules',
      'publish the latest',
      'publish latest rules',
      'send a screenshot',
      'Daily free limit',
    ];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      if (entity.path.endsWith('error_text.dart')) continue;
      final text = entity
          .readAsLinesSync()
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      for (final phrase in banned) {
        expect(text, isNot(contains(phrase)), reason: entity.path);
      }
    }
  });
}
