import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/profile_badges.dart';
import 'package:zomeo/widgets/tag_glow.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  testWidgets('tags shine and glow with no added wings', (tester) async {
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
    expect(glows.every((g) => g.shine), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('store VIP and SVIP frames have no wing glow painter', (
    tester,
  ) async {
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
    expect(tester.takeException(), isNull);
    // The drawn wing overlays are removed everywhere; supplied
    // frame artwork (which may itself contain wings) is untouched.
    for (final path in [
      'lib/widgets/tag_glow.dart',
      'lib/widgets/decoration_frame.dart',
      'lib/widgets/vip_decor.dart',
      'lib/widgets/profile_badges.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('PremiumWingGlowPainter')), reason: path);
      expect(source, isNot(contains('_TagWingPainter')), reason: path);
      expect(source, isNot(contains('_DragonWingsFirePainter')), reason: path);
      expect(source, isNot(contains('_ProfileWingGlowPainter')), reason: path);
    }
  });

  testWidgets('profile tags keep a clear gap badge to family', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 800,
              child: ProfileTags(
                level: 18,
                charm: 29,
                familyName: 'Sweet Family',
                alignment: WrapAlignment.start,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final wrap = tester.widget<Wrap>(find.byType(Wrap));
    expect(wrap.spacing, 10);
    expect(wrap.runSpacing, 8);
    final badge = tester.getRect(
      find.bySemanticsLabel('Receiving milestone LV20 badge'),
    );
    final family = tester.getRect(find.byType(FamilyPill));
    expect(family.left - badge.right, greaterThanOrEqualTo(6));
    expect(tester.takeException(), isNull);
  });
}
