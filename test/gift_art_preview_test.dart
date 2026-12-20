import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/widgets/gift_art.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Nunito');
    loader.addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await loader.load();
  });

  testWidgets('every gift renders its own art and preview grid', (
    tester,
  ) async {
    final seen = <String>{};
    final gifts = EconomyCatalog.gifts.where((g) => seen.add(g.id)).toList();
    expect(gifts.length, greaterThan(40));
    tester.view.physicalSize = const Size(900, 1780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFF0D1226),
          body: RepaintBoundary(
            key: key,
            child: Container(
              color: const Color(0xFF0D1226),
              padding: const EdgeInsets.all(16),
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  childAspectRatio: 0.82,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: gifts.length,
                itemBuilder: (_, i) => Column(
                  children: [
                    GiftArt(gift: gifts[i], size: 86),
                    Text(
                      gifts[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Nunito',
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      for (final g in gifts) {
        await precacheImage(
          AssetImage('assets/gifts/${g.id}.webp'),
          tester.element(find.byType(MaterialApp)),
        );
      }
    });
    await tester.pump();
    expect(find.byType(GiftArt), findsWidgets);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.4);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-gift-icons-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
