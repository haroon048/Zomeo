import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/widgets/decoration_frame.dart';

void main() {
  testWidgets('real cars seat frames mic waves preview', (tester) async {
    final items = [
      ...EconomyCatalog.storeItemsFor('Car'),
      ...EconomyCatalog.storeItemsFor('Seat Frame'),
      ...EconomyCatalog.storeItemsFor('Mic Wave'),
    ];
    expect(items.length, 17);
    final key = GlobalKey();
    tester.view.physicalSize = const Size(900, 1400);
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
              childAspectRatio: 0.82,
              children: [
                for (final item in items)
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DecorationPreview(
                        item: item,
                        animate: false,
                        sampleAvatar: const CircleAvatar(
                          radius: 27,
                          backgroundColor: Color(0xFF3B2A63),
                          child: Text('H'),
                        ),
                      ),
                      Text(
                        item.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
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
      () => Future<void>.delayed(const Duration(milliseconds: 900)),
    );
    await tester.pump();
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/home/hatch/workspace/zomeo-real-cars-seat-mic-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
