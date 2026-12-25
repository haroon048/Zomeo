import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:zomeo/core/agora_config.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/services/agora_voice_service.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:zomeo/services/hybrid_voice_service.dart';
import 'package:zomeo/services/voice_service.dart';

RoomMember member(
  String uid,
  int seat, {
  bool muted = true,
  bool online = true,
}) {
  return RoomMember(
    uid: uid,
    nickname: uid,
    country: '',
    level: 1,
    role: 'member',
    seatIndex: seat,
    muted: muted,
    online: online,
  );
}

void main() {
  group('AgoraConfig', () {
    test('unconfigured without dart-defines, so WebRTC stays default', () {
      expect(AgoraConfig.appId, isEmpty);
      expect(AgoraConfig.tokenEndpoint, isEmpty);
      expect(AgoraConfig.allowNoTokenTesting, isFalse);
      expect(AgoraConfig.isConfigured, isFalse);
      expect(AgoraConfig.buildDiagnostic, contains('WebRTC fallback'));
    });

    test('channel names are Agora-safe and at most 64 chars', () {
      expect(AgoraConfig.channelFor('room/abc.123'), 'mvp_room_abc_123');
      expect(AgoraConfig.channelFor(''), 'mvp_room');
      final long = AgoraConfig.channelFor('a' * 200);
      expect(long.length, lessThanOrEqualTo(64));
      expect(long, AgoraConfig.channelFor('a' * 200));
      expect(long, isNot(AgoraConfig.channelFor('b' * 200)));
    });

    test('Agora UID is deterministic, positive and account-specific', () {
      final uid = AgoraConfig.agoraUidFor('firebaseUidOne');
      expect(uid, AgoraConfig.agoraUidFor('firebaseUidOne'));
      expect(uid, greaterThan(0));
      expect(uid, lessThanOrEqualTo(0x7fffffff));
      expect(uid, isNot(AgoraConfig.agoraUidFor('firebaseUidTwo')));
    });
  });

  group('AgoraVoiceService.allowedPublishers', () {
    test('seated muted users may publish after unmute; audience may not', () {
      final members = [
        member('a', 0),
        member('b', 1, muted: false),
        member('c', -1, muted: false),
        member('d', 2, muted: false, online: false),
      ];
      expect(AgoraVoiceService.allowedPublishers(members), {'a', 'b'});
    });

    test('all 20 mic seats are allowed', () {
      final members = [
        for (var i = 0; i < 25; i++) member('u$i', i, muted: false),
      ];
      expect(AgoraVoiceService.allowedPublishers(members).length, 20);
    });
  });

  group('AgoraVoiceService.describeError', () {
    test('invalid token in no-token mode names the certificate trap', () {
      final text = AgoraVoiceService.describeError(
        ErrorCodeType.errInvalidToken,
        noToken: true,
      );
      expect(text, contains('App Certificate enabled'));
      expect(text, contains('Render token server'));
      expect(text, contains('/agoraToken'));
    });

    test('other errors stay plain error names', () {
      expect(
        AgoraVoiceService.describeError(
          ErrorCodeType.errInvalidAppId,
          noToken: true,
        ),
        'Agora error errInvalidAppId',
      );
      expect(
        AgoraVoiceService.describeError(
          ErrorCodeType.errInvalidToken,
          noToken: false,
        ),
        'Agora error errInvalidToken',
      );
    });
  });

  group('AgoraVoiceService.postTokenWithColdStartRetry', () {
    const timeouts = [Duration(milliseconds: 20), Duration(seconds: 5)];

    test('retries after a cold-start timeout and then succeeds', () async {
      var calls = 0;
      final response = await AgoraVoiceService.postTokenWithColdStartRetry(
        () {
          calls++;
          if (calls == 1) {
            return Future.delayed(
              const Duration(milliseconds: 200),
              () => http.Response('{}', 200),
            );
          }
          return Future.value(http.Response('{"token":"x"}', 200));
        },
        attemptTimeouts: timeouts,
      );
      expect(calls, 2);
      expect(response.statusCode, 200);
    });

    test('retries a waking 503 but never a 403', () async {
      var calls = 0;
      final waking = await AgoraVoiceService.postTokenWithColdStartRetry(
        () async => http.Response('{}', ++calls == 1 ? 503 : 200),
        attemptTimeouts: timeouts,
      );
      expect(waking.statusCode, 200);
      expect(calls, 2);

      calls = 0;
      final denied = await AgoraVoiceService.postTokenWithColdStartRetry(
        () async {
          calls++;
          return http.Response('{}', 403);
        },
        attemptTimeouts: timeouts,
      );
      expect(denied.statusCode, 403);
      expect(calls, 1);
    });

    test('gives up after the last attempt', () async {
      await expectLater(
        AgoraVoiceService.postTokenWithColdStartRetry(
          () => Future.delayed(
            const Duration(milliseconds: 200),
            () => http.Response('{}', 200),
          ),
          attemptTimeouts: const [
            Duration(milliseconds: 10),
            Duration(milliseconds: 10),
          ],
        ),
        throwsA(isA<TimeoutException>()),
      );
    });
  });

  group('HybridVoiceService', () {
    test('defaults to WebRTC when Agora is not configured', () {
      final hybrid = HybridVoiceService();
      expect(hybrid.usingAgora, isFalse);
      expect(hybrid.status, VoiceStatus.idle);
      expect(hybrid.roomId, isNull);
      hybrid.dispose();
    });

    test('Agora failure falls back with seat/mic state replayed', () async {
      final hybrid = HybridVoiceService(preferAgora: true);
      await hybrid.updateMembers(
        [member('user1', 0, muted: false), member('user2', 1, muted: false)],
        localSeated: true,
        localMuted: false,
      );
      await hybrid.start('room1', 'user1');
      expect(hybrid.usingAgora, isFalse);
      expect(hybrid.diagnostic, contains('Agora'));
      expect(hybrid.diagnostic, contains('seat yes'));
      expect(hybrid.diagnostic, contains('mic open'));
      await hybrid.stop();
      hybrid.dispose();
    });
  });
}
