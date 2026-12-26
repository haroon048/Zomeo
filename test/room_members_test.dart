import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/app_user.dart';
import 'package:zomeo/models/chat_message.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/room_service.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/room/room_screen.dart';
import 'package:zomeo/widgets/decoration_frame.dart';

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    final iconFile = File(
      '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFile.existsSync()) {
      icons.addFont(
        Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
      );
      await icons.load();
    }
    for (final entry in {
      'Baloo2': ['Baloo2-Bold', 'Baloo2-ExtraBold'],
      'Nunito': ['Nunito-Regular', 'Nunito-Bold', 'Nunito-ExtraBold'],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        loader.addFont(rootBundle.load('assets/fonts/$name.ttf'));
      }
      await loader.load();
    }
  });

  testWidgets('members count tap opens room people list and preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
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
        online: 3,
      ),
    ];
    state.enterRoom('room1');
    final now = DateTime.now();
    state.roomMembers = [
      RoomMember(
        uid: 'listener1',
        nickname: 'Ayesha',
        country: 'Pakistan',
        level: 4,
        role: 'member',
        seatIndex: -1,
        muted: false,
        online: true,
        lastSeenAt: now,
      ),
      RoomMember(
        uid: 'host1',
        nickname: 'Haroon',
        country: 'Pakistan',
        level: 9,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
        lastSeenAt: now,
      ),
      RoomMember(
        uid: 'seat2',
        nickname: 'Farhan',
        country: 'Pakistan',
        level: 6,
        role: 'member',
        seatIndex: 1,
        muted: true,
        online: true,
        lastSeenAt: now,
      ),
    ];
    state.roomChat = [
      ChatMessage(sender: 'Ayesha', text: 'entered the room', isEntrance: true),
      ChatMessage(sender: 'Farhan', text: 'Assalam o alaikum everyone'),
    ];
    final key = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          builder: (context, child) => RepaintBoundary(key: key, child: child!),
          home: const RoomScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Chat'), findsWidgets);
    expect(
      find.textContaining('Welcome to the live broadcast'),
      findsOneWidget,
    );
    expect(find.text('Assalam o alaikum everyone'), findsOneWidget);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-room-ayome-chat-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
    expect(find.text('3'), findsWidgets);
    await tester.tap(find.byIcon(Icons.person).first);
    // Sheet has live glow/marquee animations: settle would
    // never finish, pump the open animation instead.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Members (3)'), findsOneWidget);
    expect(find.text('Haroon'), findsWidgets);
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Seat 2'), findsOneWidget);
    expect(find.text('Listening'), findsOneWidget);
    expect(find.text('Ayesha'), findsOneWidget);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-room-members-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  testWidgets('speaking glow and frame stay inside seat preview', (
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
        nickname: 'HaroonLongName',
        country: 'Pakistan',
        level: 9,
        role: 'host',
        seatIndex: 0,
        muted: false,
        online: true,
        equippedFrameId: 'ice-dragon-frame',
        lastSeenAt: now,
      ),
      RoomMember(
        uid: 'seat2',
        nickname: 'Farhan',
        country: 'Pakistan',
        level: 6,
        role: 'member',
        seatIndex: 1,
        muted: false,
        online: true,
        lastSeenAt: now,
      ),
    ];
    state.seats[0] = AppUser(
      id: 1,
      uid: 'host1',
      name: 'HaroonLongName',
      level: 9,
      country: 'Pakistan',
      bio: '',
      equippedFrameId: 'ice-dragon-frame',
    );
    state.seats[1] = AppUser(
      id: 2,
      uid: 'seat2',
      name: 'Farhan',
      level: 6,
      country: 'Pakistan',
      bio: '',
    );
    state.speakingUids = {'host1'};
    state.speakingLevels = {'host1': 0.8};
    state.roomChat = [
      ChatMessage(sender: 'Ayesha', text: 'entered the room', isEntrance: true),
      ChatMessage(sender: 'Farhan', text: 'Assalam o alaikum everyone'),
    ];
    final key = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          builder: (context, child) => RepaintBoundary(key: key, child: child!),
          home: const RoomScreen(),
        ),
      ),
    );
    await tester.runAsync(
      () => rootBundle.load('assets/frames/ice-dragon-frame.webp'),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 900)),
    );
    await tester.pump();
    expect(find.text('HaroonLongName'), findsOneWidget);
    expect(find.text('Farhan'), findsWidgets);
    // Seat frame at 360px wide: DP fills the 43.9px mic
    // circle (12.2% of width), frame art wider than the
    // 69.6px seat cell (wings unclipped via OverflowBox),
    // name below the frame banner. Speaking ring is
    // paint-only, so no seat-cell overflow while speaking.
    final frameFinder = find.byType(AnimatedDecorationFrame);
    expect(frameFinder, findsOneWidget);
    final artRect = tester.getRect(
      find.descendant(of: frameFinder, matching: find.byType(Image)),
    );
    final dpRect = tester.getRect(
      find.descendant(of: frameFinder, matching: find.byType(FittedBox)),
    );
    expect(artRect.width, greaterThan(70));
    expect(dpRect.width, greaterThan(42));
    expect(dpRect.center.dx, closeTo(artRect.left + artRect.width * 0.469, 2));
    expect(
      tester.getRect(find.text('HaroonLongName')).top,
      greaterThanOrEqualTo(artRect.bottom - 16),
    );
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-speaking-glow-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  test('speaking broadcast glow is fresh, seated and unmuted only', () {
    final now = DateTime(2026, 12, 22, 1);
    RoomMember member({
      double level = 0.6,
      DateTime? at,
      bool muted = false,
      int seat = 0,
    }) => RoomMember(
      uid: 'u1',
      nickname: 'Speaker',
      country: 'PK',
      level: 1,
      role: 'member',
      seatIndex: seat,
      muted: muted,
      online: true,
      speakingLevel: level,
      speakingAt: at ?? now,
    );
    expect(member().isSpeakingBroadcastAt(now), isTrue);
    expect(
      member(
        at: now.subtract(const Duration(seconds: 3)),
      ).isSpeakingBroadcastAt(now),
      isFalse,
    );
    expect(member(muted: true).isSpeakingBroadcastAt(now), isFalse);
    expect(member(seat: -1).isSpeakingBroadcastAt(now), isFalse);
    expect(member(level: 0).isSpeakingBroadcastAt(now), isFalse);
    final parsed = RoomMember.fromMap('u1', {
      'nickname': 'Speaker',
      'speakingLevel': 0.7,
    });
    expect(parsed.speakingLevel, 0.7);
  });

  test('duplicate seat keeps earlier seat time, stable tie-break', () {
    RoomMember m(String uid, int seat) => RoomMember(
      uid: uid,
      nickname: uid,
      country: 'PK',
      level: 1,
      role: 'member',
      seatIndex: seat,
      muted: true,
      online: true,
    );
    final t = DateTime(2026, 12, 27, 2);
    expect(
      AppState.duplicateSeatLosers(
        [m('late', 3), m('early', 3), m('solo', 4)],
        {'late': t.add(const Duration(seconds: 5)), 'early': t, 'solo': t},
        15,
      ),
      {'late'},
    );
    // Missing seat time loses to a known one; both missing breaks
    // the tie by uid so every phone picks the same winner.
    expect(AppState.duplicateSeatLosers([m('a', 1), m('b', 1)], {'b': t}, 15), {
      'a',
    });
    expect(AppState.duplicateSeatLosers([m('b', 1), m('a', 1)], const {}, 15), {
      'b',
    });
  });

  test('seat write is one combined payload, moderator-safe', () {
    final self = RoomService.seatUpdatePayload(
      seatIndex: 2,
      muted: false,
      combined: true,
    );
    expect(self['seatIndex'], 2);
    expect(self['online'], isTrue);
    expect(self.containsKey('seatSinceAt'), isTrue);
    expect(self.containsKey('lastSeenAt'), isTrue);
    final moderator = RoomService.seatUpdatePayload(
      seatIndex: -1,
      muted: true,
      mutedByHost: true,
      combined: true,
      moderator: true,
    );
    expect(moderator['seatSinceAt'], isNull);
    // Rules: a moderator write may not touch lastSeenAt.
    expect(moderator.containsKey('lastSeenAt'), isFalse);
    final core = RoomService.seatUpdatePayload(seatIndex: 0, muted: true);
    expect(core.containsKey('seatSinceAt'), isFalse);
  });

  test('room doc, self member and music listeners self-heal', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('void _subscribeRoomDoc'));
    expect(state, contains('_subscribeRoomDoc(room, session);'));
    expect(state, contains('void _subscribeSelfMember'));
    expect(state, contains('_subscribeSelfMember(room, session);'));
    expect(state, contains('void _subscribeRoomMusic'));
    expect(state, contains('_subscribeRoomMusic(room, session);'));
    // Stale voice-start callbacks sync current mute state only.
    expect(state, contains('_syncSeat(index, muted || mutedByHost);'));
    expect(state, contains('_syncSeat(seat, muted || mutedByHost);'));
    expect(
      state,
      isNot(contains('_syncSeat(index, startMuted);\n      } else')),
    );
  });
}
