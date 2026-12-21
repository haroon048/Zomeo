import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/app_user.dart';
import 'package:zomeo/models/chat_message.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/room/room_screen.dart';

void main() {
  testWidgets('seat tap opens golden profile card with actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Friends Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 2,
      ),
    ];
    state.enterRoom('room1');
    final now = DateTime.now();
    state.roomMembers = [
      RoomMember(
        uid: 'host1',
        nickname: 'Haroon',
        country: 'PK',
        level: 9,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
        lastSeenAt: now,
      ),
      RoomMember(
        uid: 'seat2',
        zomeoId: '10425585',
        nickname: 'Farhan',
        country: 'PK',
        level: 6,
        role: 'member',
        seatIndex: 1,
        muted: true,
        online: true,
        lastSeenAt: now,
      ),
    ];
    state.seats[1] = AppUser(
      id: 10425585,
      uid: 'seat2',
      name: 'Farhan',
      level: 6,
      country: 'PK',
      bio: '',
      muted: true,
      svipTier: 4,
    );
    state.roomChat = [
      ChatMessage(
        sender: 'Farhan',
        senderUid: 'seat2',
        text: 'Assalam o alaikum everyone',
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const RoomScreen()),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Farhan').first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('ID 10425585'), findsOneWidget);
    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('Mention'), findsOneWidget);
    expect(find.text('Chat'), findsWidgets);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Gift'), findsOneWidget);
    expect(find.text('Unmute'), findsOneWidget);
    expect(find.text('Lock seat'), findsOneWidget);
    expect(find.text('Chat band'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
    state.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
