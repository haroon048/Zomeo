import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/home/home_screen.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/widgets/app_logo.dart';
import 'package:zomeo/widgets/pro_widgets.dart';
import 'package:zomeo/widgets/profile_badges.dart';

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
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.textContaining('Hi,'), findsOneWidget);
    expect(find.text('SVIP'), findsOneWidget);
    expect(find.text('Search rooms, users...'), findsOneWidget);
    expect(find.text('Go'), findsOneWidget);
    expect(find.text('Room ranking'), findsOneWidget);
    expect(find.text('CP ranking'), findsOneWidget);
    expect(find.text('Family ranking'), findsOneWidget);
    expect(find.text('Global Room'), findsOneWidget);
    expect(find.text('Pakistan'), findsOneWidget);
    expect(find.text('Bangladesh'), findsOneWidget);
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
    expect(find.text('Starlight Lounge'), findsWidgets);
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
}
