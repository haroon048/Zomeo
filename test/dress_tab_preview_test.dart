import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  testWidgets('dress tab shows equipped decor as real previews', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(state.dispose);
    const profile = UserProfile(
      uid: 'other1',
      email: '',
      nickname: 'Farhan',
      gender: 'male',
      country: 'PK',
      level: 9,
      bio: 'New to Mini Voice Party.',
      isAnonymous: false,
      zomeoId: '1001',
      equippedFrameId: 'super-admin-frame',
      equippedMicWaveId: 'gold-wave',
      equippedVehicleId: 'golden-suv',
      equippedEntryId: 'queen-descends',
      tags: ['Super Admin'],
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
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -700),
    );
    await tester.pump();
    await tester.tap(find.text('Dress').first);
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -500),
    );
    await tester.pump();

    expect(find.text('Frame'), findsOneWidget);
    expect(find.text('SUPER ADMIN'), findsWidgets);
    expect(find.text('Seat frame'), findsOneWidget);
    expect(find.text('Mic wave'), findsOneWidget);
    expect(find.text('Vehicle'), findsWidgets);
    expect(find.text('Entry'), findsOneWidget);
    expect(find.text('Tags'), findsOneWidget);
    expect(find.byType(DecorationPreview), findsWidgets);
    expect(find.byType(RoleTagPill), findsWidgets);
    expect(find.byType(Image), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
