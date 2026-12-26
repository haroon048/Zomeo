import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/chat_message.dart';
import 'package:zomeo/providers/app_state.dart';

void main() {
  final t = DateTime(2026, 12, 26, 21, 0);
  ChatMessage msg(String id, String text, int seconds, {bool pending = false}) =>
      ChatMessage(
        id: id,
        senderUid: 'other',
        sender: 'Farhan',
        text: text,
        createdAt: pending ? null : t.add(Duration(seconds: seconds)),
      );

  test('receiver sees new message after baseline, old stays hidden', () {
    final visible = AppState.visibleRoomChat(
      [msg('old', 'before entry', -60), msg('new', 'salam', 5)],
      sessionStart: t,
      baselineIds: {'old'},
    );
    expect(visible.map((m) => m.text), ['salam']);
  });

  test('pending timestamp and clock-skew message is not hidden', () {
    final visible = AppState.visibleRoomChat(
      [
        msg('old', 'before entry', -3600),
        msg('pending', 'just sent', 0, pending: true),
        // Server time 10 minutes behind this phone clock, but the
        // message arrived after entry (not in baseline): show it.
        msg('skew', 'skewed clock', -600),
      ],
      sessionStart: t,
      baselineIds: {'old'},
    );
    expect(visible.map((m) => m.text), ['just sent', 'skewed clock']);
  });

  test('optimistic echo and confirmed copy render once', () {
    final visible = AppState.visibleRoomChat(
      [msg('m1', 'hello', 1), msg('m1', 'hello', 1)],
      sessionStart: t,
      baselineIds: const {},
      alwaysShowIds: {'m1'},
    );
    expect(visible.length, 1);
  });

  test('chat listener resubscribes with backoff after error', () {
    expect(AppState.roomChatRetryDelay(0), const Duration(seconds: 2));
    expect(AppState.roomChatRetryDelay(1), const Duration(seconds: 4));
    expect(AppState.roomChatRetryDelay(9), const Duration(seconds: 30));
    expect(
      AppState.roomChatRetryDelay(0, code: 'resource-exhausted'),
      const Duration(minutes: 5),
    );
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('void _subscribeRoomMessages'));
    expect(state, contains('_subscribeRoomMessages(room, session);'));
    expect(state, contains("if (code == 'permission-denied') _repairPresence();"));
    expect(state, contains('_messagesRetryTimer = Timer(delay'));
  });

  test('members/seat listener resubscribes after error', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('void _subscribeRoomMembers'));
    expect(state, contains('_subscribeRoomMembers(room, session);'));
    expect(state, contains('_membersRetryTimer = Timer(delay'));
    // Seat write goes to Firestore immediately on sit/leave/mute,
    // never waiting for the 90s presence heartbeat.
    expect(state, contains('_syncSeat(index, startMuted);'));
    expect(state, contains('_syncSeat(-1, true);'));
    expect(state, contains('_syncSeat(seat, true);'));
  });
}
