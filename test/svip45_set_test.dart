import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  test('SVIP4 and SVIP5 exact moving set assets', () {
    for (final tier in [4, 5]) {
      final assets = [
        SvipDecor.frameAsset(tier),
        SvipDecor.tagAsset(tier),
        SvipDecor.waveAsset(tier)!,
        SvipDecor.entryAsset(tier)!,
        SvipDecor.vehicleAsset(tier)!,
        SvipDecor.badgeAsset(tier)!,
        SvipDecor.nameplateAsset(tier)!,
      ];
      for (final a in assets) {
        expect(a, contains('svip-$tier-'), reason: a);
        expect(a.endsWith('.webp'), isTrue, reason: a);
        expect(File(a).existsSync(), isTrue, reason: a);
        expect(File(a).lengthSync(), greaterThan(100000), reason: a);
      }
    }
    // Tiers without a supplied set keep the static art, never a
    // wrong tier's moving set.
    expect(SvipDecor.waveAsset(1), isNull);
    expect(SvipDecor.waveAsset(3), isNull);
    expect(SvipDecor.frameAsset(3), endsWith('.webp'));
  });
}
