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
    final baloo = FontLoader('Baloo2');
    baloo.addFont(rootBundle.load('assets/fonts/Baloo2-ExtraBold.ttf'));
    await baloo.load();
  });
  testWidgets('store frame grid renders frame only, no admin', (tester) async {
    const ids = [
      'ice-dragon-frame',
      'royal-crown-frame',
      'pagoda-dragon-frame',
      'white-fire-dragon-frame',
      'dragon-snake-frame',
      'pagoda-girl-frame',
      'twin-dragon-frame',
      'warrior-queen-frame',
      'mrs-joker-frame',
      'joker-frame',
      'malik-sab-frame',
      'mrs-malik-frame',
    ];
    expect(EconomyCatalog.storeItemsFor('Frame').length, 17);
    // Exact supplied 24 Dec frames: Store + My Dress (same list)
    // and manager panel grant grid (grantableItems).
    final rulesText = File('firestore.rules').readAsStringSync();
    for (final (id, price) in [
      ('black-gold-royal-frame', 11999),
      ('pink-pearl-royal-frame', 9999),
    ]) {
      expect(
        EconomyCatalog.storeItemsFor('Frame').any((i) => i.id == id),
        isTrue,
        reason: id,
      );
      expect(
        EconomyCatalog.grantableItems.any((i) => i.id == id),
        isTrue,
        reason: id,
      );
      expect(EconomyCatalog.storeItemById(id)?.price, price, reason: id);
      expect(AnimatedDecorationFrame.isSuppliedFrame(id), isTrue, reason: id);
      expect(File('assets/frames/$id.webp').lengthSync(), greaterThan(40000));
      expect(rulesText, contains("'$id': $price"), reason: id);
      expect(rulesText, contains("'$id': 'Frame'"), reason: id);
    }
    // CS / Owner / Official frames are panel grant only, never store.
    for (final id in [
      'cs-frame',
      'cs-leader-frame',
      'cs-host-frame',
      'owner-frame',
      'official-frame',
    ]) {
      expect(EconomyCatalog.storeItemById(id), isNotNull, reason: id);
      expect(
        EconomyCatalog.storeItemsFor('Frame').any((item) => item.id == id),
        isFalse,
        reason: id,
      );
      expect(AnimatedDecorationFrame.isSuppliedFrame(id), isTrue, reason: id);
      expect(File('assets/frames/$id.webp').lengthSync(), greaterThan(40000));
    }
    final rules = File('firestore.rules').readAsStringSync();
    for (final id in [
      'cs-frame',
      'cs-leader-frame',
      'cs-host-frame',
      'owner-frame',
      'official-frame',
    ]) {
      expect(rules, contains("'$id': 0"), reason: id);
    }
    // Supplied moving frame videos: Owner / Official / Global
    // Manager, panel grant only, never in the store.
    for (final id in [
      'owner-frame',
      'official-frame',
      'global-manager-frame',
    ]) {
      expect(AnimatedDecorationFrame.isMovingFrame(id), isTrue, reason: id);
      expect(
        AnimatedDecorationFrame.assetFor(id),
        'assets/frames/$id-moving.webp',
        reason: id,
      );
      expect(
        File('assets/frames/$id-moving.webp').lengthSync(),
        greaterThan(1000000),
        reason: id,
      );
      expect(
        EconomyCatalog.grantableItems.any((item) => item.id == id),
        isTrue,
        reason: id,
      );
      expect(
        EconomyCatalog.storeItemsFor('Frame').any((item) => item.id == id),
        isFalse,
        reason: id,
      );
    }
    expect(EconomyCatalog.storeItemById('golden-frame'), isNull);
    for (final id in ids) {
      final item = EconomyCatalog.storeItemById(id);
      expect(item, isNotNull, reason: id);
      expect(item!.category, 'Frame');
      expect(item.price, greaterThan(0));
    }
    final key = GlobalKey();
    tester.view.physicalSize = const Size(450, 760);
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
                      DecorationPreview(
                        item: EconomyCatalog.storeItemById(id)!,
                        animate: false,
                        sampleAvatar: const CircleAvatar(radius: 50),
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
        '/home/hatch/workspace/zomeo-store-frames-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });

  testWidgets('frames fit seat store and profile sizes', (tester) async {
    final key = GlobalKey();
    await tester.binding.setSurfaceSize(const Size(900, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Widget framed(String id, double size, String label) => Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedDecorationFrame(
          frameId: id,
          size: size,
          animate: false,
          child: CircleAvatar(
            radius: size / 2,
            backgroundColor: const Color(0xFF3B2A63),
            child: const Text(
              'H',
              style: TextStyle(fontFamily: 'Nunito', color: Colors.white),
            ),
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontFamily: 'Nunito', color: Colors.white),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: Container(
            color: const Color(0xFF17112B),
            child: Wrap(
              alignment: WrapAlignment.spaceEvenly,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                framed('warrior-queen-frame', 42, 'Seat 42'),
                framed('pagoda-girl-frame', 92, 'Profile 92'),
                framed('ice-dragon-frame', 92, 'Profile 92'),
                framed('twin-dragon-frame', 42, 'Seat 42'),
                framed('mrs-joker-frame', 42, 'Seat 42'),
                framed('mrs-joker-frame', 92, 'Profile 92'),
                framed('joker-frame', 42, 'Seat 42'),
                framed('joker-frame', 92, 'Profile 92'),
                framed('malik-sab-frame', 42, 'Seat 42'),
                framed('malik-sab-frame', 92, 'Profile 92'),
                framed('mrs-malik-frame', 92, 'Profile 92'),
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
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/home/hatch/workspace/zomeo-frames-context-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
