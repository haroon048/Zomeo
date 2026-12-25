import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  test('SVIP2 exact moving set assets', () {
    final assets = [
      SvipDecor.frameAsset(2),
      SvipDecor.tagAsset(2),
      SvipDecor.waveAsset(2)!,
      SvipDecor.entryAsset(2)!,
      SvipDecor.vehicleAsset(2)!,
      SvipDecor.badgeAsset(2)!,
      SvipDecor.nameplateAsset(2)!,
    ];
    for (final a in assets) {
      expect(a.endsWith('.webp'), isTrue, reason: a);
      expect(File(a).existsSync(), isTrue, reason: a);
      expect(File(a).lengthSync(), greaterThan(100000), reason: a);
    }
    expect(SvipDecor.waveAsset(1), isNull);
  });
}
