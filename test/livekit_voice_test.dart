import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:zomeo/core/livekit_config.dart';
import 'package:zomeo/services/livekit_voice_service.dart';

void main() {
  group('LiveKitConfig', () {
    test('unconfigured without dart-defines, no fallback engine', () {
      expect(LiveKitConfig.tokenEndpoint, isEmpty);
      expect(LiveKitConfig.isConfigured, isFalse);
      expect(LiveKitConfig.buildDiagnostic, contains('NOT configured'));
    });

    test('room names are LiveKit-safe and at most 64 chars', () {
      expect(LiveKitConfig.roomNameFor('room/abc.123'), 'mvp_room_abc_123');
      expect(LiveKitConfig.roomNameFor(''), 'mvp_room');
      final long = LiveKitConfig.roomNameFor('a' * 200);
      expect(long.length, lessThanOrEqualTo(64));
      expect(long, LiveKitConfig.roomNameFor('a' * 200));
      expect(long, isNot(LiveKitConfig.roomNameFor('b' * 200)));
    });

    test('identity is the Firebase UID itself, unique per account', () {
      expect(LiveKitConfig.identityFor('firebaseUidOne'), 'firebaseUidOne');
      expect(
        LiveKitConfig.identityFor('firebaseUidOne'),
        isNot(LiveKitConfig.identityFor('firebaseUidTwo')),
      );
    });
  });

  group('mic gate', () {
    test('mic opens only seated, unmuted, not host-muted, permitted', () {
      bool open({
        bool seated = true,
        bool muted = false,
        bool hostMuted = false,
        bool permission = true,
      }) => LiveKitVoiceService.shouldOpenMic(
        seated: seated,
        muted: muted,
        hostMuted: hostMuted,
        permissionGranted: permission,
      );
      expect(open(), isTrue);
      expect(open(seated: false), isFalse);
      expect(open(muted: true), isFalse);
      expect(open(hostMuted: true), isFalse);
      expect(open(permission: false), isFalse);
    });

    test('stage names the first incomplete voice step', () {
      String stage({
        bool joined = true,
        bool seated = true,
        bool muted = false,
        bool hostMuted = false,
        bool permission = true,
        bool publishing = true,
        int remotePublished = 1,
        int remoteSubscribed = 1,
      }) => LiveKitVoiceService.voiceStage(
        joined: joined,
        seated: seated,
        muted: muted,
        hostMuted: hostMuted,
        permissionGranted: permission,
        micPublishing: publishing,
        remotePublished: remotePublished,
        remoteSubscribed: remoteSubscribed,
      );
      expect(stage(joined: false), 'not joined');
      expect(stage(seated: false, muted: true), 'not seated');
      expect(stage(hostMuted: true), 'host muted');
      expect(stage(muted: true), 'mic muted');
      expect(stage(permission: false), 'mic permission missing');
      expect(stage(publishing: false), 'mic not publishing');
      expect(
        stage(remotePublished: 0, remoteSubscribed: 0),
        'waiting for other mic',
      );
      expect(stage(remoteSubscribed: 0), 'remote mic not subscribed');
      expect(stage(), 'voice path ready');
    });

    test('speaking glow needs actual audible level', () {
      expect(LiveKitVoiceService.isAudibleLevel(0), isFalse);
      expect(LiveKitVoiceService.isAudibleLevel(0.005), isFalse);
      expect(LiveKitVoiceService.isAudibleLevel(0.01), isTrue);
      expect(LiveKitVoiceService.isAudibleLevel(0.2), isTrue);
    });
  });

  group('postTokenWithColdStartRetry', () {
    const timeouts = [Duration(milliseconds: 20), Duration(seconds: 5)];

    test('retries after a cold-start timeout and then succeeds', () async {
      var calls = 0;
      final response = await LiveKitVoiceService.postTokenWithColdStartRetry(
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
      final waking = await LiveKitVoiceService.postTokenWithColdStartRetry(
        () async => http.Response('{}', ++calls == 1 ? 503 : 200),
        attemptTimeouts: timeouts,
      );
      expect(waking.statusCode, 200);
      expect(calls, 2);

      calls = 0;
      final denied = await LiveKitVoiceService.postTokenWithColdStartRetry(
        () async {
          calls++;
          return http.Response('{}', 403);
        },
        attemptTimeouts: timeouts,
      );
      expect(denied.statusCode, 403);
      expect(calls, 1);
    });
  });
}
