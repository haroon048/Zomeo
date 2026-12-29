import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('heartbeat is one write, not two', () {
    final room = File('lib/services/room_service.dart').readAsStringSync();
    final heartbeat = room.substring(
      room.indexOf('Future<void> heartbeat'),
      room.indexOf('cleanupStaleMember'),
    );
    expect(heartbeat, contains("'lastSeenAt': FieldValue.serverTimestamp()"));
    expect(heartbeat, contains("'updatedAt': FieldValue.serverTimestamp()"));
    expect('ref.update('.allMatches(heartbeat).length, 1);
  });

  test('backend sync does not restart live streams for same account', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('if (_backendSyncUid == authUid'));
    expect(state, contains('_backendSyncUid = null;'));
  });

  test('quota gift failure blocks retries and ends combo', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains("_giftQuotaBlockedUntil"));
    expect(state, contains("error.code == 'resource-exhausted'"));
    expect(state, contains('service limit has been reached'));
  });

  test('always-on streams stay capped for Spark quota', () {
    final host = File(
      'lib/services/host_stats_service.dart',
    ).readAsStringSync();
    expect(host, isNot(contains('.limit(200)')));
    final phase2 = File('lib/services/phase2_service.dart').readAsStringSync();
    expect(phase2, contains(".where('read', isEqualTo: false)"));
  });

  test('heartbeat, stale, rules and token server stay in step', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('const Duration(seconds: 90)'));
    final member = File('lib/models/room_member.dart').readAsStringSync();
    expect(member, contains('staleAfter = Duration(seconds: 240)'));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("duration.value(210,'s')"));
    expect(rules, isNot(contains("duration.value(75, 's')")));
    for (final path in ['token-server/server.js', 'functions/index.js']) {
      expect(
        File(path).readAsStringSync(),
        contains('MEMBER_STALE_MS = 240000'),
      );
    }
  });

  test('live-time flush and speaking broadcast stay quota-light', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('const Duration(seconds: 240)'));
    // Speaking levels come from LiveKit locally; no Firestore
    // speaking broadcast writes at all.
    final voice =
        File('lib/services/livekit_voice_service.dart').readAsStringSync();
    expect(voice, isNot(contains("'speakingLevel'")));
  });
}
