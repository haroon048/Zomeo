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
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/error_text.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/room/gift_sheet.dart';
import 'package:zomeo/widgets/avatar_widget.dart';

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
      expect(rules, contains("'${gift.id}':${gift.price}"));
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
    // No wallet loaded in this test: neutral loading header,
    // never a guessed Lv.0 Exp bar.
    expect(find.text('Sending level loading...'), findsOneWidget);
    expect(find.textContaining('Exp remaining'), findsNothing);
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

  testWidgets('gift panel shows exact level Exp remaining and next level', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    state.authUid = 'me';
    state.wallet = const WalletModel(
      uid: 'me',
      nickname: 'Haroon',
      country: 'PK',
      level: 1,
      coins: 100000,
      beans: 0,
      totalGiftSent: 12000,
      totalGiftReceived: 0,
      lastDailyCheckInDate: '',
    );
    state.roomMembers = [
      const RoomMember(
        uid: 'me',
        nickname: 'Haroon',
        country: 'PK',
        level: 1,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GiftSheet(targetUid: 'me', targetName: 'Haroon'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('SENDING LEVEL'), findsOneWidget);
    expect(find.text('Lv.0'), findsOneWidget);
    expect(find.text('NEXT LEVEL'), findsOneWidget);
    expect(find.text('Lv.1'), findsOneWidget);
    expect(find.text('12,000 / 30,000 Exp'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('18,000 Exp remaining'), findsOneWidget);

    await tester.tap(find.text('Lucky clover'));
    await tester.pump();
    expect(
      find.text('+50 Exp from this gift  •  17,950 Exp remaining after gift'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('alone seated: self gift and whole room are allowed', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    state.authUid = 'me';
    state.wallet = const WalletModel(
      uid: 'me',
      nickname: 'Haroon',
      country: 'PK',
      level: 1,
      coins: 100000,
      beans: 0,
      totalGiftSent: 0,
      totalGiftReceived: 0,
      lastDailyCheckInDate: '',
    );
    state.roomMembers = [
      const RoomMember(
        uid: 'me',
        nickname: 'Haroon',
        country: 'PK',
        level: 1,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GiftSheet(targetUid: 'me', targetName: 'Haroon'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    // Whole room is offered even when alone, and self is a recipient.
    expect(find.text('Whole room'), findsOneWidget);
    expect(find.text('Haroon (You)'), findsWidgets);
    await tester.tap(find.text('Lucky clover'));
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    // Self-gifting must not be blocked. The send itself cannot finish
    // here (no room/profile in the test), but the old "no one else"
    // message must never appear.
    expect(find.textContaining('No one else is seated'), findsNothing);
    expect(find.textContaining('No one is seated'), findsNothing);
    // Sheet closed on tap; let the background error message expire.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('personal gift needs no room or seat', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    state.authUid = 'me';
    state.wallet = const WalletModel(
      uid: 'me',
      nickname: 'Haroon',
      country: 'PK',
      level: 1,
      coins: 100000,
      beans: 0,
      totalGiftSent: 0,
      totalGiftReceived: 0,
      lastDailyCheckInDate: '',
    );
    // Nobody seated, no room open: profile gift still opens with the
    // recipient selected and no Whole room option.
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GiftSheet(
                targetUid: 'friend1',
                targetName: 'Farhan',
                personal: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Farhan'), findsWidgets);
    expect(find.text('Whole room'), findsNothing);
    await tester.tap(find.text('Lucky clover'));
    await tester.pump();
    await tester.tap(find.text('Send'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('No one is seated'), findsNothing);
    expect(find.textContaining('Join a room'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('rules allow personal gift with empty roomId', () {
    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains(
        "(nd().roomId==''||z4(nd().roomId))",      ),
    );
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

  testWidgets('multi-select: tick 2 of 3, total counts both', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    state.authUid = 'me';
    state.wallet = const WalletModel(
      uid: 'me',
      nickname: 'Haroon',
      country: 'PK',
      level: 1,
      coins: 100000,
      beans: 0,
      totalGiftSent: 0,
      totalGiftReceived: 0,
      lastDailyCheckInDate: '',
    );
    state.roomMembers = [
      for (var i = 0; i < 3; i++)
        RoomMember(
          uid: 'u$i',
          nickname: 'User$i',
          country: 'PK',
          level: 1,
          role: 'member',
          seatIndex: i,
          muted: false,
          online: true,
        ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GiftSheet(targetUid: 'u0', targetName: 'User0'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('1 selected'), findsOneWidget);
    await tester.tap(find.text('User1'));
    await tester.pump();
    expect(find.textContaining('2 selected'), findsOneWidget);
    await tester.tap(find.text('Lucky clover'));
    await tester.pump();
    // 50 coins x1 x2 people = 100 total.
    expect(find.textContaining('total 100 coins'), findsOneWidget);
    await tester.tap(find.text('User0'));
    await tester.pump();
    expect(find.textContaining('1 selected'), findsOneWidget);
    expect(find.textContaining('total 50 coins'), findsOneWidget);
  });

  testWidgets('recipient chips show real DP, not name initial', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const haroonDp =
        'https://res.cloudinary.com/lvjjcyef/image/upload/v1/'
        'zomeo/profiles/me/haroon.jpg';
    const mahaDp =
        'https://res.cloudinary.com/lvjjcyef/image/upload/v1/'
        'zomeo/profiles/u5/maha.jpg';
    final state = AppState();
    state.authUid = 'me';
    state.roomMembers = [
      const RoomMember(
        uid: 'me',
        nickname: 'Haroon',
        country: 'PK',
        level: 1,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
        avatarUrl: haroonDp,
      ),
      const RoomMember(
        uid: 'u5',
        nickname: 'Maha',
        country: 'PK',
        level: 5,
        role: 'member',
        seatIndex: 1,
        muted: false,
        online: true,
        avatarUrl: mahaDp,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GiftSheet(targetUid: 'me', targetName: 'Haroon'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final avatars = tester
        .widgetList<AvatarWidget>(find.byType(AvatarWidget))
        .toList();
    expect(
      avatars.map((a) => a.user.avatarUrl),
      containsAll([haroonDp, mahaDp]),
    );
    expect(find.text('H'), findsNothing);
    expect(find.text('M'), findsNothing);
  });

  testWidgets('personal recipient chip shows passed DP', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const farhanDp =
        'https://res.cloudinary.com/lvjjcyef/image/upload/v1/'
        'zomeo/profiles/friend1/farhan.jpg';
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: GiftSheet(
                targetUid: 'friend1',
                targetName: 'Farhan',
                targetAvatarUrl: farhanDp,
                personal: true,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final avatar = tester.widget<AvatarWidget>(find.byType(AvatarWidget));
    expect(avatar.user.avatarUrl, farhanDp);
    expect(find.text('F'), findsNothing);
  });
}
