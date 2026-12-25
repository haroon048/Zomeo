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
    expect(text, contains('Daily free limit is finished'));
    expect(text, isNot(contains('RESOURCE_EXHAUSTED')));
    expect(text, isNot(contains('cloud_firestore')));
    expect(text, isNot(contains('Quota')));
  });

  test('RangeError never shows raw internal text', () {
    final text = friendlyErrorText(
      'Seat update failed',
      RangeError.range(5, 0, 4, 'length'),
    );
    expect(text, contains('Seat update failed'));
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

  test('domain message stays clean without exception prefix', () {
    final text = friendlyErrorText(
      'Purchase could not complete',
      Exception('EconomyException: Not enough coins for this item'),
    );
    expect(text, isNot(contains('EconomyException')));
    expect(text, contains('Not enough coins'));
  });
}
