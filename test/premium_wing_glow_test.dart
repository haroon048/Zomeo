import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/profile_badges.dart';
import 'package:zomeo/widgets/tag_glow.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  testWidgets('all tags shine with animated wing glow by default', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              LevelPill(level: 25),
              CharmPill(value: 25),
              VipBadge(tier: 8),
              SvipBadge(tier: 5),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final glows = tester.widgetList<TagGlow>(find.byType(TagGlow)).toList();
    expect(glows.length, greaterThanOrEqualTo(4));
    expect(glows.every((g) => g.shine && g.wings), isTrue);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('store VIP and SVIP frames carry premium wing glow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              AnimatedDecorationFrame(
                frameId: 'joker-frame',
                size: 64,
                child: CircleAvatar(radius: 32),
              ),
              VipFrameOverlay(
                tier: 8,
                size: 64,
                child: CircleAvatar(radius: 32),
              ),
              SvipFrameOverlay(
                tier: 5,
                size: 64,
                child: CircleAvatar(radius: 32),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<PremiumWingGlowPainter>()
        .toList();
    expect(painters.length, greaterThanOrEqualTo(3));
  });
}
