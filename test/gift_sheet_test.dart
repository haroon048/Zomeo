import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/error_text.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/room/gift_sheet.dart';

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    final iconFile = File(
      '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFile.existsSync()) {
      icons.addFont(
        Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
      );
      await icons.load();
    }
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

  test('gift catalog matches Ayome Popular names and prices', () {
    expect(EconomyCatalog.giftById('lucky-clover')?.price, 50);
    expect(EconomyCatalog.giftById('starry-glimmer')?.price, 200);
    expect(EconomyCatalog.giftById('purrfect-romance')?.price, 7777);
    expect(EconomyCatalog.giftById('dolphin-waltz')?.price, 62222);
    expect(EconomyCatalog.giftById('lion')?.badge, 'Effect');
    final categories = EconomyCatalog.gifts.map((g) => g.category).toSet();
    expect(
      categories,
      containsAll(['Popular', 'Lucky', 'Couple', 'RelationShip']),
    );
    final rules = File('firestore.rules').readAsStringSync();
    for (final gift in EconomyCatalog.gifts) {
      expect(rules, contains("'${gift.id}': ${gift.price}"));
    }
  });

  testWidgets('gift panel renders Ayome style and preview', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    state.roomMembers = [
      const RoomMember(
        uid: 'u5',
        nickname: 'Maha',
        country: 'Pakistan',
        level: 5,
        role: 'member',
        seatIndex: 4,
        muted: false,
        online: true,
      ),
      const RoomMember(
        uid: 'u6',
        nickname: 'Farhan',
        country: 'Pakistan',
        level: 3,
        role: 'member',
        seatIndex: 5,
        muted: false,
        online: true,
      ),
    ];
    final key = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            backgroundColor: const Color(0xFF241243),
            body: Align(
              alignment: Alignment.bottomCenter,
              child: RepaintBoundary(
                key: key,
                child: const GiftSheet(targetUid: 'u5', targetName: 'Maha'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Lucky'), findsWidgets);
    expect(find.text('Couple'), findsOneWidget);
    expect(find.text('RelationShip'), findsOneWidget);
    expect(find.text('Lucky clover'), findsOneWidget);
    expect(find.text('Send'), findsOneWidget);
    expect(find.text('Whole room'), findsOneWidget);
    expect(find.textContaining('Exp lefts'), findsOneWidget);
    await tester.tap(find.text('Lucky clover'));
    await tester.pump();
    expect(state.selectedGiftIndex, 0);

    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-gift-panel-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });

  test('permission denied never reaches the user raw', () {
    final text = friendlyErrorText(
      'Gift could not be sent',
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'PERMISSION_DENIED: Missing or insufficient permissions.',
      ),
    );
    expect(text, isNot(contains('PERMISSION_DENIED')));
    expect(text, isNot(contains('cloud_firestore')));
    expect(text, contains('try again'));
    expect(text, isNot(contains('App update')));
    expect(text, isNot(contains('login')));
  });
}
