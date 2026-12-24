import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/moderation_status.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/auth/login_screen.dart';
import 'package:zomeo/widgets/ban_popup.dart';

void main() {
  test('ban notice text: permanent and timed bans', () {
    const permanent = ModerationStatus(
      uid: 'u1',
      status: 'suspended',
      reason: 'Abuse in room',
    );
    expect(permanent.isPermanentBan, isTrue);
    expect(permanent.banTitle, 'Account banned permanently');
    expect(permanent.banUntilText, 'This ban is permanent.');
    expect(permanent.message, contains('contact the manager'));

    final timed = ModerationStatus(
      uid: 'u1',
      status: 'suspended',
      suspendedUntil: DateTime(2027, 1, 5),
    );
    expect(timed.isPermanentBan, isFalse);
    expect(timed.banTitle, 'Account banned');
    expect(timed.banUntilText, contains('5/1/2027'));
    expect(timed.banKey, isNot(permanent.banKey));
  });

  testWidgets('ban popup shows reason, Contact Manager and Log out', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(
          home: Scaffold(
            body: BanPopupDialog(
              notice: ModerationStatus(
                uid: 'u1',
                status: 'suspended',
                reason: 'Abuse in room',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Account banned permanently'), findsOneWidget);
    expect(find.text('Reason: Abuse in room'), findsOneWidget);
    expect(find.text('Contact Manager'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('login screen shows ban card and Contact Manager', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState()
      ..banNotice = const ModerationStatus(
        uid: 'u1',
        status: 'suspended',
        reason: 'Abuse in room',
      )
      ..banEmail = 'banned@example.com'
      ..banZomeoId = '1001';
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Account banned permanently'), findsOneWidget);
    expect(find.text('Reason: Abuse in room'), findsOneWidget);
    // Ban card button + login form button.
    expect(find.text('Contact Manager'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  test('ban flow wiring stays in place', () {
    final appState = File('lib/providers/app_state.dart').readAsStringSync();
    expect(appState, contains('banPopupPending = true'));
    expect(appState, contains('banNotice = value'));
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('BanGate(navigatorKey: navigatorKey'));
    final popup = File('lib/widgets/ban_popup.dart').readAsStringSync();
    expect(popup, contains('AuthService().signOut()'));
    expect(popup, contains('const LoginScreen()'));
    expect(popup, contains('showContactManagerSheet'));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /banAppeals/{appealId}'));
    expect(rules, contains("request.resource.data.status == 'open'"));
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('Ban Appeals — Contact Manager'));
  });
}
