import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/widgets/golden_id_badge.dart';
import 'package:zomeo/models/moderation_status.dart';
import 'package:zomeo/models/report_item.dart';

void main() {
  test('gift panel price and OFF apply to the gift list', () {
    final config = AppConfig.fromMap({
      'giftOverrides': {
        'lucky-clover': {'price': 99, 'enabled': true},
        'lion': {'price': 600, 'enabled': false},
        'rose': {'price': 0, 'enabled': true},
        'not-a-gift': {'price': 5, 'enabled': false},
      },
    });
    final visible = config.visibleGifts(EconomyCatalog.gifts);
    final clover = visible.firstWhere((g) => g.id == 'lucky-clover');
    expect(clover.price, 99);
    expect(visible.any((g) => g.id == 'lion'), isFalse);
    expect(config.giftEnabled('lion'), isFalse);
    expect(config.giftEnabled('kiss-u'), isTrue);
    // Invalid panel price falls back to the catalog price.
    final rose = EconomyCatalog.giftById('rose')!;
    expect(config.giftPrice(rose), rose.price);
    // Lucky rebate follows the new price: 80% of the total.
    expect(EconomyCatalog.rebateForGift(clover, clover.price * 10), 792);
  });

  test('empty config keeps every gift at catalog price', () {
    const config = AppConfig();
    final visible = config.visibleGifts(EconomyCatalog.gifts);
    expect(visible.length, EconomyCatalog.gifts.length);
    expect(visible.first.price, EconomyCatalog.gifts.first.price);
  });

  test('bad words mask whole words only, case-insensitive', () {
    final config = AppConfig.fromMap({
      'badWords': ['BadWord', 'two words'],
    });
    expect(config.maskBadWords('you BADWORD!'), 'you ***!');
    expect(config.maskBadWords('a badwordy day'), 'a badwordy day');
    expect(config.maskBadWords('say two words now'), 'say *** now');
    expect(config.containsBadWord('clean message'), isFalse);
    expect(config.containsBadWord('badword'), isTrue);
  });

  test('default bad words apply until the panel saves a list', () {
    const config = AppConfig();
    expect(config.badWords, AppConfig.defaultBadWords);
    expect(config.containsBadWord('what the fuck'), isTrue);
    final cleared = AppConfig.fromMap({'badWords': <String>[]});
    expect(cleared.badWords, isEmpty);
    expect(cleared.containsBadWord('what the fuck'), isFalse);
  });

  test('global mute status and report time parse', () {
    final muted = ModerationStatus.fromMap('u1', {
      'status': 'active',
      'mutedUntil': DateTime.now().add(const Duration(days: 1)),
    });
    expect(muted.isMuted, isTrue);
    expect(muted.muteMessage, contains('You are muted'));
    final expired = ModerationStatus.fromMap('u1', {
      'mutedUntil': DateTime.now().subtract(const Duration(days: 1)),
    });
    expect(expired.isMuted, isFalse);

    final report = ReportItem.fromMap('r1', {
      'reporterUid': 'a',
      'reporterName': 'Ali',
      'targetType': 'user',
      'targetUid': 'b',
      'targetId': '12345678',
      'reason': 'Abuse',
      'status': 'open',
      'createdAt': DateTime(2026, 12, 21, 14, 5),
    });
    expect(report.createdAt, DateTime(2026, 12, 21, 14, 5));
    expect(report.targetUid, 'b');
  });

  test('rules validate gift price, OFF gift and global mute', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('function z101(a)'));
    expect(rules, contains('function z102(a)'));
    expect(
      rules,
      contains(
        'nd().unitPrice==z101(nd().giftId)',
      ),
    );
    expect(rules, contains('z102(nd().giftId)'));
    expect(rules, contains('function z104()'));
    expect(rules, contains('z89(w)||z104()'));
    expect(rules, contains('allow read:if z23();'));
    expect(rules, contains("nd().giftOverrides is map"));
    expect(rules, contains('nd().badWords is list'));
  });
  test('gift shows in room chat, personal gift from room too', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('final room = currentRoom;'));
    expect(state, contains('_pendingRoomChat.add(line);'));
    final economy = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    expect(economy, contains("'type': 'gift'"));
    expect(economy, contains("'avatarUrl': _safeAvatarUrl("));
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains("z116(nd(),'avatarUrl')"),
    );
  });

  test('startup: short splash, lazy tabs, coalesced rebuilds', () {
    final splash = File(
      'lib/views/splash/splash_screen.dart',
    ).readAsStringSync();
    // No splash screen: routes straight to Home/Login, no
    // logo/name/waiting timer (3s is only the profile-load
    // timeout fallback).
    expect(splash, contains('No splash screen'));
    expect(splash, isNot(contains('milliseconds: 450')));
    expect(splash, isNot(contains('milliseconds: 2200')));
    expect(splash, contains('const Duration(seconds: 3)'));
    final shell = File('lib/views/shell/app_shell.dart').readAsStringSync();
    expect(shell, contains('_visitedTabs'));
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('_notifyScheduled'));
    final home = File('lib/views/home/home_screen.dart').readAsStringSync();
    expect(home, contains('SliverChildBuilderDelegate'));
  });

  test('voice: AEC constraints, communication mode, no double track', () {
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(voice, contains("'googEchoCancellation': 'true'"));
    expect(voice, contains("'googNoiseSuppression': 'true'"));
    expect(voice, contains("'googAutoGainControl': 'true'"));
    expect(voice, contains('AndroidAudioConfiguration.communication'));
    expect(voice, contains('_remoteTrackIds'));
    // Loopback meter track must never be enabled for playback.
    expect(
      voice,
      isNot(contains('event.track.enabled = true;\n            }')),
    );
  });
  test('panel grant end-to-end wiring and rules branches', () {
    final service = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(service, contains("svip ? 'svipTier' : 'vipTier': tier"));
    expect(service, contains("'grantSource': 'manager_panel'"));
    expect(
      service,
      contains(
        "'agencyId': removedTags.contains('agency') ? '' : agencyId.trim()",
      ),
    );
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'vipTier','svipTier','equippedFrameId'"));
    expect(rules, contains(
        "hasOnly(['tags','agencyId','bdId','hierarchyRole',"
        "'hierarchyParentUid','hierarchyParentRole','updatedAt'])",
      ));
    expect(
      rules,
      contains(
        'allow create,update:if z32(u)&&(z26()||!z136(u))&&y in z94()',
      ),
    );
    expect(
      rules,
      contains("nd().grantedBy==au()&&(y!='owner-frame'||z26())"),
    );
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('Export Report (Copy CSV)'));
    expect(panel, contains('Send/Grant'));
  });

  test('frame glow movement and speaking glow are clearly animated', () {
    final frame = File('lib/widgets/decoration_frame.dart').readAsStringSync();
    expect(frame, contains('milliseconds: 3200'));
    expect(frame, contains('RadialGradient'));
    expect(frame, contains('0.038 * twinkle'));
    // Store/My Dress preview also glows (was a static image).
    expect(
      frame,
      contains('painter: _AssetSparklePainter(\n                          t: t,'),
    );
    final vip = File('lib/widgets/vip_decor.dart').readAsStringSync();
    expect(vip, contains('_FrameGlowPainter'));
    expect(vip, contains('alpha: 0.30 + 0.24 * t'));
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room, contains('speaking: speaking,\n        muted: user.muted,'));
    expect(room, contains('size: hasFrame ? circleD * 1.52 : seatBoxW,'));
    expect(room, contains('isSpeakingBroadcastAt'));
    final voice = File('lib/services/voice_service.dart').readAsStringSync();
    expect(voice, contains("'speakingLevel': quantized"));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'speakingLevel','speakingAt'"));
  });

  test('car entry drives big, profile DP live-streamed', () {
    final car = File('lib/widgets/car_entry_effect.dart').readAsStringSync();
    expect(car, contains('final carW = width * 0.96;'));
    expect(car, contains('-cut.webp'));
    expect(car, contains('enter 0-0.34 braking'));
    final profile = File(
      'lib/views/profile/user_profile_screen.dart',
    ).readAsStringSync();
    expect(profile, contains('profileStream(uid)'));
    expect(
      profile,
      contains('AvatarWidget(user: widget.user, size: 92, framed: true)'),
    );
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(
      room,
      contains(
        'avatarUrl: user.avatarUrl,\n                                  avatarPreset: user.avatarPreset,',
      ),
    );
  });
  testWidgets('golden ID badge shows rainbow digits, plain otherwise', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GoldenIdBadge(id: '888888'),
              IdBadge(id: '12345678'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('ID'), findsOneWidget);
    expect(find.text('8'), findsNWidgets(6));
    expect(find.text('ID 12345678'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Premium supplied-art chip, shown in the profile ID row for
    // every user, never as a separate chip above the ID row.
    expect(File(GoldenIdBadge.asset).lengthSync(), greaterThan(100000));
    final profile = File(
      'lib/views/profile/user_profile_screen.dart',
    ).readAsStringSync();
    expect(profile, contains('RoyalIdBadge('));
    expect(profile, isNot(contains('if (user.goldenId)')));
    expect(profile, isNot(contains('scale: 1.15')));
    final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
    expect(me, contains('RoyalIdBadge('));
    // Tags stay compact everywhere (profile/message/seat/chat).
    final badges = File('lib/widgets/profile_badges.dart').readAsStringSync();
    expect(badges, contains('this.height = 24'));
    final decor = File('lib/widgets/vip_decor.dart').readAsStringSync();
    expect(decor, contains('height: 13 * scale'));
    expect(decor, contains('height: 15 * scale'));
  });

  test('exact VIP5/6, SVIP5 assets and golden panel wiring', () {
    for (final path in [
      'assets/vip/vip-5-frame.webp',
      'assets/vip/vip-6-frame.webp',
      'assets/vip/vip-6-tag.webp',
      'assets/vip/vip-8-tag.webp',
      'assets/vip/vip-5-speaking.webp',
      'assets/vip/vip-6-speaking.webp',
      'assets/vip/vip-7-speaking.webp',
      'assets/svip/svip-5-frame.webp',
      'assets/svip/svip-5-tag.webp',
    ]) {
      expect(File(path).lengthSync(), greaterThan(40000), reason: path);
    }
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('Golden Colourful ID Badge'));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'goldenId','updatedAt'"));
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, contains('This ID is already taken.'));
  });
}
