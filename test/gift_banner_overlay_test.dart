import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('gift banners overlay the room, seats never move', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();

    // Seat area is built in the Column; both gift banners live in
    // a Positioned overlay after it, so showing/hiding a banner
    // takes no Column space and cannot push the mic seats.
    final seatAt = screen.indexOf('return _seatArea(context, state, cpPartners);');
    final overlayAt = screen.indexOf(
      '// Gift banners float as an overlay below the',
    );
    expect(seatAt, greaterThan(0));
    expect(overlayAt, greaterThan(seatAt));

    final overlay = screen.substring(overlayAt, overlayAt + 5200);
    expect(overlay, contains('Positioned('));
    expect(overlay, contains('top: 96'));
    expect(overlay, contains('_GlobalGiftMarquee('));
    expect(overlay, contains('_SlidingGiftBanner('));
    // WIN banner never blocks seat taps underneath it.
    expect(overlay, contains('IgnorePointer('));

    // No AnimatedSize collapse: hiding the banner changes no
    // layout height anywhere.
    final sliding = screen.substring(
      screen.indexOf('class _SlidingGiftBannerState'),
      screen.indexOf('class _WinBannerShine'),
    );
    expect(sliding, isNot(contains('AnimatedSize')));
    expect(sliding, contains('SizedBox.shrink()'));
  });

  test('combo banner and button are small only', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();

    final banner = screen.substring(
      screen.indexOf('Widget _comboBanner'),
      screen.indexOf('Widget _comboButton'),
    );
    expect(banner, contains('radius: 13'));
    expect(banner, contains('GiftArt(gift: gift, size: 24)'));

    final button = screen.substring(
      screen.indexOf('Widget _comboButton'),
      screen.indexOf('Widget _seatArea'),
    );
    expect(button, contains('width: 60'));
    expect(button, contains('height: 60'));
    expect(button, isNot(contains('width: 78')));
    expect(button, contains('size: 22'));

    // Banner stops clear of the small button.
    expect(screen, contains('right: 80'));
  });
}
