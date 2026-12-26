import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no dollar material icon anywhere in the app', () {
    final offenders = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      if (source.contains('attach_money') ||
          source.contains('Icons.monetization')) {
        offenders.add(entity.path);
      }
    }
    expect(offenders, isEmpty);
  });

  test('coin amounts use the supplied golden coin artwork', () {
    expect(File('assets/gifts/lucky-coin.webp').existsSync(), isTrue);
    final proWidgets = File('lib/widgets/pro_widgets.dart').readAsStringSync();
    expect(proWidgets, contains("assets/gifts/lucky-coin.webp"));
    for (final path in [
      'lib/views/room/gift_sheet.dart',
      'lib/views/store/store_screen.dart',
      'lib/views/wallet/wallet_screen.dart',
      'lib/views/vip/vip_screen.dart',
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
      'lib/views/coin_seller/transfer_coins_screen.dart',
    ]) {
      expect(File(path).readAsStringSync(), contains('CoinIcon'), reason: path);
    }
  });

  test('transfer header and amount box use the golden coin icon', () {
    final screen = File(
      'lib/views/coin_seller/transfer_coins_screen.dart',
    ).readAsStringSync();
    // Header coin above the title and amount-field coin, exact artwork.
    expect(screen, contains('const CoinIcon(size: 30)'));
    expect(screen, contains('const CoinIcon(size: 40)'));
    // The medal/premium icon stays only on the recipient VIP label
    // and VIP pill; it must not return to the header or amount box.
    expect(
      'Icons.workspace_premium_rounded'.allMatches(screen).length,
      2,
    );
  });
}
