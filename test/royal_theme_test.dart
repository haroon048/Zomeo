import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/data/app_catalog.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/home/home_screen.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/widgets/avatar_widget.dart';
import 'package:zomeo/widgets/bottom_nav.dart';
import 'package:zomeo/widgets/pro_widgets.dart';
import 'package:zomeo/widgets/profile_badges.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  setUpAll(() async {
    for (final entry in {
      'Baloo2': [
        'Baloo2-Medium',
        'Baloo2-SemiBold',
        'Baloo2-Bold',
        'Baloo2-ExtraBold',
      ],
      'Nunito': [
        'Nunito-Regular',
        'Nunito-SemiBold',
        'Nunito-Bold',
        'Nunito-ExtraBold',
        'Nunito-Black',
      ],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        final bytes = File('assets/fonts/$name.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }
  });
  testWidgets('royal red gold home shows ranking global flags live join', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(state.dispose);
    state.myProfile = const UserProfile(
      uid: 'haroon1',
      email: '',
      nickname: 'Haroon',
      gender: 'male',
      country: 'PK',
      level: 9,
      bio: '',
      isAnonymous: false,
      zomeoId: '1000',
      equippedFrameId: 'joker-frame',
    );
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Starlight Lounge',
        hostId: 1,
        hostUid: 'host1',
        hostName: 'Star',
        category: 'Chat',
        online: 1200,
        coins: 12500,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const HomeScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Welcome back')).style?.fontSize, 11);
    // Non-SVIP account: no SVIP chip under the Home DP.
    expect(find.text('SVIP'), findsNothing);
    expect(find.textContaining('SVIP'), findsNothing);
    // No generic header frame: the real equipped profile frame
    // shows big instead.
    expect(find.byKey(const ValueKey('home-header-gold-frame')), findsNothing);
    final frame = find.byKey(const ValueKey('home-header-profile-frame'));
    expect(frame, findsOneWidget);
    expect(tester.widget<AvatarWidget>(frame).size, 76);
    expect(tester.getRect(frame).width, greaterThan(110));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/frames/joker-frame.webp',
      ),
      findsOneWidget,
    );
    expect(find.text('Search rooms, users...'), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Room ranking')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('CP ranking')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Family ranking')), findsOneWidget);
    expect(find.text('Global Room'), findsOneWidget);
    expect(find.text('Pakistan'), findsOneWidget);
    expect(find.text('Bangladesh'), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
    expect(find.text('Starlight Lounge'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home SVIP header uses exact tier frame and name colours', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(state.dispose);
    state.myProfile = const UserProfile(
      uid: 'haroon1',
      email: '',
      nickname: 'Haroon',
      gender: 'male',
      country: 'PK',
      level: 9,
      bio: '',
      isAnonymous: false,
      zomeoId: '1000',
      svipTier: 4,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const HomeScreen()),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('home-header-gold-frame')), findsNothing);
    final frame = find.byKey(const ValueKey('home-header-profile-frame'));
    expect(frame, findsOneWidget);
    expect(tester.widget<AvatarWidget>(frame).size, 76);
    expect(tester.getRect(frame).width, greaterThan(110));
    expect(find.byType(SvipFrameOverlay), findsOneWidget);
    expect(
      tester.widget<SvipFrameOverlay>(find.byType(SvipFrameOverlay)).tier,
      4,
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/svip/svip-4-frame.webp',
      ),
      findsOneWidget,
    );
    expect(find.text('SVIP 4'), findsOneWidget);
    expect(find.text('HAROON'), findsOneWidget);
    expect(SvipDecor.nameColors(4), const [
      Color(0xFFFFE9A8),
      Color(0xFFF59E0B),
      Color(0xFFEC4899),
    ]);
    expect(SvipDecor.nameColors(0), isNull);
    expect(SvipDecor.nameColors(6), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('public profile uses royal background and dark cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(state.dispose);
    const profile = UserProfile(
      uid: 'farhan1',
      email: '',
      nickname: 'Farhan',
      gender: 'male',
      country: 'PK',
      level: 9,
      bio: 'New to Mini Voice Party.',
      isAnonymous: false,
      zomeoId: '1001',
      vipTier: 8,
      tags: ['Admin', 'Host'],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const UserProfileScreen(userId: 1001, profile: profile),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(ProBackground), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, AppTheme.bg);
    final card = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(GlowingGoldCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = card.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.colors.first, const Color(0xFF4A0E16));
    expect(find.text('Gift'), findsOneWidget);
    expect(find.text('Follow'), findsWidgets);
    expect(find.text('Fans'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom nav is dark red gold, not cream', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          bottomNavigationBar: BottomNav(
            index: 0,
            onTap: (_) {},
            onCreate: () {},
          ),
        ),
      ),
    );
    final container = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(BottomNav),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = container.decoration! as BoxDecoration;
    final gradient = decoration.gradient! as LinearGradient;
    expect(gradient.colors.first, const Color(0xFF7A0D1D));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Me'), findsOneWidget);
  });

  testWidgets('room background: Home royal default, admin picture cover fit', (
    tester,
  ) async {
    // Default (no picture) = exact Home/Me royal background asset.
    await tester.pumpWidget(
      const MaterialApp(home: ProBackground(child: SizedBox())),
    );
    var image = tester.widget<Image>(find.byType(Image).first);
    expect(
      ((image.image as ResizeImage).imageProvider as AssetImage).assetName,
      AppTheme.royalBgAsset,
    );
    expect(image.fit, BoxFit.cover);
    expect(image.alignment, Alignment.center);

    // Admin picture fills the whole screen, centred, never stretched.
    await tester.pumpWidget(
      const MaterialApp(
        home: ProBackground(
          imageUrl: 'https://example.com/room-bg.jpg',
          child: SizedBox(),
        ),
      ),
    );
    image = tester.widget<Image>(find.byType(Image).first);
    expect(image.image, isA<ResizeImage>());
    expect(image.fit, BoxFit.cover);
    expect(image.alignment, Alignment.center);

    // Room screen must use the shared background, not its own gradient.
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room.contains('ProBackground('), isTrue);
    expect(room.contains('themeIndex == 6'), isTrue);
    expect(AppCatalog.roomThemes[6].name, 'Mini Voice Party');
  });

  test('all screens audit: no white surfaces, royal background present', () {
    const exempt = {
      // Own themed surfaces: stadium, ludo board gradient, red ranking
      // gradient, live room theme, tab shell, royal splash.
      'bounty_football_screen.dart',
      'ludo_screen.dart',
      'family_ranking_screen.dart',
      'room_screen.dart',
      'app_shell.dart',
      'splash_screen.dart',
      // Private chat: plain dark-red surface for message
      // readability, no picture behind the bubbles.
      'chat_screen.dart',
    };
    final files = Directory('lib/views')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    final chat = File(
      'lib/views/messages/chat_screen.dart',
    ).readAsStringSync();
    expect(chat, contains('backgroundColor: const Color(0xFF200308)'));
    for (final file in files) {
      final source = file.readAsStringSync();
      expect(
        source.contains('backgroundColor: Colors.white,'),
        isFalse,
        reason: '${file.path} still has a white surface',
      );
      for (final light in ['0xFFF4F4F6', '0xFFF7F8FA', '0xFFF7F7F9']) {
        expect(
          source.contains(light),
          isFalse,
          reason: '${file.path} still has light scaffold $light',
        );
      }
      final name = file.uri.pathSegments.last;
      if (source.contains('Scaffold(') && !exempt.contains(name)) {
        expect(
          source.contains('ProBackground'),
          isTrue,
          reason: '${file.path} missing royal background',
        );
      }
    }
  });
}
