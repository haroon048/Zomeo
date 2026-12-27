import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/chat_message.dart';
import 'package:zomeo/providers/app_state.dart';

void main() {
  final t = DateTime(2026, 12, 26, 21, 0);
  ChatMessage msg(
    String id,
    String text,
    int seconds, {
    bool pending = false,
  }) => ChatMessage(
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
    // Pending (no server time yet) sorts after confirmed chat.
    expect(visible.map((m) => m.text), ['skewed clock', 'just sent']);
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
    expect(
      state,
      contains("if (code == 'permission-denied') _repairPresence();"),
    );
    expect(state, contains('_messagesRetryTimer = Timer(delay'));
  });

  test('message sent during join window is not baseline-hidden', () {
    // Entered at t; own entrance stamped t+1s (phone) with server
    // time t+1s. A message at t+2s is already in the first server
    // snapshot (sent before it landed) and must still show; chat
    // from before entry must not.
    final entrance = ChatMessage(
      id: 'entrance_me_${t.add(const Duration(seconds: 1)).millisecondsSinceEpoch}',
      senderUid: 'me',
      sender: 'Haroon',
      text: 'Haroon entered the room',
      isSystem: true,
      isEntrance: true,
      createdAt: t.add(const Duration(seconds: 1)),
    );
    final all = [
      msg('old', 'before entry', -60),
      entrance,
      msg('new', 'salam', 2),
    ];
    final baseline = AppState.roomChatBaselineIds(
      all,
      sessionStart: t,
      ownUid: 'me',
    );
    expect(baseline, {'old'});
    final visible = AppState.visibleRoomChat(
      all,
      sessionStart: t,
      baselineIds: baseline,
    );
    expect(visible.map((m) => m.text), contains('salam'));
    expect(visible.map((m) => m.text), isNot(contains('before entry')));
  });

  test('baseline anchor follows server clock when phone is skewed', () {
    // Phone 10 minutes ahead: sessionStart t, server times t-10min.
    // Own entrance (phone stamp t+1s) has server time t-10min+1s, so
    // pre-entry chat at t-11min is baseline and live chat at
    // t-9min shows even though both are before phone sessionStart.
    final entrance = ChatMessage(
      id: 'entrance_me_${t.add(const Duration(seconds: 1)).millisecondsSinceEpoch}',
      senderUid: 'me',
      sender: 'Haroon',
      text: 'Haroon entered the room',
      isSystem: true,
      isEntrance: true,
      createdAt: t.add(const Duration(minutes: -10, seconds: 1)),
    );
    final all = [
      msg('old', 'previous visit', -660),
      entrance,
      msg('new', 'live now', -540),
    ];
    final baseline = AppState.roomChatBaselineIds(
      all,
      sessionStart: t,
      ownUid: 'me',
    );
    expect(baseline, {'old'});
    final visible = AppState.visibleRoomChat(
      all,
      sessionStart: t,
      baselineIds: baseline,
    );
    expect(visible.map((m) => m.text), contains('live now'));
    expect(visible.map((m) => m.text), isNot(contains('previous visit')));
  });

  test('pending timestamp sorts last, confirmed stay chronological', () {
    final visible = AppState.visibleRoomChat(
      [
        msg('pending', 'just sent', 0, pending: true),
        msg('b', 'second', 2),
        msg('a', 'first', 1),
      ],
      sessionStart: t,
      baselineIds: const {},
    );
    expect(visible.map((m) => m.text), ['first', 'second', 'just sent']);
  });

  test('pending line before a clear-chat does not reappear', () {
    final pending = ChatMessage(
      id: 'mine',
      senderUid: 'me',
      sender: 'Haroon',
      text: 'before clear',
      isMe: true,
      createdAt: t.add(const Duration(seconds: 1)),
    );
    final clear = ChatMessage(
      id: 'clear',
      senderUid: 'host',
      sender: 'Host',
      text: 'Host cleared the room chat',
      isSystem: true,
      createdAt: t.add(const Duration(seconds: 2)),
    );
    final visible = AppState.visibleRoomChat(
      [pending, clear],
      sessionStart: t,
      baselineIds: const {},
      alwaysShowIds: {'mine'},
    );
    expect(visible.map((m) => m.id), ['clear']);
  });

  test('live listener keeps imageUrl for the receiver', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains("imageUrl: data['imageUrl'] as String? ?? '',"));
  });

  test('members/seat listener resubscribes after error', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('void _subscribeRoomMembers'));
    expect(state, contains('_subscribeRoomMembers(room, session);'));
    expect(state, contains('_membersRetryTimer = Timer(delay'));
    // Seat write goes to Firestore immediately on sit/leave/mute,
    // never waiting for the 90s presence heartbeat.
    expect(state, contains('_syncSeat(index, startMuted).then((ok) {'));
    expect(state, contains('_syncSeat(-1, true).then((ok) {'));
    expect(state, contains('_syncSeat(seat, true).then((ok) {'));
  });

  test('send path has no pre-read latency, identity rides the message', () {
    final service = File('lib/services/room_service.dart').readAsStringSync();
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    // No member-doc pre-read and no appConfig fetch per message:
    // write first, repair only on denial, mask from live config.
    expect(service, isNot(contains('_ensureMemberForMessage')));
    expect(service, contains('knownConfig'));
    expect(state, contains('knownConfig: appConfig'));
    // Frame/DP identity on the message doc for the receiver.
    expect(
      service,
      contains("'equippedFrameId': safeEquippedId(sender.equippedFrameId)"),
    );
    expect(
      service,
      contains("'avatarUrl': Phase2Service.safeAvatarUrl(sender.avatarUrl)"),
    );
    // Pending echo carries full identity: no tag/level flicker.
    expect(state, contains('senderTags: myProfile!.tags'));
    expect(state, contains('senderZomeoId: myProfile!.zomeoId'));
    // Chat-mute still surfaces its own message on the failure path.
    expect(service, contains('throw const RoomChatMutedException()'));
  });
}
