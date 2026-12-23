import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/core/zego_config.dart';
import 'package:zomeo/services/hybrid_voice_service.dart';
import 'package:zomeo/services/voice_service.dart';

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

  group('HybridVoiceService', () {
    test('defaults to WebRTC when Zego is not configured', () {
      final hybrid = HybridVoiceService();
      expect(hybrid.usingZego, isFalse);
      expect(hybrid.status, VoiceStatus.idle);
      expect(hybrid.roomId, isNull);
      hybrid.dispose();
    });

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
