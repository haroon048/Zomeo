import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/room/create_room_screen.dart';
import 'package:zomeo/views/room/room_information_screen.dart';

void main() {
  test('room mode defaults to chat and never enables video', () {
    final legacy = RoomModel.fromMap('r1', {
      'title': 'Old room',
      'hostUid': 'host',
      'category': 'Chat',
      'isVideo': true,
    });
    expect(legacy.roomMode, RoomModel.modeChat);
    expect(legacy.isBirthday, isFalse);
    expect(legacy.isVideo, isFalse);

    final birthday = RoomModel.fromMap('r2', {
      'title': 'Birthday room',
      'hostUid': 'host',
      'category': 'Birthday',
      'roomMode': 'birthday',
      'isVideo': true,
    });
    expect(birthday.isBirthday, isTrue);
    expect(birthday.modeLabel, 'Birthday room');
    expect(birthday.isVideo, isFalse);
    expect(RoomModel.normalizeMode('video'), RoomModel.modeChat);
  });

  testWidgets('create room offers chat and birthday seats, no video', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: MaterialApp(
          theme: AppTheme.theme,
          home: const Scaffold(body: CreateRoomSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Room mode'), findsOneWidget);
    expect(find.text('Chat'), findsWidgets);
    expect(find.text('Birthday'), findsOneWidget);
    expect(find.text('15 mic seats + live chat'), findsOneWidget);
    expect(find.text('15 celebration seats'), findsOneWidget);
    expect(
      find.text('Voice only. Video rooms are not available.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Birthday'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room information shows birthday voice seats', (tester) async {
    final room = RoomModel(
      id: 'r3',
      title: 'Birthday room',
      hostId: 0,
      hostUid: 'host',
      category: 'Birthday',
      online: 1,
      roomMode: RoomModel.modeBirthday,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: MaterialApp(
          theme: AppTheme.theme,
          home: RoomInformationScreen(room: room),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Room mode'), findsOneWidget);
    expect(find.text('Birthday room • 15 voice seats'), findsOneWidget);
  });
}
