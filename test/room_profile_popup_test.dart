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
import 'package:zomeo/widgets/golden_id_badge.dart';
import 'package:zomeo/widgets/profile_badges.dart';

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
    // Reference card: no added wings backdrop, royal ID chip with
    // the real number, tag row, Follow/Mention/Chat/Profile/Gift,
    // icon-only moderation row, speaker + report side buttons.
    expect(find.byType(GlowingGoldCard), findsOneWidget);
    expect(find.byType(RoyalIdBadge), findsOneWidget);
    expect(find.text('10425585'), findsOneWidget);
    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('Mention'), findsOneWidget);
    expect(find.text('Chat'), findsWidgets);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Gift'), findsOneWidget);
    for (final asset in const [
      'assets/icons/profile-follow.webp',
      'assets/icons/profile-mention.webp',
      'assets/icons/profile-chat.webp',
      'assets/icons/profile-profile.webp',
      'assets/icons/profile-gift.webp',
      'assets/icons/profile-lock.webp',
      'assets/icons/profile-mic-off.webp',
      'assets/icons/profile-mute.webp',
      'assets/icons/profile-no-chat.webp',
      'assets/icons/profile-kick.webp',
    ]) {
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == asset,
        ),
        findsOneWidget,
        reason: asset,
      );
    }
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(find.byIcon(Icons.military_tech), findsNothing);
    expect(find.byType(EarnedMedalBadge), findsNothing);
    expect(tester.takeException(), isNull);
    state.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('chat card name tap opens profile, own card row complete', (
    tester,
  ) async {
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
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    final now = DateTime.now();
    state.roomMembers = [
      RoomMember(
        uid: 'host1',
        zomeoId: '10000001',
        nickname: 'Haroon',
        country: 'PK',
        level: 9,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
        lastSeenAt: now,
        vipTier: 3,
      ),
    ];
    state.roomChat = [
      ChatMessage(
        sender: 'Haroon',
        senderUid: 'host1',
        text: 'Welcome everyone to the room',
        vipTier: 3,
        level: 9,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const RoomScreen()),
      ),
    );
    await tester.pump();
    // Message card shows name, tags below it, then the message.
    expect(find.text('Welcome everyone to the room'), findsOneWidget);
    expect(find.byType(ProfileTags), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Haroon').last);
    await tester.pump(const Duration(milliseconds: 400));
    // Own profile card still shows the full Ayome action row.
    expect(find.byType(GlowingGoldCard), findsOneWidget);
    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('Mention'), findsOneWidget);
    expect(find.text('Chat'), findsWidgets);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Gift'), findsOneWidget);
    expect(tester.takeException(), isNull);
    state.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
  testWidgets('chat card body tap opens profile even if sender left, '
      'gift card shows in chat', (tester) async {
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
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    // Sender is not in roomMembers any more (left the room).
    state.roomMembers = [];
    state.roomChat = [
      ChatMessage(
        sender: 'Mrs joker',
        senderUid: 'gone1',
        text: 'sent Lucky clover x1 to Haroon (50 coins) rebate 40',
        isGift: true,
        level: 5,
      ),
      ChatMessage(
        sender: 'Mrs joker',
        senderUid: 'gone1',
        text: 'abhi app maintenance par hai',
        level: 5,
      ),
    ];
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(theme: AppTheme.theme, home: const RoomScreen()),
      ),
    );
    await tester.pump();
    // Gift line is visible in room chat: "sent" + real gift art
    // + gift name/recipient/coins, with sender name.
    expect(find.text('sent'), findsOneWidget);
    expect(
      find.textContaining('Lucky clover x1', findRichText: true),
      findsWidgets,
    );
    expect(find.text('Mrs joker'), findsWidgets);
    // Tap the message body (not DP/name), like in the bug video.
    await tester.ensureVisible(find.text('sent'));
    await tester.pump();
    await tester.tap(find.text('sent'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.takeException(), isNull);
    expect(find.byType(GlowingGoldCard), findsOneWidget);
    expect(find.text('Gift'), findsWidgets);
    expect(tester.takeException(), isNull);
    state.leaveRoom();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
