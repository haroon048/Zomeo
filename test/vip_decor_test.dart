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
}
