import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/vip_decor.dart';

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
      expect(dp.width, greaterThan(36));
      // Frame art is capped so wings/banner do not cover the seat
      // name, static (no scale animation resampling it into blur
      // or shifting the hole off the DP) and full-res (no
      // cacheWidth pre-shrink softening the 720px art).
      final art = find.byType(Image);
      expect(tester.getSize(art).width, lessThanOrEqualTo(48 * 1.62 + 0.5));
      expect(
        find.ancestor(of: art, matching: find.byType(Transform)),
        findsNothing,
      );
      expect(tester.widget<Image>(art).image, isA<AssetImage>());
    }
  });
}
