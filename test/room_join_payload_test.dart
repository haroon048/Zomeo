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
    expect(self.keys.toSet(), {'seatIndex', 'muted', 'updatedAt'});
    final host = RoomService.seatUpdatePayload(
      seatIndex: -1,
      muted: true,
      includeUpdatedAt: false,
    );
    expect(host.keys.toSet(), {'seatIndex', 'muted'});
    expect(RoomService.normalizedSeatLocks([true]).length, 15);
    expect(RoomService.normalizedSeatLocks(List.filled(20, true)).length, 15);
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
}
