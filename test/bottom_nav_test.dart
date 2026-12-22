import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/bottom_nav.dart';

void main() {
  for (final width in [320.0, 360.0, 412.0]) {
    testWidgets('bottom nav aligned at $width', (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      var tapped = -1;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: BottomNav(
              index: 2,
              unread: 120,
              onTap: (i) => tapped = i,
              onCreate: () {},
            ),
          ),
        ),
      );
      for (final label in ['Home', 'Live', 'Ranking', 'Chat', 'Profile']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('99+'), findsOneWidget);
      expect(tester.takeException(), isNull);
      final centers = [
        for (final label in ['Home', 'Live', 'Ranking', 'Chat', 'Profile'])
          tester.getCenter(find.text(label)).dx,
      ];
      final gaps = [
        for (var i = 1; i < centers.length; i++) centers[i] - centers[i - 1],
      ];
      for (final gap in gaps) {
        expect(gap, closeTo(gaps.first, 0.5));
      }
      final labelYs = [
        for (final label in ['Home', 'Live', 'Ranking', 'Chat', 'Profile'])
          tester.getCenter(find.text(label)).dy,
      ];
      for (final y in labelYs) {
        expect(y, closeTo(labelYs.first, 0.5));
      }
      await tester.tap(find.text('Ranking'));
      expect(tapped, 2);
    });
  }
}
