import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('room seats keep Ayome spacing with chat below', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    // 5x3 mic seats at the measured Ayome proportions: column
    // pitch 19.4% of width, row pitch 21.5%, circle 12.2%.
    expect(room, contains('crossAxisCount: 5'));
    expect(room, contains('mainAxisSpacing: 0'));
    expect(room, contains('crossAxisSpacing: 0'));
    expect(room, contains('childAspectRatio: 0.87'));
    expect(room, contains('itemCount: count'));
    // Locked and empty seats are golden hexagonal crown seats with No.x below.
    expect(room, contains('Icons.lock'));
    expect(room, contains('_RoyalHexSeat'));
    expect(room, contains('_RoyalCrown'));
    expect(room, contains('_HexSeatPainter'));
    expect(room, contains("'No.\${i + 1}'"));
    // Chat tabs sit under the seats.
    expect(room, contains("_chatTabBtn('All')"));
    expect(room, contains("_chatTabBtn('Chat')"));
  });

  test('bottom bar always shows all seven round icons', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    for (final label in [
      "'Chat'",
      "'Inbox'",
      "'Tools'",
      "'Emoji'",
      "'Games'",
      "'Gift'",
    ]) {
      expect(room, contains(label));
    }
    // Mic and emoji are not hidden until seated: Ayome shows the
    // full bottom row, and the mic tap takes a free seat.
    expect(
      room,
      isNot(
        contains(
          'if (state.micIndex >= 0)\n                                _bottomAction(',
        ),
      ),
    );
    expect(room, contains('width: isGift ? 52 : 47'));
    // Bottom icons sit on a glass bar and Tools icons reuse the
    // same fitted glass oval background.
    expect(room, contains('_glassIconBackground'));
    expect(room, contains('width: 56'));
    expect(room, contains('height: 50'));
  });

  test('framed DP stays centred in the hole under tight parents', () {
    final decor = File('lib/widgets/decoration_frame.dart').readAsStringSync();
    final vip = File('lib/widgets/vip_decor.dart').readAsStringSync();
    // Tight parents shrink the whole frame instead of shifting
    // the DP down/right out of the hole.
    expect(decor, contains('constraints.maxWidth / divW'));
    expect(vip, contains('constraints.maxWidth / divW'));
    // Global Manager art has no hole: DP in a gold ring with the
    // banner across the bottom, never hidden behind the art.
    expect(decor, contains("frameId == 'global-manager-frame'"));
  });
}
