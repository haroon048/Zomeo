import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/admin_user.dart';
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
    expect(
      find.text('Birthday room • No Boss Seat • 15 voice seats'),
      findsOneWidget,
    );
  });

  test('chat seat counts and birthday boss seat normalize', () {
    for (final count in [5, 9, 15, 20]) {
      final room = RoomModel.fromMap('r$count', {
        'title': 'Room',
        'hostUid': 'host',
        'roomMode': 'chat',
        'micSeatCount': count,
      });
      expect(room.seatCount, count);
    }
    final invalid = RoomModel.fromMap('rx', {
      'title': 'Room',
      'hostUid': 'host',
      'roomMode': 'chat',
      'micSeatCount': 12,
    });
    expect(invalid.seatCount, 15);
    final boss = RoomModel.fromMap('rb', {
      'title': 'Room',
      'hostUid': 'host',
      'roomMode': 'birthday',
      'bossSeat': true,
      'micSeatCount': 20,
    });
    expect(boss.seatCount, 16);
    expect(boss.seatLabel, contains('Boss Seat'));
  });

  test('owner and admin change mic seats in room, member cannot', () async {
    RoomModel room() => RoomModel(
      id: 'room1',
      title: 'Room',
      hostId: 0,
      hostUid: 'owner',
      category: 'Chat',
      online: 2,
    );

    final owner = AppState()
      ..authUid = 'owner'
      ..currentRoom = room()
      ..seats = List.filled(15, null)
      ..seatLocked = List.filled(15, false)
      ..micIndex = 12;
    expect(owner.canChangeRoomMode, isTrue);
    expect(
      await owner.changeRoomMode(
        roomMode: RoomModel.modeChat,
        micSeatCount: 15,
        bossSeat: false,
      ),
      'The current room is already in this mode',
    );
    expect(
      await owner.changeRoomMode(
        roomMode: RoomModel.modeChat,
        micSeatCount: 5,
        bossSeat: false,
      ),
      isNull,
    );
    expect(owner.currentRoom!.seatCount, 5);
    expect(owner.seats.length, 5);
    expect(owner.seatLocked.length, 5);
    expect(owner.micIndex, -1);

    final admin = AppState()
      ..authUid = 'admin1'
      ..adminUser = const AdminUser(uid: 'admin1', role: 'admin')
      ..currentRoom = room()
      ..seats = List.filled(15, null)
      ..seatLocked = List.filled(15, false);
    expect(admin.canChangeRoomMode, isTrue);
    expect(
      await admin.changeRoomMode(
        roomMode: RoomModel.modeBirthday,
        micSeatCount: 16,
        bossSeat: true,
      ),
      isNull,
    );
    expect(admin.currentRoom!.seatCount, 16);
    expect(admin.seats.length, 16);

    final moderator = AppState()
      ..authUid = 'mod1'
      ..adminUser = const AdminUser(uid: 'mod1', role: 'moderator')
      ..currentRoom = room()
      ..seats = List.filled(15, null)
      ..seatLocked = List.filled(15, false);
    expect(moderator.canChangeRoomMode, isFalse);

    final member = AppState()
      ..authUid = 'member1'
      ..currentRoom = room()
      ..seats = List.filled(15, null)
      ..seatLocked = List.filled(15, false);
    expect(member.canChangeRoomMode, isFalse);
    expect(
      await member.changeRoomMode(
        roomMode: RoomModel.modeChat,
        micSeatCount: 20,
        bossSeat: false,
      ),
      contains('Only the room owner or an admin'),
    );
    expect(member.currentRoom!.seatCount, 15);
  });

  test('birthday heart points fit inside the room', () {
    final noBoss = RoomModel.birthdaySeatPoints(bossSeat: false);
    final boss = RoomModel.birthdaySeatPoints(bossSeat: true);
    expect(noBoss.length, 15);
    expect(boss.length, 16);
    for (final point in [...noBoss, ...boss]) {
      expect(point.$1, inInclusiveRange(0.10, 0.90));
      expect(point.$2, inInclusiveRange(0.08, 0.92));
    }
    // Seat 1 is the centre seat in both layouts.
    expect(noBoss.first, (0.50, 0.44));
    expect(boss.first, (0.50, 0.44));
  });

  test('shrinking to 5 seats leaves no stale seat index to crash on', () async {
    final owner = AppState()
      ..authUid = 'owner'
      ..currentRoom = RoomModel(
        id: 'room1',
        title: 'Room',
        hostId: 0,
        hostUid: 'owner',
        category: 'Chat',
        online: 2,
      )
      ..seats = List.filled(15, null)
      ..seatLocked = List.filled(15, false)
      ..micIndex = 12;
    expect(
      await owner.changeRoomMode(
        roomMode: RoomModel.modeChat,
        micSeatCount: 5,
        bossSeat: false,
      ),
      isNull,
    );
    expect(owner.seats.length, 5);
    expect(owner.seatLocked.length, 5);
    expect(owner.micIndex, -1);
    // Stale indexes from the old 15-seat layout must be ignored,
    // never throw a RangeError.
    owner.toggleMuteUser(12);
    owner.kickFromSeat(12);
    owner.toggleSeatLock(12);
    owner.leaveMic();
    owner.micIndex = 12;
    expect(
      await owner.sendEmojiReaction('😀'),
      contains('Take a mic seat first'),
    );
    owner.leaveMic();
    expect(owner.micIndex, -1);
  });
}
