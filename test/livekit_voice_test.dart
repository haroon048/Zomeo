import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:zomeo/core/livekit_config.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/services/livekit_voice_service.dart';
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
  group('LiveKitConfig', () {
    test('unconfigured without dart-defines, so WebRTC stays default', () {
      expect(LiveKitConfig.tokenEndpoint, isEmpty);
      expect(LiveKitConfig.isConfigured, isFalse);
      expect(LiveKitConfig.buildDiagnostic, contains('WebRTC fallback'));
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

  group('LiveKitVoiceService.allowedPublishers', () {
    test('seated muted users may publish after unmute; audience may not', () {
      final members = [
        member('a', 0),
        member('b', 1, muted: false),
        member('c', -1, muted: false),
        member('d', 2, muted: false, online: false),
      ];
      expect(LiveKitVoiceService.allowedPublishers(members), {'a', 'b'});
    });

    test('all 20 mic seats are allowed', () {
      final members = [
        for (var i = 0; i < 25; i++) member('u$i', i, muted: false),
      ];
      expect(LiveKitVoiceService.allowedPublishers(members).length, 20);
    });
  });

  group('LiveKitVoiceService.postTokenWithColdStartRetry', () {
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

    test('gives up after the last attempt', () async {
      await expectLater(
        LiveKitVoiceService.postTokenWithColdStartRetry(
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

  group('LiveKitVoiceService.retryOnSeatNotVisible', () {
    const delays = [Duration(milliseconds: 1), Duration(milliseconds: 1)];

    test('403 seat-not-visible retries until the seat lands', () async {
      var calls = 0;
      final result = await LiveKitVoiceService.retryOnSeatNotVisible(() async {
        calls++;
        if (calls < 3) throw const LiveKitTokenRequestException(403);
        return 'publisher-token';
      }, delays: delays);
      expect(result, 'publisher-token');
      expect(calls, 3);
    });

    test('non-403 failures are final, no retry', () async {
      var calls = 0;
      await expectLater(
        LiveKitVoiceService.retryOnSeatNotVisible(() async {
          calls++;
          throw const LiveKitTokenRequestException(401);
        }, delays: delays),
        throwsA(isA<LiveKitTokenRequestException>()),
      );
      expect(calls, 1);
    });

    test('gives up after the last 403 retry', () async {
      var calls = 0;
      await expectLater(
        LiveKitVoiceService.retryOnSeatNotVisible(() async {
          calls++;
          throw const LiveKitTokenRequestException(403);
        }, delays: delays),
        throwsA(isA<LiveKitTokenRequestException>()),
      );
      expect(calls, 3);
    });
  });

  group('LiveKitVoiceService publication verification', () {
    test('only an unmuted attached enabled mic publication verifies', () {
      bool verify({
        bool hasPublication = true,
        bool hasTrack = true,
        bool publicationMuted = false,
        bool trackMuted = false,
        bool microphoneEnabled = true,
      }) => LiveKitVoiceService.isVerifiedMicPublication(
        hasPublication: hasPublication,
        hasTrack: hasTrack,
        publicationMuted: publicationMuted,
        trackMuted: trackMuted,
        microphoneEnabled: microphoneEnabled,
      );
      expect(verify(), isTrue);
      expect(verify(hasPublication: false), isFalse);
      expect(verify(hasTrack: false), isFalse);
      expect(verify(publicationMuted: true), isFalse);
      expect(verify(trackMuted: true), isFalse);
      expect(verify(microphoneEnabled: false), isFalse);
    });

    test('diagnostic stage names the first incomplete voice step', () {
      String stage({
        bool joined = true,
        bool seated = true,
        bool muted = false,
        bool canPublish = true,
        bool permissionGranted = true,
        bool micPublishing = true,
        int remotePublished = 1,
        int remoteSubscribed = 1,
        bool playbackPlaying = true,
      }) => LiveKitVoiceService.voiceStage(
        joined: joined,
        seated: seated,
        muted: muted,
        canPublish: canPublish,
        permissionGranted: permissionGranted,
        micPublishing: micPublishing,
        remotePublished: remotePublished,
        remoteSubscribed: remoteSubscribed,
        playbackPlaying: playbackPlaying,
      );
      expect(stage(joined: false), 'not joined');
      expect(stage(canPublish: false), 'waiting publish grant');
      expect(stage(permissionGranted: false), 'mic permission missing');
      expect(stage(micPublishing: false), 'mic not publishing');
      expect(stage(remoteSubscribed: 0), 'remote mic not subscribed');
      expect(stage(playbackPlaying: false), 'remote playback not confirmed');
      expect(stage(), 'voice path ready');
    });

    test('host-muted seated user holds subscribe-only grant, not error', () {
      expect(
        LiveKitVoiceService.desiredCanPublish(seated: true, hostMuted: true),
        isFalse,
      );
      expect(
        LiveKitVoiceService.desiredCanPublish(seated: true, hostMuted: false),
        isTrue,
      );
      expect(
        LiveKitVoiceService.desiredCanPublish(seated: false, hostMuted: false),
        isFalse,
      );
      // Stage names the enforced state instead of a grant failure,
      // even with no publish grant and no mic publication.
      expect(
        LiveKitVoiceService.voiceStage(
          joined: true,
          seated: true,
          muted: true,
          canPublish: false,
          permissionGranted: false,
          micPublishing: false,
          remotePublished: 1,
          remoteSubscribed: 1,
          playbackPlaying: true,
          hostMuted: true,
        ),
        'host muted (subscribe only)',
      );
    });

    test('auto-rejoin never fights duplicate identity or removal', () {
      expect(LiveKitVoiceService.shouldAutoRejoin('serverShutdown', 0), isTrue);
      expect(LiveKitVoiceService.shouldAutoRejoin('unknown', 1), isTrue);
      expect(LiveKitVoiceService.shouldAutoRejoin('unknown', 2), isFalse);
      expect(
        LiveKitVoiceService.shouldAutoRejoin('duplicateIdentity', 0),
        isFalse,
      );
      expect(
        LiveKitVoiceService.shouldAutoRejoin('participantRemoved', 0),
        isFalse,
      );
      expect(
        LiveKitVoiceService.shouldAutoRejoin('clientInitiated', 0),
        isFalse,
      );
    });

    test('token refresh is scheduled five minutes before expiry', () {
      final now = DateTime.utc(2026, 12, 26, 23);
      expect(
        LiveKitVoiceService.tokenRefreshDelay(
          now.add(const Duration(hours: 1)),
          now,
        ),
        const Duration(minutes: 55),
      );
      expect(
        LiveKitVoiceService.tokenRefreshDelay(
          now.add(const Duration(minutes: 1)),
          now,
        ),
        const Duration(seconds: 5),
      );
    });
  });

  group('HybridVoiceService', () {
    test('defaults to WebRTC when LiveKit is not configured', () {
      final hybrid = HybridVoiceService();
      expect(hybrid.usingLiveKit, isFalse);
      expect(hybrid.status, VoiceStatus.idle);
      expect(hybrid.roomId, isNull);
      hybrid.dispose();
    });

    test(
      'LiveKit failure shows error, no split-brain WebRTC fallback',
      () async {
        final hybrid = HybridVoiceService(preferLiveKit: true);
        await hybrid.updateMembers(
          [member('user1', 0, muted: false), member('user2', 1, muted: false)],
          localSeated: true,
          localMuted: false,
        );
        VoiceStatus? lastStatus;
        String? lastError;
        hybrid.onStatus = (status, error) {
          lastStatus = status;
          lastError = error;
        };
        await hybrid.start('room1', 'user1');
        // Configured LiveKit failure stays on LiveKit with a clear
        // retry error; dropping to WebRTC while the other phone is
        // on LiveKit was silent both ways.
        expect(hybrid.usingLiveKit, isTrue);
        expect(hybrid.liveKitFailed, isTrue);
        expect(lastStatus, VoiceStatus.error);
        expect(lastError, contains('Retry voice'));
        expect(hybrid.diagnostic, contains('LiveKit'));
        await hybrid.stop();
        hybrid.dispose();
      },
    );
  });
}
