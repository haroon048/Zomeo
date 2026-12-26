import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('assets stay compressed: no PNG, total under 110 MiB', () {
    var totalBytes = 0;
    final pngs = <String>[];
    for (final entity in Directory('assets').listSync(recursive: true)) {
      if (entity is! File) continue;
      totalBytes += entity.lengthSync();
      if (entity.path.endsWith('.png')) pngs.add(entity.path);
    }
    expect(pngs, isEmpty, reason: 'convert PNG artwork to WebP: $pngs');
    expect(totalBytes, lessThan(110 * 1024 * 1024),
        reason: 'assets are ${(totalBytes / 1048576).toStringAsFixed(1)} MiB');
  });
}
