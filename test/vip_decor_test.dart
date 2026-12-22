import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/global_gift_banner.dart';
import 'package:zomeo/services/cloudinary_service.dart';
import 'package:zomeo/services/voice_service.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/vip_decor.dart';
import 'package:zomeo/models/app_user.dart';
import 'package:zomeo/widgets/avatar_widget.dart';

void main() {
  testWidgets('VIP badge/tag hidden for non-VIP, shown 1-8', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              VipBadge(tier: 0),
              VipBadge(tier: 1),
              VipBadge(tier: 8),
              VipTag(tier: 4),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNWidgets(3));
    // Tag art decodes full-res; a 32px cacheHeight upscale blurred it.
    for (final img in tester.widgetList<Image>(find.byType(Image))) {
      expect(img.image, isA<AssetImage>());
    }
  });

  testWidgets('mic effect only speaking and unmuted', (tester) async {
    Widget w(bool speaking, bool muted) => MaterialApp(
      home: Scaffold(
        body: VipMicEffect(
          tier: 3,
          speaking: speaking,
          muted: muted,
          level: 0.8,
          size: 48,
        ),
      ),
    );
    await tester.pumpWidget(w(false, false));
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(w(true, true));
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(w(true, false));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(Image), findsOneWidget);
  });

  test('vip assets paths per tier', () {
    for (var t = 1; t <= 8; t++) {
      expect(VipStyle.frameAsset(t), 'assets/vip/vip-$t-frame.png');
      expect(VipStyle.tagAsset(t), 'assets/vip/vip-$t-tag.png');
      expect(VipStyle.speakingAsset(t), 'assets/vip/vip-$t-speaking.png');
    }
    expect(VipStyle.of(0), isNull);
  });

  test('frame hole geometry measured for every tier', () {
    for (var t = 1; t <= 8; t++) {
      final g = VipStyle.frameGeometry(t)!;
      expect(g.$1, inInclusiveRange(0.45, 0.55));
      expect(g.$2, inInclusiveRange(0.40, 0.55));
      expect(g.$3, inInclusiveRange(0.45, 0.78));
    }
    for (var t = 1; t <= 5; t++) {
      final g = SvipDecor.frameGeometry(t)!;
      expect(g.$3, inInclusiveRange(0.48, 0.75));
    }
  });

  testWidgets('seat DP fills VIP8/SVIP5 hole big and clear', (tester) async {
    for (final frame in [
      const VipFrameOverlay(
        tier: 8,
        size: 48,
        child: SizedBox(width: 48, height: 48),
      ),
      const SvipFrameOverlay(
        tier: 5,
        size: 48,
        child: SizedBox(width: 48, height: 48),
      ),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Center(child: frame)),
        ),
      );
      final dp = tester.getSize(find.byType(FittedBox).first);
      // DP must stay recognisable at seat size, not shrink to the
      // old ~28px visible hole behind the VIP8 crown/banner.
      expect(dp.width, greaterThan(56));
      // Whole frame art inside the reserved box (crown/wings/
      // banner never cut), DP centre not stuck to the top, art
      // static (no scale animation resampling it into blur or
      // shifting the hole off the DP) and full-res (no cacheWidth
      // pre-shrink softening the 720px art).
      final art = find.byType(Image);
      // Ayome look: frame ring on the DP border, crown/wings
      // spill outside the reserved box, DP hole full size.
      expect(tester.getSize(art).width, greaterThan(48 * 1.62));
      expect(
        find.ancestor(of: art, matching: find.byType(Transform)),
        findsNothing,
      );
      expect(tester.widget<Image>(art).image, isA<AssetImage>());
      final stacks = tester.widgetList<Stack>(
        find.descendant(
          of: find.byType(frame.runtimeType),
          matching: find.byType(Stack),
        ),
      );
      expect(stacks.first.clipBehavior, Clip.none);
    }
  });

  testWidgets('real seat constraints keep DP bigger than empty circle', (
    tester,
  ) async {
    // Exact room-seat composition at a 390px-wide phone: grid cell
    // 75.6 wide, seat box circleD+6, OverflowBox around the framed
    // avatar. The 22 Dec photo showed a ~25px DP inside the VIP8
    // frame; under these constraints the DP must fill the whole
    // mic circle (47.6) and more, never shrink to the cell.
    const screenW = 390.0;
    const circleD = screenW * 0.122;
    const seatBoxW = circleD + 6;
    const seatBoxH = circleD + 2;
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: (screenW - 12) / 5,
              height: (screenW - 12) / 5 / 0.90,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: seatBoxW,
                    height: seatBoxH,
                    child: Center(
                      child: OverflowBox(
                        maxWidth: seatBoxW * 2.25,
                        maxHeight: seatBoxH + 76,
                        child: VipFrameOverlay(
                          tier: 8,
                          size: circleD * 1.18,
                          child: SizedBox(
                            width: circleD * 1.18,
                            height: circleD * 1.18,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final dp = tester.getSize(find.byType(FittedBox).first);
    expect(dp.width, greaterThan(circleD * 1.3));
    final art = tester.getSize(find.byType(Image));
    expect(art.width, greaterThan(circleD * 2.2));
  });

  testWidgets('VIP8 seat avatar not squeezed by golden ring path', (
    tester,
  ) async {
    // 22 Dec photo root cause: a VIP8 user with NO equipped frame
    // was wrapped in the seatBox-sized golden-ring container,
    // which shrank the frame art to the empty-seat circle and
    // the DP to ~0.7x mic. The seat must render the framed
    // avatar through the OverflowBox only.
    final source = File(
      'lib/views/room/room_screen.dart',
    ).readAsStringSync();
    expect(source, contains('user.vipTier == 0'));
    expect(source, contains('user.svipTier == 0'));
    expect(
      source,
      isNot(contains('framed: isCp || user.equippedSeatFrameId.isEmpty')),
    );
    const screenW = 390.0;
    const circleD = screenW * 0.122;
    const seatBoxW = circleD + 6;
    const seatBoxH = circleD + 2;
    final user = AppUser(
      id: 1,
      name: 'Zomeo user',
      level: 1,
      country: 'PK',
      bio: '',
      vipTier: 8,
      equippedSeatFrameId: 'some-seat-frame',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: (screenW - 12) / 5,
              height: (screenW - 12) / 5 / 0.90,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: seatBoxW,
                    height: seatBoxH,
                    child: Center(
                      child: OverflowBox(
                        maxWidth: seatBoxW * 2.25,
                        maxHeight: seatBoxH + 76,
                        child: AvatarWidget(
                          user: user,
                          size: circleD * 1.18,
                          framed: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byType(VipFrameOverlay), findsOneWidget);
    final dp = tester.getSize(find.byType(FittedBox).first);
    // DP poori mic se bari, frame ring mic border se bahar.
    expect(dp.width, greaterThan(circleD * 1.3));
    expect(
      tester.getSize(find.byType(Image)).width,
      greaterThan(circleD * 2.2),
    );
    // Unknown equipped id falls through to the VIP frame.
    final stale = AppUser(
      id: 2,
      name: 'Stale',
      level: 1,
      country: 'PK',
      bio: '',
      vipTier: 8,
      equippedFrameId: 'vip8-frame-old',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AvatarWidget(user: stale, size: 48, framed: true),
          ),
        ),
      ),
    );
    expect(find.byType(VipFrameOverlay), findsOneWidget);
    expect(find.byType(AnimatedDecorationFrame), findsNothing);
  });

  testWidgets('client frame whole inside box, DP centre below top', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: AnimatedDecorationFrame(
              frameId: 'malik-sab-frame',
              size: 92,
              animate: false,
              child: SizedBox(width: 92, height: 92),
            ),
          ),
        ),
      ),
    );
    final boxRect = tester.getRect(find.byType(AnimatedDecorationFrame));
    // DP sits in the hole, centre at/below box centre, not stuck
    // to the top of the frame.
    final dpRect = tester.getRect(find.byType(FittedBox).first);
    expect(dpRect.center.dy, greaterThanOrEqualTo(boxRect.center.dy - 6));
    expect(dpRect.width, greaterThan(108));
    final stacks = tester.widgetList<Stack>(
      find.descendant(
        of: find.byType(AnimatedDecorationFrame),
        matching: find.byType(Stack),
      ),
    );
    expect(stacks.first.clipBehavior, Clip.none);
  });

  testWidgets('equipped frame wins over SVIP, DP centre on hole centre', (
    tester,
  ) async {
    final user = AppUser(
      id: 1,
      name: 'Haroon',
      level: 1,
      country: 'PK',
      bio: '',
      equippedFrameId: 'owner-frame',
      vipTier: 8,
      svipTier: 5,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: AvatarWidget(user: user, size: 42, framed: true)),
        ),
      ),
    );
    // The equipped Owner frame shows, not the SVIP5 frame.
    expect(find.byType(AnimatedDecorationFrame), findsOneWidget);
    expect(find.byType(SvipFrameOverlay), findsNothing);
    final artRect = tester.getRect(find.byType(Image));
    final dpRect = tester.getRect(find.byType(FittedBox).first);
    // Owner hole centre measured from the art: (0.499, 0.487).
    expect(
      dpRect.center.dx,
      closeTo(artRect.left + artRect.width * 0.499, 1.5),
    );
    expect(
      dpRect.center.dy,
      closeTo(artRect.top + artRect.height * 0.487, 1.5),
    );
    expect(dpRect.width, greaterThan(49));
  });

  test('Ayome-style premium frames in store with geometry', () {
    for (final id in [
      'crimson-royal-frame',
      'violet-royal-frame',
      'emerald-dragon-frame',
    ]) {
      expect(AnimatedDecorationFrame.isSuppliedFrame(id), isTrue);
      final item = EconomyCatalog.storeItemById(id);
      expect(item, isNotNull);
      expect(item!.category, 'Frame');
      expect(
        EconomyCatalog.storeItemsFor('Frame').any((i) => i.id == id),
        isTrue,
      );
    }
  });

  test('avatar rendition is face-centred, sharp, not upscaled', () {
    const url =
        'https://res.cloudinary.com/lvjjcyef/image/upload/v1/zomeo/profiles/u1/dp.jpg';
    final out = CloudinaryService.sharpAvatarUrl(url);
    expect(out, contains('w_720,h_720,c_thumb,g_face,z_0.85'));
    expect(out, contains('q_100'));
    expect(
      CloudinaryService.sharpAvatarUrl('https://example.com/x.jpg'),
      'https://example.com/x.jpg',
    );
  });

  testWidgets('premium seat size VIP8 DP and frame are big', (tester) async {
    // Room seat passes 0.75 x 72 seat width = 54 avatar size.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: VipFrameOverlay(
              tier: 8,
              size: 54,
              child: SizedBox(width: 54, height: 54),
            ),
          ),
        ),
      ),
    );
    final dp = tester.getSize(find.byType(FittedBox).first);
    final art = tester.getSize(find.byType(Image));
    expect(dp.width, greaterThan(64));
    expect(art.width, greaterThan(86));
    final dpRect = tester.getRect(find.byType(FittedBox).first);
    final artRect = tester.getRect(find.byType(Image));
    expect(dpRect.center.dx, closeTo(artRect.center.dx, 1.5));
  });

  test('opus SDP tuned for clear voice', () {
    const sdp =
        'v=0\r\nm=audio 9 UDP/TLS/RTP/SAVPF 111\r\n'
        'a=rtpmap:111 opus/48000/2\r\n'
        'a=fmtp:111 minptime=10;useinbandfec=1\r\n';
    final out = VoiceService.enhanceOpusSdp(sdp);
    expect(out, contains('maxaveragebitrate=64000'));
    expect(out, contains('useinbandfec=1'));
    expect(out, contains('usedtx=0'));
    expect(out, contains('minptime=10'));
    expect('useinbandfec'.allMatches(out).length, 1);
    expect(VoiceService.enhanceOpusSdp('v=0'), 'v=0');
  });

  test('global gift banner big-gift threshold and freshness', () {
    expect(GlobalGiftBanner.minCoins, 1000);
    final fresh = GlobalGiftBanner.fromMap('b1', {
      'senderUid': 'a',
      'senderName': 'Ali',
      'recipientUid': 'b',
      'recipientName': 'Sara',
      'recipientZomeoId': '12345678',
      'giftId': 'rose',
      'giftName': 'Rose',
      'quantity': 2,
      'coins': 5000,
      'roomId': 'r1',
      'roomName': 'Sweet World',
      'roomNumber': '4906100',
      'createdAt': DateTime.now(),
    });
    expect(fresh.isFresh, isTrue);
    expect(fresh.recipientZomeoId, '12345678');
    final old = GlobalGiftBanner.fromMap('b2', {
      'senderUid': 'a',
      'senderName': 'Ali',
      'recipientUid': 'b',
      'recipientName': 'Sara',
      'giftId': 'rose',
      'giftName': 'Rose',
      'coins': 5000,
      'roomId': 'r1',
      'roomName': 'Sweet World',
      'createdAt': DateTime.now().subtract(const Duration(minutes: 5)),
    });
    expect(old.isFresh, isFalse);
  });
}
