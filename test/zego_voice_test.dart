import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/core/zego_config.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/services/hybrid_voice_service.dart';
import 'package:zomeo/services/voice_service.dart';
import 'package:zomeo/services/zego_voice_service.dart';

void main() {
  group('ZegoConfig', () {
    test('unconfigured without dart-defines, so WebRTC stays default', () {
      expect(ZegoConfig.appId, 0);
      expect(ZegoConfig.appSign, isEmpty);
      expect(ZegoConfig.isConfigured, isFalse);
    });

    test('sanitizes room and stream ids to Zego-safe characters', () {
      expect(ZegoConfig.roomIdFor('room/abc.123'), 'zomeo_room_abc_123');
      expect(ZegoConfig.streamIdFor('uid-1_2'), 'zomeo_uid-1_2_mic');
      expect(ZegoConfig.sanitizeId(''), 'zomeo');
      expect(ZegoConfig.sanitizeId('a b@c'), 'a_b_c');
    });
  });

  group('ZegoVoiceService.allowedPublishers', () {
    test('seated muted users still publish (unmute stays instant)', () {
      final members = [
        RoomMember(
          uid: 'a',
          nickname: 'A',
          country: '',
          level: 1,
          role: 'member',
          seatIndex: 0,
          muted: true,
          online: true,
        ),
        RoomMember(
          uid: 'b',
          nickname: 'B',
          country: '',
          level: 1,
          role: 'member',
          seatIndex: 1,
          muted: false,
          online: true,
        ),
        RoomMember(
          uid: 'c',
          nickname: 'C',
          country: '',
          level: 1,
          role: 'member',
          seatIndex: -1,
          muted: true,
          online: true,
        ),
        RoomMember(
          uid: 'd',
          nickname: 'D',
          country: '',
          level: 1,
          role: 'member',
          seatIndex: 2,
          muted: false,
          online: false,
        ),
      ];
      expect(ZegoVoiceService.allowedPublishers(members), {'a', 'b'});
    });
  });

  group('HybridVoiceService', () {
    test('defaults to WebRTC when Zego is not configured', () {
      final hybrid = HybridVoiceService();
      expect(hybrid.usingZego, isFalse);
      expect(hybrid.status, VoiceStatus.idle);
      expect(hybrid.roomId, isNull);
      hybrid.dispose();
    });

    test(
      'fallback keeps seat/mic state instead of peers 0/0 silence',
      () async {
        // Regression: initial Zego failure started WebRTC without
        // replaying member/seat state, so the fallback sat at
        // peers 0/0 and voice went neither way.
        final hybrid = HybridVoiceService(preferZego: true);
        await hybrid.updateMembers(
          [
            RoomMember(
              uid: 'user1',
              nickname: 'A',
              country: '',
              level: 1,
              role: 'host',
              seatIndex: 0,
              muted: false,
              online: true,
            ),
            RoomMember(
              uid: 'user2',
              nickname: 'B',
              country: '',
              level: 1,
              role: 'member',
              seatIndex: 1,
              muted: false,
              online: true,
            ),
          ],
          localSeated: true,
          localMuted: false,
        );
        await hybrid.start('room1', 'user1');
        expect(hybrid.usingZego, isFalse);
        expect(hybrid.diagnostic, contains('seat yes'));
        expect(hybrid.diagnostic, contains('mic open'));
        await hybrid.stop();
        hybrid.dispose();
      },
    );

    test('preferZego without credentials falls back on start', () async {
      final hybrid = HybridVoiceService(preferZego: true);
      await hybrid.start('room1', 'user1');
      expect(hybrid.usingZego, isFalse);
      expect(hybrid.roomId, 'room1');
      await hybrid.stop();
      expect(hybrid.roomId, isNull);
      hybrid.dispose();
    });
  });
}
