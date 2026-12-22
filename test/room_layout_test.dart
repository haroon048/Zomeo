import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('room seats keep Ayome spacing with chat below', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    // 5x3 mic seats with clear space between the circles and a
    // compact row pitch, so the chat panel below gets the room.
    expect(room, contains('crossAxisCount: 5'));
    expect(room, contains('mainAxisSpacing: 10'));
    expect(room, contains('crossAxisSpacing: 6'));
    expect(room, contains('childAspectRatio: 0.62'));
    expect(room, contains('itemCount: 15'));
    // Locked and empty seats are big pale circles with No.x below.
    expect(room, contains('Icons.lock'));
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
    expect(room, isNot(contains('if (state.micIndex >= 0)\n                                _bottomAction(')));
    expect(room, contains('width: isGift ? 52 : 47'));
  });
}
