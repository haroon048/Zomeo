import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/auth/login_screen.dart';
import 'package:zomeo/views/community/community_screen.dart';
import 'package:zomeo/views/family/family_screen.dart';
import 'package:zomeo/views/games/game_center_screen.dart';
import 'package:zomeo/views/home/home_screen.dart';
import 'package:zomeo/views/host/host_center_screen.dart';
import 'package:zomeo/views/messages/messages_screen.dart';
import 'package:zomeo/views/moments/moments_screen.dart';
import 'package:zomeo/views/profile/me_screen.dart';
import 'package:zomeo/views/rankings/rankings_screen.dart';
import 'package:zomeo/views/settings/settings_screen.dart';
import 'package:zomeo/views/store/store_screen.dart';
import 'package:zomeo/views/wallet/wallet_screen.dart';
import 'package:zomeo/widgets/pro_widgets.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required Size size,
  double textScale = 1.3,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: AppState(),
      child: MaterialApp(
        theme: AppTheme.theme,
        builder: (context, appChild) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: true,
            textScaler: TextScaler.linear(textScale),
          ),
          child: appChild!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pump();
}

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

  testWidgets('professional shared widgets fit a small phone', (tester) async {
    await _pump(
      tester,
      const Scaffold(
        body: ProBackground(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                ProGradientHeader(
                  title: 'Zomeo Professional',
                  subtitle: 'Live rooms, gifts and friends',
                  icon: Icons.mic_rounded,
                ),
                ProSectionHeader(
                  title: 'Popular rooms',
                  subtitle: 'Join a live voice room',
                  icon: Icons.groups_rounded,
                ),
                ProCard(child: Text('A polished shared card')),
                ProEmptyState(
                  icon: Icons.inbox_rounded,
                  title: 'Nothing here yet',
                  subtitle: 'New activity will appear here.',
                  compact: true,
                ),
              ],
            ),
          ),
        ),
      ),
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
  });

  final screens = <String, Widget>{
    'Home': const HomeScreen(),
    'Profile': const MeScreen(),
    'Login': const LoginScreen(),
    'Messages': const MessagesScreen(),
    'Moments': const MomentsScreen(),
    'Wallet': const WalletScreen(),
    'Store': const StoreScreen(),
    'Host Center': const HostCenterScreen(),
    'Rankings': const RankingsScreen(),
    'Family': const FamilyScreen(),
    'Community': const CommunityScreen(),
    'Settings': const SettingsScreen(),
    'Games': const GameCenterScreen(),
  };

  for (final size in const [Size(320, 640), Size(360, 800), Size(412, 915)]) {
    testWidgets(
      'professional screens fit ${size.width.toInt()}dp at 1.3 text',
      (tester) async {
        for (final entry in screens.entries) {
          await _pump(tester, entry.value, size: size);
          expect(
            tester.takeException(),
            isNull,
            reason: '${entry.key} overflowed at $size',
          );
        }
      },
    );
  }
}
