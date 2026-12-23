import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/emoji_reactions.dart';

void main() {
  test('recently used keeps newest first, unique, max 8', () {
    EmojiReactions.recentlyUsed.clear();
    EmojiReactions.markUsed('😂');
    EmojiReactions.markUsed('❤️');
    EmojiReactions.markUsed('😂');
    expect(EmojiReactions.recentlyUsed, ['😂', '❤️']);
    for (final emoji in EmojiReactions.all.take(10)) {
      EmojiReactions.markUsed(emoji);
    }
    expect(EmojiReactions.recentlyUsed.length, 8);
    EmojiReactions.markUsed('not-emoji');
    expect(EmojiReactions.recentlyUsed, isNot(contains('not-emoji')));
    EmojiReactions.recentlyUsed.clear();
  });

  test('emoji-only chat text detection', () {
    expect(EmojiReactions.isEmojiOnly('😂'), isTrue);
    expect(EmojiReactions.isEmojiOnly(' ❤️ '), isTrue);
    expect(EmojiReactions.isEmojiOnly('hi 😂'), isFalse);
    expect(EmojiReactions.isEmojiOnly('hello'), isFalse);
  });

  test('Ayome emoji panel, seat emoji and chat card are wired', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    final state = File('lib/providers/app_state.dart').readAsStringSync();

    // Panel: dark sheet, Recently + All Emojis, 4-column big grid.
    expect(room, contains('class _EmojiPanel'));
    expect(room, contains("_label('Recently')"));
    expect(room, contains("_label('All Emojis')"));
    expect(room, contains('crossAxisCount: 4'));
    expect(room, contains('fontSize: 52'));

    // Picking keeps the panel open so emojis can be sent in a row.
    final pick = room.substring(
      room.indexOf('void _pick(String emoji)'),
      room.indexOf('Widget _tabButton'),
    );
    expect(pick, contains('sendEmojiReaction'));
    expect(pick, isNot(contains('Navigator.of(context).pop()')));

    // Seat: emoji fits the mic-seat DP circle (not wider than
    // the seat, frame ring stays visible), no white circle.
    expect(room, contains('size: circleD'));
    expect(room, contains('fontSize: widget.size * 1.06'));
    expect(room, contains('maxWidth: widget.size * 1.06'));
    expect(room, isNot(contains('fontSize: widget.size * 1.5')));

    // Chat card: emoji-only message renders big.
    expect(room, contains('EmojiReactions.isEmojiOnly(m.text)'));
    expect(room, contains('class _BigChatEmoji'));
    expect(room, contains('fontSize: 48'));

    // Everyone sees it: seat reaction broadcast plus chat message.
    final send = state.substring(
      state.indexOf('Future<String?> sendEmojiReaction'),
      state.indexOf('void _forceLeaveSeat'),
    );
    expect(send, contains('sendRoomChat(emoji)'));
    expect(send, contains('EmojiReactions.markUsed(emoji)'));
  });
}
