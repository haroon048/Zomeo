import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/agency/agency_screen.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  testWidgets('agency center shows badge, code and quick actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(state.dispose);
    state.myProfile = const UserProfile(
      uid: 'agency1',
      email: '',
      nickname: 'joker',
      gender: 'male',
      country: 'PK',
      level: 9,
      bio: '',
      isAnonymous: false,
      zomeoId: '22153976',
      agencyId: '15963',
      tags: ['Agency'],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: AgencyScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('My Agency'), findsOneWidget);
    expect(find.byType(RoleTagPill), findsWidgets);
    expect(find.text('Agency Code: 15963'), findsOneWidget);
    expect(find.text('Member: 0'), findsOneWidget);
    expect(find.text('Agency Data'), findsOneWidget);
    expect(find.text('Weekly Tasks'), findsOneWidget);
    expect(find.text('Available Salary >'), findsOneWidget);
    expect(find.text('Exchange'), findsOneWidget);
    expect(find.text('Withdrawal'), findsOneWidget);
    expect(find.text('Host Total Income'), findsOneWidget);
    expect(find.text('Hosts Overview'), findsOneWidget);
    expect(find.text('Total Hosts'), findsOneWidget);
    expect(find.text('Active Hosts'), findsOneWidget);
    expect(find.text('Gift-receiving Hosts'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Host Management'), findsOneWidget);
    expect(find.text('Invite Host'), findsOneWidget);
    expect(find.text('Income Details'), findsOneWidget);
    expect(find.text('Withdrawal Records'), findsOneWidget);
    expect(find.text('Host Exit Records'), findsOneWidget);
    expect(find.text('Reward Distribution'), findsOneWidget);
    expect(find.text('Disband Agency'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('added wings and fake badges stay removed', () {
    for (final path in [
      'lib/widgets/profile_badges.dart',
      'lib/views/profile/me_screen.dart',
      'lib/views/profile/user_profile_screen.dart',
      'lib/views/room/room_screen.dart',
      'lib/views/store/store_screen.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source.contains('GoldenWingsBackdrop'), isFalse, reason: path);
      expect(source.contains('PremiumWingGlowPainter'), isFalse, reason: path);
    }
    final store = File('lib/views/store/store_screen.dart').readAsStringSync();
    expect(store.contains('open_in_full_rounded'), isFalse);
    final me = File('lib/views/profile/me_screen.dart').readAsStringSync();
    expect(me.contains('Agency center'), isTrue);
    expect(me.contains('0xFF14B8A6'), isFalse);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules.contains('isAgencyManagerOfHost'), isTrue);
  });
}
