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
import 'package:zomeo/widgets/golden_id_badge.dart';
import 'package:zomeo/widgets/profile_badges.dart';
import 'package:zomeo/widgets/tag_glow.dart';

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

  testWidgets('SVIP/VIP seated tier wave moves only while speaking', (
    tester,
  ) async {
    Widget w({
      int vip = 0,
      int svip = 0,
      bool speaking = true,
      bool muted = false,
    }) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: TierMicWaveEffect(
            vipTier: vip,
            svipTier: svip,
            speaking: speaking,
            muted: muted,
            level: 0.8,
            size: 48,
          ),
        ),
      ),
    );

    // VIP1-8: exact supplied mic-wave art, animated transform.
    for (var tier = 1; tier <= 8; tier++) {
      await tester.pumpWidget(w(vip: tier));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(VipMicEffect), findsOneWidget);
      final image = tester.widget<Image>(find.byType(Image));
      expect(
        (image.image as AssetImage).assetName,
        VipStyle.micWaveAsset(tier),
      );
      final before = tester
          .widgetList<Transform>(find.byType(Transform))
          .map((t) => t.transform.storage.toString())
          .join();
      await tester.pump(const Duration(milliseconds: 300));
      final after = tester
          .widgetList<Transform>(find.byType(Transform))
          .map((t) => t.transform.storage.toString())
          .join();
      expect(after, isNot(before));
    }

    // SVIP1-5: animated tier wave; SVIP wins over VIP.
    for (var tier = 1; tier <= 5; tier++) {
      await tester.pumpWidget(w(vip: 8, svip: tier));
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(SvipMicEffect), findsOneWidget);
      expect(find.byType(VipMicEffect), findsNothing);
      final before = tester
          .widgetList<Transform>(find.byType(Transform))
          .map((t) => t.transform.storage.toString())
          .join();
      await tester.pump(const Duration(milliseconds: 300));
      final after = tester
          .widgetList<Transform>(find.byType(Transform))
          .map((t) => t.transform.storage.toString())
          .join();
      expect(after, isNot(before));
    }

    await tester.pumpWidget(w(vip: 8, svip: 3, speaking: false));
    expect(find.byType(VipMicEffect), findsNothing);
    expect(find.byType(SvipMicEffect), findsNothing);
    await tester.pumpWidget(w(vip: 8, svip: 3, muted: true));
    expect(find.byType(VipMicEffect), findsNothing);
    expect(find.byType(SvipMicEffect), findsNothing);

    // Room seat really uses it (not only the VIP-screen preview),
    // and the generic ring does not stack on top of it.
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room, contains('TierMicWaveEffect('));
    expect(room, contains('showTierWave'));
    expect(room, contains('speaking && !showWave && !showTierWave'));
  });

  test('vip assets paths per tier', () {
    for (var t = 1; t <= 8; t++) {
      expect(VipStyle.frameAsset(t), 'assets/vip/vip-$t-frame.webp');
      expect(VipStyle.tagAsset(t), 'assets/vip/vip-$t-tag.webp');
      expect(VipStyle.speakingAsset(t), 'assets/vip/vip-$t-speaking.webp');
      expect(VipStyle.bubbleAsset(t), 'assets/vip/vip-$t-bubble.webp');
      expect(VipStyle.micWaveAsset(t), 'assets/vip/vip-$t-micwave.webp');
      expect(File(VipStyle.bubbleAsset(t)).existsSync(), isTrue);
      expect(File(VipStyle.micWaveAsset(t)).existsSync(), isTrue);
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
              height: (screenW - 12) / 5 / 0.87,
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

  testWidgets('seat shows selected frame incl VIP, seat-crop sized', (
    tester,
  ) async {
    // Client confirm (22 Dec): whichever frame is selected in
    // the store shows on the mic seat, VIP/SVIP included.
    // Audit: VIP8 hole is 0.485 of the art, so hole = mic
    // circle made art 2.06x the circle (giant, overlapping).
    // Seat balance (Haroon photo 22 Dec, sides cut): window
    // widened to 1.46x circle, biggest art scaled down so
    // >=82% of its width shows; still inside the 1.59x cell
    // pitch with a gap, no overlap.
    final source = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(source, contains('seatMode: true'));
    expect(source, isNot(contains('showTierFrame: false')));
    final user = AppUser(
      id: 1,
      name: 'Zomeo user',
      level: 1,
      country: 'PK',
      bio: '',
      vipTier: 8,
      svipTier: 5,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AvatarWidget(
              user: user,
              size: 48,
              framed: true,
              seatMode: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(SvipFrameOverlay), findsOneWidget);
    final seatBox = tester.getSize(find.byType(SvipFrameOverlay));
    expect(seatBox.width, closeTo(48 * 1.46, 0.1));
    expect(seatBox.height, closeTo(48 * 1.34, 0.1));
    expect(seatBox.width, lessThan(48 * 1.59));
    // All seats framed: gap between neighbours on a 390px
    // phone (cell pitch 75.6, frame window ~69.5 at the real
    // 47.6 circle, gap ~6px), no overlap, and no inward
    // edge-seat shift pushing seat 11 into 12.
    expect(seatBox.width, lessThan((390 - 12) / 5 - 5));
    expect(source, isNot(contains('i % 5 == 0 ? 7')));
    // Seat DP fit (Haroon photo 24 Dec): DP is the full mic
    // circle (0.98x), frame ring on its border, face full-size
    // through the hole instead of sitting small inside it.
    final dp = tester.getSize(find.byType(FittedBox).first);
    expect(dp.width, closeTo(48 * 0.98, 0.5));
    // Equipped store frame wins on the seat, same window.
    final seated = AppUser(
      id: 1,
      name: 'Zomeo user',
      level: 1,
      country: 'PK',
      bio: '',
      vipTier: 8,
      svipTier: 5,
      equippedFrameId: 'owner-frame',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AvatarWidget(
              user: seated,
              size: 48,
              framed: true,
              seatMode: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedDecorationFrame), findsOneWidget);
    expect(find.byType(SvipFrameOverlay), findsNothing);
    final frameBox = tester.getSize(find.byType(AnimatedDecorationFrame));
    expect(frameBox.width, closeTo(48 * 1.46, 0.1));
    // ID/profile keeps the full uncropped frame.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: AvatarWidget(user: user, size: 92, framed: true)),
        ),
      ),
    );
    expect(find.byType(SvipFrameOverlay), findsOneWidget);
    expect(
      tester.getSize(find.byType(SvipFrameOverlay)).width,
      closeTo(92 * 1.62, 0.1),
    );
  });

  testWidgets('seat crop window reaches up so crown shows whole', (
    tester,
  ) async {
    // Haroon photo 22 Dec: seat size sahi ho gaya but frame upar
    // se kata hua tha. The centred 1.34x crop window reached
    // only 0.67x circle above the hole, cutting the VIP8 crown
    // (top ~1.00x above hole centre) flat. Window now reaches
    // 1.00x up, stays 0.67x down (name safe), and neither the
    // layout box nor the DP grows.
    for (final frame in [
      const VipFrameOverlay(
        tier: 8,
        size: 48,
        seatMode: true,
        child: SizedBox(width: 48, height: 48),
      ),
      const SvipFrameOverlay(
        tier: 5,
        size: 48,
        seatMode: true,
        child: SizedBox(width: 48, height: 48),
      ),
      const AnimatedDecorationFrame(
        frameId: 'owner-frame',
        size: 48,
        seatMode: true,
        child: SizedBox(width: 48, height: 48),
      ),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Center(child: frame)),
        ),
      );
      final box = tester.getSize(find.byType(frame.runtimeType));
      expect(box.width, closeTo(48 * 1.46, 0.1));
      expect(box.height, closeTo(48 * 1.34, 0.1));
      final dpRect = tester.getRect(find.byType(FittedBox).first);
      // DP = hole: full circle on small-hole frames, >=0.85x
      // circle on the biggest (VIP8/SVIP5) after the balance
      // scale-down, so the face stays big and clear.
      expect(dpRect.width, greaterThanOrEqualTo(48 * 0.85));
      expect(dpRect.width, lessThanOrEqualTo(48.1));
      final clipRect = tester.getRect(find.byType(ClipRRect).first);
      expect(clipRect.width, closeTo(48 * 1.46, 0.1));
      // Crown room above the hole centre, banner room below it.
      expect(dpRect.center.dy - clipRect.top, closeTo(48 * 1.00, 0.1));
      expect(clipRect.bottom - dpRect.center.dy, closeTo(48 * 0.67, 0.1));
    }
    // First-row crowns paint above the grid instead of being
    // cut by the GridView viewport clip.
    final source = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(source, contains('clipBehavior: Clip.none'));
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

  testWidgets('all VIP/SVIP seat frames whole-looking, gap, DP clear', (
    tester,
  ) async {
    // Simulation at the real 390px seat: circle 47.6, pitch
    // 75.6. Every tier: window 1.46x circle (gap ~6px, no
    // overlap), at least 82% of the art width inside the
    // window (sides not cut flat), DP >= 0.85x circle.
    const circle = 390 * 0.122;
    final frames = <Widget>[
      for (var t = 1; t <= 8; t++)
        VipFrameOverlay(
          tier: t,
          size: circle,
          seatMode: true,
          child: const SizedBox(width: circle, height: circle),
        ),
      for (var t = 1; t <= 5; t++)
        SvipFrameOverlay(
          tier: t,
          size: circle,
          seatMode: true,
          child: const SizedBox(width: circle, height: circle),
        ),
    ];
    for (final frame in frames) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Center(child: frame)),
        ),
      );
      final clip = tester.getSize(find.byType(ClipRRect).first);
      expect(clip.width, closeTo(circle * 1.46, 0.1));
      expect(clip.width, lessThan((390 - 12) / 5 - 5));
      final art = tester.getSize(find.byType(Image).first);
      expect(clip.width / art.width, greaterThanOrEqualTo(0.82));
      final dp = tester.getSize(find.byType(FittedBox).first);
      expect(dp.width, greaterThanOrEqualTo(circle * 0.85));
    }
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

  testWidgets('profile frame whole in box, DP centre on hole centre', (
    tester,
  ) async {
    // Haroon photo 22 Dec: mic seat set ho gaya, profile par
    // frame sar ke upar aa raha tha, frame ke upar frame nahi.
    // Profile art was 2.06x size (box 1.62x) and DP 1.22x the
    // hole, covering the ring. Profile mode: whole frame in
    // the box, DP = hole x1.02 centred on the hole. Seat mode
    // is untouched (covered by the seat tests above).
    for (final (frame, cx, cy, ringD) in [
      (
        const VipFrameOverlay(
          tier: 8,
          size: 104,
          profileMode: true,
          child: SizedBox(width: 104, height: 104),
        ),
        0.499,
        0.492,
        0.485,
      ),
      (
        const SvipFrameOverlay(
          tier: 5,
          size: 104,
          profileMode: true,
          child: SizedBox(width: 104, height: 104),
        ),
        0.497,
        0.478,
        0.508,
      ),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Center(child: frame)),
        ),
      );
      final box = tester.getRect(find.byType(frame.runtimeType));
      expect(box.width, closeTo(104 * 1.62, 0.1));
      final art = tester.getRect(find.byType(Image));
      // Poora frame box ke andar, cut nahi.
      expect(art.left, greaterThanOrEqualTo(box.left - 0.1));
      expect(art.top, greaterThanOrEqualTo(box.top - 0.1));
      expect(art.right, lessThanOrEqualTo(box.right + 0.1));
      expect(art.bottom, lessThanOrEqualTo(box.bottom + 0.1));
      expect(art.width, closeTo(box.width, 0.1));
      final dp = tester.getRect(find.byType(FittedBox).first);
      // DP hole jitni (x1.02), ring ko cover nahi karti, aur
      // DP centre bilkul hole centre par.
      expect(dp.width, closeTo(art.width * ringD * 1.02, 0.5));
      expect(dp.center.dx, closeTo(art.left + cx * art.width, 0.5));
      expect(dp.center.dy, closeTo(art.top + cy * art.height, 0.5));
    }
    // Equipped store frame on profile: same whole-frame fit.
    final user = AppUser(
      id: 1,
      name: 'Zomeo user',
      level: 1,
      country: 'PK',
      bio: '',
      vipTier: 8,
      equippedFrameId: 'owner-frame',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: AvatarWidget(
              user: user,
              size: 104,
              framed: true,
              profileMode: true,
            ),
          ),
        ),
      ),
    );
    expect(find.byType(AnimatedDecorationFrame), findsOneWidget);
    final box = tester.getRect(find.byType(AnimatedDecorationFrame));
    final art = tester.getRect(find.byType(Image));
    expect(art.left, greaterThanOrEqualTo(box.left - 0.1));
    expect(art.top, greaterThanOrEqualTo(box.top - 0.1));
    expect(art.right, lessThanOrEqualTo(box.right + 0.1));
    expect(art.bottom, lessThanOrEqualTo(box.bottom + 0.1));
    final dp = tester.getRect(find.byType(FittedBox).first);
    // Owner geometry: hole centre (0.499, 0.487), radius 0.326.
    expect(dp.width, closeTo(art.width * 2 * 0.326 * 1.02, 0.5));
    expect(dp.center.dx, closeTo(art.left + 0.499 * art.width, 0.5));
    expect(dp.center.dy, closeTo(art.top + 0.487 * art.height, 0.5));
  });

  testWidgets('profile/Me DP no extra zoom, face stays in hole', (
    tester,
  ) async {
    // Haroon photos 22 + 24 Dec: VIP8 hole mein sirf
    // chin/chest dikh raha tha, seat par sar crown se cut tha.
    // Cloudinary face thumbnail ke upar 1.5x zoom dobara lag
    // raha tha. Ab har jagah scale 1.0, poora face fit.
    final user = AppUser(
      id: 1,
      name: 'Farhan',
      level: 1,
      country: 'PK',
      bio: '',
      vipTier: 8,
      avatarUrl:
          'https://res.cloudinary.com/lvjjcyef/image/upload/v1/zomeo/profiles/u/dp.jpg',
    );
    for (final (profile, want) in [(true, 1.0), (false, 1.0)]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AvatarWidget(
                user: user,
                size: 104,
                framed: true,
                profileMode: profile,
              ),
            ),
          ),
        ),
      );
      final t = tester.widget<Transform>(find.byType(Transform).first);
      expect(t.transform.storage[0], closeTo(want, 0.001));
    }
  });

  testWidgets('tags and ID badge halka blink/glow karte hain', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              VipBadge(tier: 8),
              RoleTagPill(label: 'Owner'),
              GoldenIdBadge(id: '1001'),
              RoyalIdBadge(id: '1001', width: 180),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(TagGlow), findsNWidgets(4));
    final before = tester
        .widgetList<Opacity>(find.byType(Opacity))
        .map((o) => o.opacity)
        .toList();
    await tester.pump(const Duration(milliseconds: 900));
    final after = tester
        .widgetList<Opacity>(find.byType(Opacity))
        .map((o) => o.opacity)
        .toList();
    expect(after, isNot(equals(before)));
    for (final o in after) {
      expect(o, inInclusiveRange(0.9, 1.0));
    }
  });
}
