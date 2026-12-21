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
import 'package:zomeo/widgets/decoration_frame.dart';

void main() {
  testWidgets('swipe right on chat card opens reply composer and '
      'sent reply shows quoted original', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.authUid = 'host1';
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
        lastSeenAt: DateTime.now(),
      ),
    ];
    state.roomChat = [
      ChatMessage(
        id: 'm1',
        sender: 'Farhan',
        senderUid: 'farhan1',
        text: 'Assalam o alaikum everyone',
        level: 6,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const RoomScreen()),
      ),
    );
    await tester.pump();
    expect(find.text('Assalam o alaikum everyone'), findsOneWidget);
    await tester.drag(
      find.text('Assalam o alaikum everyone'),
      const Offset(90, 0),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Replying to Farhan'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Wa alaikum assalam');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump(const Duration(milliseconds: 400));
    expect(state.roomChat.last.text, 'Wa alaikum assalam');
    await tester.ensureVisible(
      find.text('Wa alaikum assalam', skipOffstage: false),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Wa alaikum assalam'), findsOneWidget);
    // Quoted original appears inside the reply card as well.
    expect(find.text('Assalam o alaikum everyone'), findsWidgets);
    final reply = state.roomChat.last;
    expect(reply.replyToSender, 'Farhan');
    expect(reply.replyToText, 'Assalam o alaikum everyone');
    expect(tester.takeException(), isNull);
    state.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('speaking seat with equipped mic wave shows wave rings '
      'and bars, long name fits without overflow at 320px', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.authUid = 'host1';
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Friends Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Muhammad Haroon Shahid',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    state.roomMembers = [
      RoomMember(
        uid: 'host1',
        nickname: 'Muhammad Haroon Shahid',
        country: 'PK',
        level: 9,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
        lastSeenAt: DateTime.now(),
        vipTier: 7,
        equippedMicWaveId: 'gold-wave',
      ),
    ];
    state.seats[0] = AppUser(
      id: 10000001,
      uid: 'host1',
      name: 'Muhammad Haroon Shahid',
      level: 9,
      country: 'PK',
      bio: '',
      vipTier: 7,
      equippedMicWaveId: 'gold-wave',
    );
    state.speakingUids = {'host1'};
    state.roomChat = [
      ChatMessage(sender: 'Haroon', senderUid: 'host1', text: 'Hello room'),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const RoomScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(MicWaveRings), findsOneWidget);
    expect(find.byType(MicWaveDecoration), findsOneWidget);
    expect(find.text('Muhammad Haroon Shahid'), findsWidgets);
    expect(tester.takeException(), isNull);
    state.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
