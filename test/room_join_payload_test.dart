import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/services/room_service.dart';

void main() {
  test('core join payload only uses published member fields', () {
    final payload = RoomService.coreMemberPayload(
      profile: const UserProfile(
        uid: 'u1',
        email: '',
        nickname: 'Haroon',
        gender: '',
        country: 'PK',
        level: 5,
        bio: '',
        isAnonymous: false,
        zomeoId: '12345678',
        avatarUrl: 'https://example.com/a.png',
        equippedFrameId: 'ice-dragon-frame',
      ),
      isHost: true,
      includeRole: true,
      seatIndex: -1,
      muted: true,
      liveSeconds: 0,
    );
    expect(payload.keys.toSet(), RoomService.publishedMemberFields);
    expect(payload['role'], 'host');
    expect(payload['online'], isTrue);
  });

  test('member without lastSeenAt uses updatedAt for staleness', () {
    final member = RoomMember.fromMap('u1', {
      'nickname': 'Haroon',
      'online': true,
      'updatedAt': DateTime.now(),
    });
    expect(member.isStaleAt(DateTime.now()), isFalse);
  });

  test('seat update payload only uses published core fields', () {
    final self = RoomService.seatUpdatePayload(seatIndex: 3, muted: false);
    expect(self.keys.toSet(), {'seatIndex', 'muted', 'online', 'updatedAt'});
    expect(self['online'], isTrue);
    final host = RoomService.seatUpdatePayload(
      seatIndex: -1,
      muted: true,
      includeUpdatedAt: false,
    );
    expect(host.keys.toSet(), {'seatIndex', 'muted'});
    expect(RoomService.normalizedSeatLocks([true]).length, 15);
    expect(RoomService.normalizedSeatLocks(List.filled(20, true)).length, 15);
  });

  test('decor sync groups put frame first and isolate risky fields', () {
    final groups = RoomService.decorFieldGroups(
      const UserProfile(
        uid: 'u1',
        email: '',
        nickname: 'JOKER',
        gender: '',
        country: 'PK',
        level: 5,
        bio: '',
        isAnonymous: false,
        equippedFrameId: 'joker-frame',
        vipTier: 8,
        svipTier: 5,
        tags: ['host'],
      ),
    );
    expect(groups.first['equippedFrameId'], 'joker-frame');
    // Tags/avatar are isolated: a rules mismatch on them must not
    // block the frame group that other phones render.
    expect(groups.first.containsKey('tags'), isFalse);
    expect(groups.first.containsKey('avatarUrl'), isFalse);
    expect(groups.any((g) => g['vipTier'] == 8 && g['svipTier'] == 5), isTrue);
    expect(groups.any((g) => g['tags'] is List), isTrue);
  });

  test('core join payload is a subset of the member create rule fields', () {
    expect(
      RoomService.publishedMemberFields.difference(
        RoomService.memberCreateFields,
      ),
      isEmpty,
    );
    final payload = RoomService.coreMemberPayload(
      profile: const UserProfile(
        uid: 'u2',
        email: '',
        nickname: 'Guest',
        gender: '',
        country: '',
        level: 0,
        bio: '',
        isAnonymous: false,
      ),
      isHost: false,
      includeRole: false,
      seatIndex: 99,
      muted: false,
      liveSeconds: -5,
    );
    expect(payload.containsKey('role'), isFalse);
    expect(payload['seatIndex'], 14);
    expect(payload['liveSeconds'], 0);
    expect(payload['country'], 'PK');
    expect(payload['level'], 1);
    expect(
      payload.keys.toSet().difference(RoomService.memberCreateFields),
      isEmpty,
    );
  });

  test('join blocker covers deleted, broken and locked rooms', () {
    expect(
      RoomService.joinBlocker(
        roomExists: false,
        hostUid: 'host',
        isLocked: false,
        uid: 'u1',
        freshMember: false,
      ),
      contains('no longer exists'),
    );
    expect(
      RoomService.joinBlocker(
        roomExists: true,
        hostUid: '',
        isLocked: false,
        uid: 'u1',
        freshMember: false,
      ),
      contains('not available'),
    );
    expect(
      RoomService.joinBlocker(
        roomExists: true,
        hostUid: 'host',
        isLocked: true,
        uid: 'u1',
        freshMember: false,
      ),
      contains('locked'),
    );
    expect(
      RoomService.joinBlocker(
        roomExists: true,
        hostUid: 'u1',
        isLocked: true,
        uid: 'u1',
        freshMember: false,
      ),
      isNull,
    );
    expect(
      RoomService.joinBlocker(
        roomExists: true,
        hostUid: 'host',
        isLocked: true,
        uid: 'u1',
        freshMember: true,
      ),
      isNull,
    );
    expect(
      RoomService.joinBlocker(
        roomExists: true,
        hostUid: 'host',
        isLocked: false,
        uid: 'u1',
        freshMember: false,
      ),
      isNull,
    );
  });

  test('stale online member is not treated as fresh presence', () {
    final now = DateTime.now();
    expect(
      RoomService.isFreshOnline({
        'online': true,
        'updatedAt': now.subtract(const Duration(minutes: 10)),
      }, now),
      isFalse,
    );
    expect(
      RoomService.isFreshOnline({'online': true, 'updatedAt': now}, now),
      isTrue,
    );
    expect(RoomService.isFreshOnline({'online': false}, now), isFalse);
    expect(RoomService.normalizedSeatRequest(99), -1);
    expect(RoomService.normalizedSeatRequest('3'), -1);
    expect(RoomService.normalizedSeatRequest(3), 3);
  });

  test('legacy room display id is numeric, never a dash', () {
    final room = RoomModel(
      id: 'personal_u1',
      title: 'Room',
      hostId: 0,
      hostUid: 'u1',
      category: 'Chat',
      online: 0,
    );
    expect(room.displayRoomId, matches(RegExp(r'^[1-9][0-9]{6}$')));
  });

  test('aborted join contention is transient, permission is not', () {
    expect(RoomService.isTransientJoinCode('aborted'), isTrue);
    expect(RoomService.isTransientJoinCode('unavailable'), isTrue);
    expect(RoomService.isTransientJoinCode('cancelled'), isTrue);
    expect(const RoomJoinException('x', code: 'aborted').isTransient, isTrue);
    expect(RoomService.isTransientJoinCode('permission-denied'), isFalse);
    expect(RoomService.isTransientJoinCode('not-found'), isFalse);
  });

  test('rules tags are the full profile list, never truncated to 3', () {
    final tags = ['Global Manager', 'Admin', 'Host', 'Agency', 'BD'];
    expect(RoomService.rulesTags(tags), tags);
    expect(
      RoomService.memberCreateFields,
      containsAll(['svipTier', 'goldenId', 'tags']),
    );
    final service = File('lib/services/room_service.dart').readAsStringSync();
    expect(service, isNot(contains('tags.take(3)')));
    expect(service, contains("'senderTags': rulesTags(profile.tags)"));
  });

  test('no ID chip or tag under a seat, only name and sending', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();
    final seat = screen.substring(
      screen.indexOf('Widget _seat('),
      screen.indexOf('void _send(AppState state)'),
    );
    expect(seat, isNot(contains('GoldenIdBadge')));
    expect(seat, contains('_GiftSeatBadge'));
    expect(seat, isNot(contains('RoleTagPill')));
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('_clearStaleJoinError()'));
    expect(state, contains('transientJoinError'));
    final service = File('lib/services/room_service.dart').readAsStringSync();
    expect(service, contains('error.isTransient'));
  });
}
