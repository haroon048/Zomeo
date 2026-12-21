import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/services/room_service.dart';

void main() {
  group('RoomModeration hierarchy', () {
    test('ranks match the client hierarchy', () {
      expect(RoomModeration.rankForRole('supervisor'), 100);
      expect(RoomModeration.rankForRole('globalmanager'), 100);
      expect(RoomModeration.rankForRole('admin'), 80);
      expect(RoomModeration.rankForRole('moderator'), 60);
      expect(RoomModeration.rankForRole('host'), 50);
      expect(RoomModeration.rankForRole('cohost'), 45);
      expect(RoomModeration.rankForRole('member'), 0);
      expect(RoomModeration.rankForTags(['Room Admin']), 80);
      expect(RoomModeration.rankForTags(['Supervisor']), 100);
    });

    test('host cannot kick or mute equal or higher post', () {
      expect(
        RoomModeration.canModerate(actorRank: 50, targetRank: 0, isSelf: false),
        isTrue,
      );
      expect(
        RoomModeration.canModerate(
          actorRank: 50,
          targetRank: 50,
          isSelf: false,
        ),
        isFalse,
      );
      expect(
        RoomModeration.canModerate(
          actorRank: 50,
          targetRank: 100,
          isSelf: false,
        ),
        isFalse,
      );
    });

    test('supervisor can moderate everyone below, never self', () {
      expect(
        RoomModeration.canModerate(
          actorRank: 100,
          targetRank: 80,
          isSelf: false,
        ),
        isTrue,
      );
      expect(
        RoomModeration.canModerate(
          actorRank: 100,
          targetRank: 100,
          isSelf: false,
        ),
        isFalse,
      );
      expect(
        RoomModeration.canModerate(actorRank: 100, targetRank: 0, isSelf: true),
        isFalse,
      );
      expect(
        RoomModeration.canModerate(actorRank: 45, targetRank: 0, isSelf: false),
        isFalse,
      );
    });

    test('kick rejoin block is 10 minutes with English message', () {
      expect(RoomModeration.kickRejoinBlock, const Duration(minutes: 10));
      final now = DateTime(2026, 12, 21, 14);
      final message = RoomModeration.kickBlockMessage(
        now.add(const Duration(minutes: 10)),
        now: now,
      );
      expect(message, contains('removed from this room'));
      expect(message, contains('10 minutes'));
    });
  });

  group('chat mute + kick join block', () {
    test('member chatMuted is read from Firestore data', () {
      final member = RoomMember.fromMap('u1', {
        'nickname': 'Farhan',
        'country': 'PK',
        'level': 6,
        'role': 'member',
        'seatIndex': 1,
        'muted': true,
        'chatMuted': true,
        'online': true,
      });
      expect(member.chatMuted, isTrue);
    });

    test('kicked user cannot rejoin until the block ends', () {
      final now = DateTime(2026, 12, 21, 14);
      final blocked = RoomService.joinBlocker(
        roomExists: true,
        hostUid: 'host1',
        isLocked: false,
        uid: 'u1',
        freshMember: false,
        kickedUntil: now.add(const Duration(minutes: 5)),
        now: now,
      );
      expect(blocked, contains('5 minutes'));
      final allowed = RoomService.joinBlocker(
        roomExists: true,
        hostUid: 'host1',
        isLocked: false,
        uid: 'u1',
        freshMember: false,
        kickedUntil: now.subtract(const Duration(minutes: 1)),
        now: now,
      );
      expect(allowed, isNull);
    });
  });
}
