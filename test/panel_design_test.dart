import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/widgets/pro_widgets.dart';

void main() {
  testWidgets('panel app bar and card are decent at phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: const Scaffold(
          appBar: PanelAppBar(
            title: 'Global Manager Panel',
            subtitle: 'Users, rooms, prices and settings',
          ),
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                PanelCard(
                  title: 'Find User by Email / ID',
                  children: [Text('Search')],
                ),
                PanelCard(
                  title: 'ID Ban / Unban',
                  dense: true,
                  children: [Text('Ban controls')],
                ),
                PanelAccessMessage(
                  title: 'Admin Center',
                  message: 'Access is not enabled for this account.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(PanelAppBar), findsOneWidget);
    expect(find.byType(PanelCard), findsNWidgets(3));
    expect(find.text('Global Manager Panel'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('every panel and center uses the shared decent design', () {
    const appBars = [
      'lib/views/admin/manager_panel_screen.dart',
      'lib/views/admin/manager_role_panel_screen.dart',
      'lib/views/admin/super_admin_panel_screen.dart',
      'lib/views/admin/admin_panel_screen.dart',
      'lib/views/admin/bd_center_screen.dart',
      'lib/views/agency/agency_screen.dart',
      'lib/views/host/host_center_screen.dart',
    ];
    for (final path in appBars) {
      expect(
        File(path).readAsStringSync(),
        contains('PanelAppBar'),
        reason: path,
      );
    }
    const cards = [
      'lib/views/admin/manager_panel_screen.dart',
      'lib/views/admin/manager_role_panel_screen.dart',
      'lib/views/admin/super_admin_panel_screen.dart',
      'lib/views/admin/admin_panel_screen.dart',
      'lib/views/admin/role_bundle_creator.dart',
    ];
    for (final path in cards) {
      expect(
        File(path).readAsStringSync(),
        contains('PanelCard'),
        reason: path,
      );
    }
    for (final path in [
      ...appBars,
      'lib/views/admin/role_bundle_creator.dart',
    ]) {
      final source = File(path).readAsStringSync();
      expect(source, isNot(contains('0xFF171006')), reason: path);
      expect(source, isNot(contains('0xFF241806')), reason: path);
      expect(source, isNot(contains('0xFFFFD76A')), reason: path);
    }
  });
}
