import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/agency_data.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/agency/agency_screen.dart';
import 'package:zomeo/widgets/profile_badges.dart';

void main() {
  testWidgets('agency center shows badge, code and quick actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 2800);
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
    expect(find.text('This Month'), findsOneWidget);
    expect(find.text('All Time'), findsOneWidget);
    expect(find.text('No salary to claim yet'), findsOneWidget);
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

  test('agency salary math is real commission of host gift income', () {
    expect(AgencyMath.hostBeansIncome(10000), 5000);
    expect(AgencyMath.commissionEarnedBeans(10000), 1500);
    expect(AgencyMath.commissionEarnedBeans(0), 0);
    final monday = AgencyMath.weekStartPkt(DateTime.utc(2026, 12, 24, 10));
    expect(monday, DateTime.utc(2026, 12, 20, 19));
    final month = AgencyMath.monthStartPkt(DateTime.utc(2026, 12, 24, 10));
    expect(month, DateTime.utc(2026, 11, 30, 19));
    expect(AgencyWeeklyTask.all.length, 3);
  });

  test('agency center has no not-live placeholders', () {
    final screen = File(
      'lib/views/agency/agency_screen.dart',
    ).readAsStringSync();
    expect(screen.contains('not live yet'), isFalse);
    expect(screen.contains('estimate'), isFalse);
    expect(screen.contains('Claim salary to wallet'), isTrue);
    expect(screen.contains('Add host to my agency'), isTrue);
    expect(screen.contains('Reward Distribution'), isTrue);
    final service = File(
      'lib/services/agency_service.dart',
    ).readAsStringSync();
    expect(service.contains('You cannot add yourself'), isFalse);
    expect(service.contains('own Mini Voice Party ID is allowed'), isTrue);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules.contains('their own ID'), isTrue);
    for (final needle in [
      'match /agencies/{ownerUid}',
      'match /agencyEvents/{eventId}',
      'match /agencyWeeklyClaims/{claimId}',
      'agency_salary',
      'agency_exchange',
      'agency_reward_received',
      'agency_weekly_reward',
      'agencyCommissionCap',
    ]) {
      expect(rules.contains(needle), isTrue, reason: needle);
    }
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
