import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/admin/manager_panel_screen.dart';
import 'package:zomeo/views/room/room_information_screen.dart';
import 'package:zomeo/models/room_model.dart';

void main() {
  setUpAll(() async {
    final l = FontLoader('Nunito');
    for (final f in [
      'Nunito-Regular',
      'Nunito-SemiBold',
      'Nunito-Bold',
      'Nunito-ExtraBold',
      'Nunito-Black',
    ]) {
      l.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await l.load();
    final b = FontLoader('Baloo2');
    for (final f in [
      'Baloo2-Medium',
      'Baloo2-SemiBold',
      'Baloo2-Bold',
      'Baloo2-ExtraBold',
    ]) {
      b.addFont(rootBundle.load('assets/fonts/$f.ttf'));
    }
    await b.load();
  });
  testWidgets('manager panel preview', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    state.adminUser = const AdminUser(
      uid: 'mgr',
      role: 'globalmanager',
      country: 'PK',
      global: true,
    );
    final key = GlobalKey();
    tester.view.physicalSize = const Size(450, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          theme: ThemeData(fontFamily: 'Nunito'),
          home: RepaintBoundary(key: key, child: const ManagerPanelScreen()),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)),
    );
    await tester.pump();
    expect(find.textContaining('Global Manager Panel'), findsOneWidget);
    expect(find.textContaining('Panel Access'), findsOneWidget);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/home/hatch/workspace/zomeo-panel-access-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
    await tester.scrollUntilVisible(
      find.textContaining('Send Frame'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Send Frame'), findsOneWidget);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '/home/hatch/workspace/zomeo-manager-panel-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
  testWidgets('room information preview', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    tester.view.physicalSize = const Size(450, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: MaterialApp(
          home: RoomInformationScreen(
            room: RoomModel(
              id: '10060210',
              title: 'Friends Room',
              hostId: 1,
              hostUid: 'h',
              hostName: 'Haroon',
              category: 'Voice',
              country: 'PK',
              online: 69,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Room information'), findsOneWidget);
    expect(find.text('Member List'), findsOneWidget);
  });
}
