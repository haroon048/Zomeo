import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/bottom_nav.dart';

void main() {
  const labels = ['Home', 'Game', 'Create', 'Message', 'Me'];
  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('bottom nav aligned at $width', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      var tapped = -1;
      var created = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BottomNav(
              index: 4,
              unread: 120,
              onTap: (i) => tapped = i,
              onCreate: () => created++,
            ),
          ),
        ),
      );
      for (final label in labels) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Live'), findsNothing);
      expect(find.text('Ranking'), findsNothing);
      expect(find.text('99+'), findsOneWidget);
      final assets = tester
          .widgetList<Image>(find.byType(Image))
          .map((image) => (image.image as AssetImage).assetName)
          .toList();
      expect(assets, [
        'assets/icons/nav-home.webp',
        'assets/icons/nav-game.webp',
        'assets/icons/nav-create.webp',
        'assets/icons/nav-message.webp',
        'assets/icons/nav-me.webp',
      ]);
      expect(tester.takeException(), isNull);
      final centers = [
        for (final label in labels) tester.getCenter(find.text(label)).dx,
      ];
      final gaps = [
        for (var i = 1; i < centers.length; i++) centers[i] - centers[i - 1],
      ];
      for (final gap in gaps) {
        expect(gap, closeTo(gaps.first, 0.5));
      }
      final labelYs = [
        for (final label in labels) tester.getCenter(find.text(label)).dy,
      ];
      for (final y in labelYs) {
        expect(y, closeTo(labelYs.first, 0.5));
      }
      await tester.tap(find.text('Message'));
      expect(tapped, 3);
      await tester.tap(find.text('Game'));
      expect(tapped, 1);
      await tester.tap(find.text('Create'));
      expect(created, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
