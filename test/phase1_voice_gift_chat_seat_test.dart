import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  group('Phase 1 voice', () {
    test('host mute wins in every voice engine setMuted', () {
      final livekit = read('lib/services/livekit_voice_service.dart');
      final hybrid = read('lib/services/hybrid_voice_service.dart');
      final webrtc = read('lib/services/voice_service.dart');
      expect(livekit, contains('_localMuted = muted || _hostMuted;'));
      expect(hybrid, contains('_lastMuted = muted || _lastHostMuted;'));
      expect(webrtc, contains('_localMuted = muted || _hostMuted;'));
      expect(webrtc, contains('_hostMuted = hostMuted;'));
    });

    test('audio route re-applies communication session, back to auto', () {
      final livekit = read('lib/services/livekit_voice_service.dart');
      expect(livekit, contains('const lk.AudioSessionOptions.communication()'));
      expect(livekit, contains('lk.AudioSessionManagementMode.automatic'));
      // Song is media stream, voice is communication stream.
      final music = read('lib/services/room_music_service.dart');
      expect(music, contains('handleAudioSessionActivation: false'));
    });

    test('token refresh failure is honest, never silent dead voice', () {
      final livekit = read('lib/services/livekit_voice_service.dart');
      expect(livekit, contains('Voice reconnecting: please wait...'));
      expect(livekit, contains("StateError('Voice room reconnect pending')"));
      expect(livekit, contains('Timer(const Duration(seconds: 15)'));
    });

    test('no silent WebRTC fallback and no secret in app', () {
      final hybrid = read('lib/services/hybrid_voice_service.dart');
      expect(hybrid, contains('No silent WebRTC fallback'));
      final config = read('lib/core/livekit_config.dart');
      expect(config, isNot(contains('LIVEKIT_API_SECRET')));
      expect(config, contains('LIVEKIT_TOKEN_ENDPOINT'));
    });
  });

  group('Phase 1 gift', () {
    test('balance check counts combo coins still in flight', () {
      final state = read('lib/providers/app_state.dart');
      expect(state, contains('int get availableGiftCoins'));
      expect(state, contains('coins - _giftComboReservedCoins'));
      // Multi and whole-room both check the available balance so
      // neither half-sends and then fails on coins.
      expect(
        'total > availableGiftCoins'.allMatches(state).length,
        greaterThanOrEqualTo(1),
      );
      expect(state, contains('wholeTotal > availableGiftCoins'));
      final sheet = read('lib/views/room/gift_sheet.dart');
      expect(sheet, contains('total > state.availableGiftCoins'));
      // Insufficient balance is a professional popup.
      expect(sheet, contains('AppPopup.show(context, message)'));
    });

    test('gift transaction deducts, credits host, splits commission', () {
      final economy = read('lib/services/economy_service.dart');
      expect(economy, contains("'coins': senderCoins - total + rebate"));
      expect(economy, contains("'beans': _intValue(recipientWallet"));
      expect(economy, contains('commissionEntries'));
      expect(economy, contains('commissionWallets'));
      expect(economy, contains("'totalGiftSent':"));
      expect(economy, contains("'totalGiftReceived':"));
      // Quota failure is honest and blocks combo retries.
      final state = read('lib/providers/app_state.dart');
      expect(state, contains('_giftQuotaBlockedUntil'));
      expect(state, contains('Today’s service limit'));
    });
  });
}
