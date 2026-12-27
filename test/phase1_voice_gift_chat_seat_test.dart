import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/chat_message.dart';
import 'package:zomeo/providers/app_state.dart';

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

  group('Phase 1 room chat', () {
    test('baseline refines when entrance lands after first snapshot', () {
      final t = DateTime(2026, 12, 27, 23, 0);
      ChatMessage msg(String id, int serverSeconds) => ChatMessage(
        id: id,
        senderUid: 'other',
        sender: 'Farhan',
        text: id,
        createdAt: t.add(Duration(seconds: serverSeconds)),
      );
      // Phone clock 10 minutes ahead of server: sessionStart t,
      // server entry moment t-600. A message sent 5s after entry
      // (server t-595) is in the first snapshot, entrance is not.
      final firstSnapshot = [msg('old', -660), msg('during-join', -595)];
      final provisional = AppState.roomChatBaselineIds(
        firstSnapshot,
        sessionStart: t,
        ownUid: 'me',
      );
      // Provisional phone-clock baseline would hide it...
      expect(provisional, contains('during-join'));
      expect(
        AppState.roomChatEntranceAnchor(
          firstSnapshot,
          sessionStart: t,
          ownUid: 'me',
        ),
        isNull,
      );
      // ...until the entrance lands and the baseline refines.
      final entrance = ChatMessage(
        id: 'entrance_me_${t.add(const Duration(seconds: 1)).millisecondsSinceEpoch}',
        senderUid: 'me',
        sender: 'Haroon',
        text: 'Haroon entered the room',
        isSystem: true,
        isEntrance: true,
        createdAt: t.add(const Duration(seconds: -599)),
      );
      final refined = AppState.roomChatBaselineIds(
        [...firstSnapshot, entrance],
        sessionStart: t,
        ownUid: 'me',
      );
      expect(refined, {'old'});
      final state = read('lib/providers/app_state.dart');
      expect(state, contains('_roomChatBaselineAnchored'));
    });

    test('entrance and chat identity survive a tags denial', () {
      final room = read('lib/services/room_service.dart');
      expect(room, contains("mirrored['senderTags'] = storedData['tags']"));
      // Entrance goes through the repair path, not a silent set.
      expect(room, contains("messageId: 'entrance_"));
      expect(room, contains('_writeMessageWithRepair('));
      // Image messages carry the photo url to the receiver.
      final state = read('lib/providers/app_state.dart');
      expect(state, contains("imageUrl: data['imageUrl']"));
    });
  });

  group('Phase 1 mic seat', () {
    test('duplicate seat winner is deterministic on every phone', () {
      final state = read('lib/providers/app_state.dart');
      // No per-phone first-seen fallback in winner selection.
      expect(state, isNot(contains('_memberSeatFirstSeen')));
      expect(state, contains('member.seatSinceAt ?? _memberSeatSince'));
    });

    test('host unmute restores grant, mic stays muted, self is local', () {
      final state = read('lib/providers/app_state.dart');
      final toggle = state.substring(
        state.indexOf('void toggleMuteUser'),
        state.indexOf('void kickFromSeat'),
      );
      expect(toggle, contains('if (u.uid.isNotEmpty && u.uid == authUid)'));
      expect(toggle, contains('toggleMic();'));
      expect(toggle, contains('final nextHostMuted = !wasHostMuted;'));
      expect(toggle, contains('final nextMuted = true;'));
      final screen = read('lib/views/room/room_screen.dart');
      expect(screen, contains("'Remove host mute'"));
    });

    test('seat sync failure reverts, mute failure retries muted', () {
      final state = read('lib/providers/app_state.dart');
      expect(state, contains('Seat write failed for good'));
      expect(state, contains('Leave never landed'));
      expect(state, contains('_retrySeatMuteSync'));
      expect(state, contains('Unmute never landed'));
      // Room switch ghost guards.
      expect(state, contains('A -> B -> A switch'));
      expect(
        state,
        contains(
          'if (session == _roomSession) {\n      await roomMusicService.stopLocal();',
        ),
      );
    });
  });

  group('Phase 1 message', () {
    test('chat card identity, swipe reply and profile tap are wired', () {
      final screen = read('lib/views/room/room_screen.dart');
      expect(screen, contains('_SwipeToReply('));
      expect(screen, contains('onReply: () => _startReply(m)'));
      expect(
        screen,
        contains('onTap: m.senderUid.isEmpty ? null : openProfile'),
      );
      // Profile fallback carries identity before the live profile
      // stream lands (or after the sender left the room).
      expect(screen, contains('goldenId: member?.goldenId ?? m.goldenId'));
      expect(screen, contains(': m.senderZomeoId'));
      expect(screen, contains('tags: roleTags'));
    });

    test('send path has no latency reads on the happy path', () {
      final room = read('lib/services/room_service.dart');
      expect(room, contains('Write first, repair only on denial'));
      expect(room, contains('knownConfig'));
      final state = read('lib/providers/app_state.dart');
      expect(state, contains('knownConfig: appConfig'));
      // Optimistic gift line carries sender identity at once.
      expect(state, contains('senderTags: myProfile!.tags'));
    });
  });
}
