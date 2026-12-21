import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/widgets/golden_id_badge.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  testWidgets('profile shows real numeric ID and VIP/SVIP/role tags', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(state.dispose);
    const profile = UserProfile(
      uid: 'joker1',
      email: '',
      nickname: 'JOKER',
      gender: 'male',
      country: 'PK',
      level: 9,
      bio: 'New to Zomeo.',
      isAnonymous: false,
      zomeoId: '22153976',
      vipTier: 8,
      svipTier: 5,
      tags: ['Global Manager', 'Admin', 'Host'],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(
          // userId 0 is what chat/members pass; ID must still show.
          home: UserProfileScreen(userId: 0, profile: profile),
        ),
      ),
    );
    await tester.pump();
    // Real ID on the golden chip in the ID row (rainbow digits).
    expect(find.byType(GoldenIdBadge), findsOneWidget);
    for (final digit in '22153976'.split('')) {
      expect(find.text(digit), findsWidgets);
    }
    expect(find.byType(SvipTag), findsOneWidget);
    expect(find.byType(VipTag), findsOneWidget);
    expect(find.bySemanticsLabel('Admin'), findsOneWidget);
    expect(find.bySemanticsLabel('Host'), findsOneWidget);
  });

  test('profile parsing survives legacy field types', () {
    final p = UserProfile.fromMap('u1', {
      'nickname': 'JOKER',
      'zomeoId': 22153976,
      'vipTier': '8',
      'svipTier': 5,
      'tags': ['Admin', 7],
      'level': '9',
    });
    expect(p.zomeoId, '22153976');
    expect(p.vipTier, 8);
    expect(p.svipTier, 5);
    expect(p.tags, ['Admin', '7']);
  });
}
