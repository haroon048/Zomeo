import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/profile/medal_gallery_screen.dart';

const _medals = [
  'first-gift',
  'gift-receiver',
  'generous-gifter',
  'room-star',
  'voice-starter',
  'voice-king',
  'family-member',
  'social-star',
  'collector',
  'daily-check-in',
  'level-up',
  'bean-earner',
];

void main() {
  test('exact supplied 12 premium medal artworks are installed', () {
    for (final name in _medals) {
      final file = File('assets/cards/medal-$name.png');
      expect(file.existsSync(), isTrue, reason: name);
      expect(file.lengthSync(), greaterThan(100000), reason: name);
      // Every medal shares one normalized canvas/centre so the gold
      // frames align in the grid (PNG IHDR width/height at bytes 16-24).
      final bytes = file.readAsBytesSync();
      int be32(int offset) =>
          (bytes[offset] << 24) |
          (bytes[offset + 1] << 16) |
          (bytes[offset + 2] << 8) |
          bytes[offset + 3];
      expect(be32(16), 440, reason: '$name width');
      expect(be32(20), 524, reason: '$name height');
    }
  });

  testWidgets('big exact medals, no box, gold names on red silk', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const MedalGalleryScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Medal gallery'), findsOneWidget);
    expect(find.text('0 of 12 medals earned'), findsOneWidget);
    for (final name in [
      'First Gift',
      'Gift Receiver',
      'Generous Gifter',
      'Room Star',
      'Voice Starter',
      'Voice King',
      'Family Member',
      'Social Star',
      'Collector',
      'Daily Check-in',
      'Level Up',
      'Bean Earner',
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => image.image)
        .whereType<AssetImage>()
        .map((image) => image.assetName)
        .where((name) => name.contains('medal-'))
        .toList();
    expect(
      assets,
      _medals.map((name) => 'assets/cards/medal-$name.png').toList(),
    );
    expect(find.byIcon(Icons.lock), findsNothing);
    expect(find.text('Locked'), findsNothing);
    expect(find.text('Earned'), findsNothing);
    expect(find.byType(Chip), findsNothing);
    expect(find.byType(Card), findsNothing);
    expect(find.byType(ClipRRect), findsNothing);
    final firstName = tester.widget<Text>(find.text('First Gift'));
    expect(firstName.style?.fontFamily, 'serif');
    expect(firstName.style?.color, const Color(0xFFD8B45E));
    final medalImages = tester
        .widgetList<Image>(find.byType(Image))
        .where((image) => image.fit == BoxFit.contain);
    expect(medalImages.length, 12);
    expect(tester.takeException(), isNull);
  });
}
