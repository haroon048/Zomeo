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
    expect(text, contains('service is busy'));
    expect(text, isNot(contains('RESOURCE_EXHAUSTED')));
    expect(text, isNot(contains('cloud_firestore')));
    expect(text, isNot(contains('Quota')));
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
