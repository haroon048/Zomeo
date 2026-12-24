import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/emoji_reactions.dart';

void main() {
  test('seat emoji shows for about 3 seconds then expires', () {
    expect(EmojiReactions.visibleFor, const Duration(seconds: 3));
    final t = DateTime(2026, 12, 25, 0, 10);
    expect(
      EmojiReactions.activeEmoji(
        emoji: '😂',
        at: t,
        now: t.add(const Duration(milliseconds: 2900)),
      ),
      '😂',
    );
    expect(
      EmojiReactions.activeEmoji(
        emoji: '😂',
        at: t,
        now: t.add(const Duration(milliseconds: 3100)),
      ),
      '',
    );
  });

  test('emoji overlay is centred inside the DP container at 110%', () {
    final room = File(
      'lib/views/room/room_screen.dart',
    ).readAsStringSync();
    // Overlay wraps avatarCore (the DP container), centred, and
    // is keyed by tap timestamp so a new tap replaces the old.
    final wrap = room.indexOf('avatarCore = Stack(');
    expect(wrap, greaterThan(0));
    final overlay = room.substring(wrap, wrap + 900);
    expect(overlay, contains('alignment: Alignment.center'));
    expect(overlay, contains('Positioned.fill('));
    expect(overlay, contains('child: Center('));
    expect(overlay, contains('millisecondsSinceEpoch'));
    expect(overlay, contains('size: circleD'));
    // Square box at 110% of the DP circle, no off-centre drift.
    expect(room, contains('maxWidth: widget.size * 1.10'));
    expect(room, contains('width: widget.size * 1.10'));
    expect(room, contains('height: widget.size * 1.10'));
    expect(room, contains('fontSize: widget.size * 1.10'));
    final bubble = room.substring(
      room.indexOf('class _ReactionBubble'),
      room.indexOf('class _GlowPulse'),
    );
    expect(bubble, isNot(contains('Transform.translate')));
  });
}
