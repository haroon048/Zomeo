import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chat screen uses supplied gold design assets', () {
    const assets = [
      'assets/theme/chat_background.png',
      'assets/icons/chat-caret-left.png',
      'assets/icons/chat-dots-three-vertical.png',
      'assets/icons/chat-image.png',
      'assets/icons/chat-gift.png',
      'assets/icons/chat-music-note.png',
      'assets/icons/chat-smiley.png',
      'assets/icons/chat-microphone.png',
      'assets/icons/chat-microphone-dark.png',
      'assets/icons/chat-paper-plane-right-dark.png',
    ];
    for (final asset in assets) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
      expect(File(asset).lengthSync(), greaterThan(0), reason: asset);
    }
    final source = File(
      'lib/views/messages/chat_screen.dart',
    ).readAsStringSync();
    expect(source, contains('assets/theme/chat_background.png'));
    expect(source, contains("'Mini Voice Party'"));
    expect(source, contains("'Track'"));
    expect(source, contains("hintText: 'Say hi~'"));
    expect(source, contains('0xFFFFE29A'));
    expect(source, contains('0xFF45121F'));
    expect(source, isNot(contains('ProBackground')));
  });
}
