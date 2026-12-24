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
      final file = File('assets/cards/medal-$name.jpg');
      expect(file.existsSync(), isTrue, reason: name);
      expect(file.lengthSync(), greaterThan(30000), reason: name);
    }
  });

  testWidgets('medal gallery shows exact medals without chips or cards', (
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
      _medals.map((name) => 'assets/cards/medal-$name.jpg').toList(),
    );
    expect(find.byIcon(Icons.lock), findsNothing);
    expect(find.text('Locked'), findsNothing);
    expect(find.text('Earned'), findsNothing);
    expect(find.byType(Chip), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
