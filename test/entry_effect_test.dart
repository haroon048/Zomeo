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

  test('only two video entry effects in catalog with rules sync', () {
    final entries = EconomyCatalog.storeItemsFor('Entry');
    expect(entries.length, 2);
    expect(
      entries.map((e) => e.id),
      containsAll(['entry-dancing-cat-princess', 'entry-rose-cat']),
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

  test('VIP 1-8 entries are supplied videos, old images replaced', () {
    expect(VipEntryEffect.hasVideoEntry(1), isTrue);
    expect(VipEntryEffect.hasVideoEntry(2), isTrue);
    for (var level = 3; level <= 8; level++) {
      expect(VipEntryEffect.hasVideoEntry(level), isTrue);
      expect(EntryEffectOverlay.isVideoEntry('vip-entry-$level'), isTrue);
      expect(File('assets/entries/vip-entry-$level.mp4').existsSync(), isTrue);
      expect(File('assets/entries/vip-entry-$level.jpg').existsSync(), isTrue);
      expect(File('assets/entries/vip-entry-$level.png').existsSync(), isFalse);
      expect(
        VipEntryEffect.assetFor(level),
        'assets/entries/vip-entry-$level.jpg',
      );
      // Phone-friendly encode even for the ~12s clips.
      expect(
        File('assets/entries/vip-entry-$level.mp4').lengthSync(),
        lessThan(6 * 1024 * 1024),
      );
    }
    expect(VipEntryEffect.hasVideoEntry(9), isFalse);
    expect(EntryEffectOverlay.isVideoEntry('vip-entry-1'), isTrue);
    expect(File('assets/entries/vip-entry-1.mp4').existsSync(), isTrue);
    expect(File('assets/entries/vip-entry-1.jpg').existsSync(), isTrue);
    expect(File('assets/entries/vip-entry-1.png').existsSync(), isFalse);
    expect(VipEntryEffect.assetFor(1), 'assets/entries/vip-entry-1.jpg');
    expect(EntryEffectOverlay.isVideoEntry('vip-entry-2'), isTrue);
    expect(File('assets/entries/vip-entry-2.mp4').existsSync(), isTrue);
    expect(File('assets/entries/vip-entry-2.jpg').existsSync(), isTrue);
    expect(File('assets/entries/vip-entry-2.png').existsSync(), isFalse);
    expect(VipEntryEffect.assetFor(2), 'assets/entries/vip-entry-2.jpg');
    expect(
      VipEntryEffect.durationFor(2),
      greaterThan(const Duration(seconds: 6)),
    );
    expect(
      VipEntryEffect.durationFor(1),
      greaterThan(const Duration(seconds: 6)),
    );
  });

  testWidgets('VIP 1 entry shows username and skips on tap', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: VipEntryEffect(
          level: 1,
          name: 'Haroon',
          onDone: () => done = true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Haroon entered the room'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('VIP 1 video wins over SVIP card, no card shown', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: VipEntryEffect(
          level: 1,
          svipLevel: 5,
          name: 'Haroon',
          onDone: () {},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(EntryEffectOverlay), findsOneWidget);
    expect(find.text('SVIP 5'), findsNothing);
    expect(find.text('Haroon entered the room'), findsOneWidget);
    // Phone-friendly encode: 1080p/8.9Mbps stalled on device.
    expect(
      File('assets/entries/vip-entry-1.mp4').lengthSync(),
      lessThan(3 * 1024 * 1024),
    );
  });

  testWidgets('VIP 2 video wins over SVIP card, no card shown', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: VipEntryEffect(
          level: 2,
          svipLevel: 5,
          name: 'Haroon',
          onDone: () => done = true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(EntryEffectOverlay), findsOneWidget);
    expect(find.text('SVIP 5'), findsNothing);
    expect(find.text('Haroon entered the room'), findsOneWidget);
    // Phone-friendly encode, same budget as the VIP 1 video.
    expect(
      File('assets/entries/vip-entry-2.mp4').lengthSync(),
      lessThan(3 * 1024 * 1024),
    );
    await tester.tap(find.text('Skip'));
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('VIP 8 video wins over SVIP card, no card shown', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: VipEntryEffect(
          level: 8,
          svipLevel: 5,
          name: 'Haroon',
          onDone: () {},
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(EntryEffectOverlay), findsOneWidget);
    expect(find.text('SVIP 5'), findsNothing);
    expect(find.text('Haroon entered the room'), findsOneWidget);
  });

  testWidgets('entry overlay shows name and skips on tap', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: EntryEffectOverlay(
          effectId: 'entry-rose-cat',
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
                  style: AppTheme.display(
                    28,
                  ).copyWith(color: const Color(0xFFFFD54F)),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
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
      await File(
        '../zomeo-entry-effects-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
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
            effectId: 'entry-rose-cat',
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
      await File(
        '../zomeo-entry-overlay-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
