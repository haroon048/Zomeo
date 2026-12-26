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

  test('bottom bar always shows all seven golden icons', () {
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
    for (final asset in [
      'assets/icons/golden-chat.webp',
      'assets/icons/golden-inbox.webp',
      'assets/icons/golden-tools.webp',
      'assets/icons/golden-mic-off.webp',
      'assets/icons/golden-emoji.webp',
      'assets/icons/golden-games.webp',
      'assets/icons/golden-gift.webp',
    ]) {
      expect(room, contains(asset));
      final bytes = File(asset).readAsBytesSync();
      expect(bytes.length, greaterThan(1000));
      expect(bytes.sublist(0, 4), [82, 73, 70, 70]); // RIFF
      expect(bytes.sublist(8, 12), [87, 69, 66, 80]); // WEBP
    }
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- assets/icons/'),
    );
    final bottomStart = room.indexOf('if (!keyboardOpen && !_showInput)');
    final bottomEnd = room.indexOf(
      '// Gift banners float as an overlay below the',
    );
    final bottom = room.substring(bottomStart, bottomEnd);
    expect(bottom, isNot(contains('_glassIconBackground')));
    expect(bottom, isNot(contains('BoxDecoration')));
    expect(room, contains('color: Colors.white'));
    expect(room, contains('color: Color(0xFFB3122E)'));
    // Tools sheet uses the exact supplied 3D icons, sectioned
    // Games / Room / Settings as in the preview.
    for (final asset in [
      'tools-lucky_bag.webp',
      'tools-777.webp',
      'tools-dice.webp',
      'tools-mora.webp',
      'tools-gift_record.webp',
      'tools-host_data.webp',
      'tools-share_room.webp',
      'tools-clear_chat.webp',
      'tools-mute.webp',
      'tools-play_music.webp',
      'tools-gift_effect.webp',
      'tools-entry_effect.webp',
    ]) {
      expect(room, contains(asset));
      expect(File('assets/icons/$asset').existsSync(), isTrue);
    }
    for (final section in ["'Games'", "'Room'", "'Settings'"]) {
      expect(room, contains(section));
    }
  });

  test('framed DP stays centred in the hole under tight parents', () {
    final decor = File('lib/widgets/decoration_frame.dart').readAsStringSync();
    final vip = File('lib/widgets/vip_decor.dart').readAsStringSync();
    // Tight parents shrink the whole frame instead of shifting
    // the DP down/right out of the hole.
    expect(decor, contains('constraints.maxWidth / divW'));
    expect(vip, contains('constraints.maxWidth / divW'));
    // Global Manager is now the supplied moving ring frame with
    // a measured transparent hole, same fit as Owner/Official.
    expect(
      decor,
      contains("'global-manager-frame': (0.499, 0.500, 0.255, 1.0)"),
    );
    expect(decor, contains('isMovingFrame'));
  });
}
