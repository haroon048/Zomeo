import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/widgets/entry_effect.dart';

void main() {
  setUpAll(() async {
    for (final entry in {
      'Baloo2': ['Baloo2-Bold', 'Baloo2-ExtraBold'],
      'Nunito': ['Nunito-Regular', 'Nunito-Bold', 'Nunito-ExtraBold'],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        loader.addFont(rootBundle.load('assets/fonts/$name.ttf'));
      }
      await loader.load();
    }
  });

  test('seven entry effects in catalog with rules sync', () {
    final entries = EconomyCatalog.storeItemsFor('Entry');
    expect(entries.length, 7);
    expect(
      entries.map((e) => e.id),
      containsAll([
        'entry-pink-crystal-castle',
        'entry-red-palace-racer',
        'entry-golden-dragon-clouds',
        'entry-red-dragon-throne',
        'entry-royal-gold-vault',
        'entry-purple-crystal-moon-racer',
        'entry-golden-dragon-coins',
      ]),
    );
    final rules = File('firestore.rules').readAsStringSync();
    for (final item in entries) {
      expect(item.equipField, 'equippedEntryId');
      expect(item.price, greaterThan(0));
      expect(rules, contains("'${item.id}': ${item.price}"));
      expect(rules, contains("'${item.id}': '${item.name}'"));
      expect(rules, contains("'${item.id}': 'Entry'"));
    }
    expect(rules, contains("'equippedEntryId'"));
  });

  testWidgets('entry overlay shows name and skips on tap', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: EntryEffectOverlay(
          effectId: 'entry-golden-dragon-coins',
          name: 'Haroon',
          avatarUrl: '',
          onDone: () => done = true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Haroon entered the room'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('entry effects preview renders all themes', (tester) async {
    tester.view.physicalSize = const Size(860, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final key = GlobalKey();
    final entries = EconomyCatalog.storeItemsFor('Entry');
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: Container(
            color: const Color(0xFF160233),
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Zomeo Entry Effects',
                  style: AppTheme.display(28)
                      .copyWith(color: const Color(0xFFFFD54F)),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 3,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.18,
                    children: [
                      for (final item in entries)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              EntryEffectPreview(effectId: item.id),
                              Positioned(
                                left: 10,
                                right: 10,
                                bottom: 8,
                                child: Text(
                                  '${item.name} · ${item.price}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    13,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('../zomeo-entry-effects-preview.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    });
  });

  testWidgets('entry overlay full screen preview renders', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: EntryEffectOverlay(
            effectId: 'entry-golden-dragon-coins',
            name: 'Haroon',
            avatarUrl: '',
            onDone: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2600));
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('../zomeo-entry-overlay-preview.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
