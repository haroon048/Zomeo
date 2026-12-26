import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat screen uses supplied gold design assets', () {
    const assets = [
      'assets/theme/chat_background.webp',
      'assets/icons/chat-caret-left.webp',
      'assets/icons/chat-dots-three-vertical.webp',
      'assets/icons/chat-image.webp',
      'assets/icons/chat-gift.webp',
      'assets/icons/chat-music-note.webp',
      'assets/icons/chat-smiley.webp',
      'assets/icons/chat-microphone.webp',
      'assets/icons/chat-microphone-dark.webp',
      'assets/icons/chat-paper-plane-right-dark.webp',
    ];
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(File(asset).lengthSync(), greaterThan(0), reason: asset);
    }
    final source = File(
      'lib/views/messages/chat_screen.dart',
    ).readAsStringSync();
    expect(source, contains('assets/theme/chat_background.webp'));
    expect(source, contains("'Mini Voice Party'"));
    expect(source, contains("'Track'"));
    expect(source, contains("hintText: 'Say hi~'"));
    expect(source, contains('0xFFFFE29A'));
    expect(source, contains('0xFF45121F'));
    expect(source, isNot(contains('ProBackground')));
  });
}
