import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/widgets/decoration_frame.dart';

void main() {
  setUpAll(() async {
    final loader = FontLoader('Nunito');
    loader.addFont(rootBundle.load('assets/fonts/Nunito-Bold.ttf'));
    await loader.load();
  });
  testWidgets('nine premium frames render', (tester) async {
    const ids = [
      'ice-dragon-frame',
      'royal-crown-frame',
      'pagoda-dragon-frame',
      'white-fire-dragon-frame',
      'admin-dragon-frame',
      'dragon-snake-frame',
      'pagoda-girl-frame',
      'twin-dragon-frame',
      'warrior-queen-frame',
    ];
    for (final id in ids) {
      final item = EconomyCatalog.storeItemById(id);
      expect(item, isNotNull, reason: id);
      expect(item!.category, 'Frame');
      expect(item.price, greaterThan(0));
    }
    final key = GlobalKey();
    tester.view.physicalSize = const Size(900, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: Container(
            color: const Color(0xFF17112B),
            child: GridView.count(
              crossAxisCount: 3,
              children: [
                for (final id in ids)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedDecorationFrame(
                        frameId: id,
                        size: 110,
                        animate: false,
                        child: const CircleAvatar(
                          radius: 55,
                          backgroundColor: Color(0xFF3B2A63),
                          child: Text(
                            'H',
                            style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 44,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        EconomyCatalog.storeItemById(id)!.name,
                        style: const TextStyle(
                          fontFamily: 'Nunito',
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 800)),
    );
    await tester.pump();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/home/hatch/workspace/zomeo-premium-frames9-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
