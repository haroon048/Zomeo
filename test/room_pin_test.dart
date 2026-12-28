import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/home/home_screen.dart';
import 'package:zomeo/widgets/room_card.dart';

RoomModel room(String id, String title, {String country = 'PK'}) => RoomModel(
  id: id,
  roomNumber: '4906100',
  title: title,
  hostId: 1,
  hostUid: 'host-$id',
  hostName: 'Host $id',
  category: 'Chat',
  country: country,
  online: 10,
);

void main() {
  test('pinned rooms sort to the top, order kept inside each group', () {
    final rooms = [room('a', 'A'), room('b', 'B'), room('c', 'C')];
    final sorted = AppState.sortPinnedFirst(rooms, {'c', 'a'});
    expect(sorted.map((r) => r.id), ['a', 'c', 'b']);
    expect(AppState.sortPinnedFirst(rooms, {}), rooms);
  });

  test('home list keeps pinned room on top across country chips', () {
    final state = AppState();
    state.liveRooms = [
      room('pk1', 'Pakistan room'),
      room('ae1', 'UAE room', country: 'AE'),
      room('pk2', 'Second Pakistan room'),
    ];
    state.pinnedRoomIds.add('ae1');
    state.homeCountry = 'Pakistan';
    expect(state.homeRoomList().map((r) => r.id), ['ae1', 'pk1', 'pk2']);
    state.homeCountry = 'Hot';
    expect(state.homeRoomList().first.id, 'ae1');
  });

  testWidgets('room card shows pin button and Pinned badge', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState()..pinnedRoomIds.add('a');
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: Scaffold(body: RoomCard(room: room('a', 'Pinned room'))),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pinned'), findsOneWidget);
    expect(find.byIcon(Icons.push_pin), findsWidgets);
    expect(find.byTooltip('Unpin room'), findsOneWidget);
  });

  testWidgets('unpinned room card offers Pin room', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(),
        child: MaterialApp(
          home: Scaffold(
            body: RoomCard(
              room: room('b', 'A very long room title that must not overflow'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pinned'), findsNothing);
    expect(find.byTooltip('Pin room'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('most recently pinned room is first on home', () {
    final state = AppState();
    state.liveRooms = [room('a', 'A'), room('b', 'B'), room('c', 'C')];
    state.pinnedRoomIds.addAll(['a', 'c']);
    state.pinnedRoomOrder.addAll(['c', 'a']);
    expect(state.homeRoomList().map((r) => r.id), ['c', 'a', 'b']);
  });

  test('pinned room stays on top of My tab without following host', () {
    final state = AppState();
    state.liveRooms = [room('a', 'A'), room('b', 'B')];
    state.pinnedRoomIds.add('b');
    state.pinnedRoomOrder.add('b');
    state.homeTab = 'My';
    expect(state.homeTabRooms().map((r) => r.id), ['b']);
  });

  testWidgets('home grid card has visible pin and unpin button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState();
    Widget card() => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 170,
            height: 196,
            child: RoomCard(room: room('g', 'Grid room'), grid: true),
          ),
        ),
      ),
    );
    await tester.pumpWidget(card());
    await tester.pump();
    expect(find.byTooltip('Pin room'), findsOneWidget);
    expect(find.text('Pinned'), findsNothing);
    state.pinnedRoomIds.add('g');
    await tester.pumpWidget(card());
    await tester.pump();
    expect(find.byTooltip('Unpin room'), findsOneWidget);
    expect(find.text('Pinned'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('globally pinned rooms stay on top for a normal account', () {
    final state = AppState();
    state.liveRooms = [
      room('a', 'A'),
      room('b', 'B'),
      room('c', 'C'),
      room('d', 'D', country: 'AE'),
    ];
    // Global Manager pinned c first, then d: latest pin on top.
    state.globalPinnedRoomIds.addAll(['c', 'd']);
    state.globalPinnedRoomOrder.addAll(['d', 'c']);
    // This account personally pinned b; global pins still come first.
    state.pinnedRoomIds.add('b');
    state.pinnedRoomOrder.add('b');
    expect(state.homeRoomList().map((r) => r.id), ['d', 'c', 'b', 'a']);
    expect(state.isRoomPinned('d'), isTrue);
    expect(state.isRoomPinnedByMe('d'), isFalse);
    // Country chip does not push a globally pinned room down.
    state.homeCountry = 'Pakistan';
    expect(state.homeRoomList().map((r) => r.id), ['d', 'c', 'b', 'a']);
    // My tab keeps globally pinned rooms on top too.
    state.homeCountry = 'Hot';
    state.homeTab = 'My';
    expect(state.homeTabRooms().map((r) => r.id), ['d', 'c', 'b']);
  });

  testWidgets('globally pinned card shows badge for normal account', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState()..globalPinnedRoomIds.add('a');
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: Scaffold(body: RoomCard(room: room('a', 'Global room'))),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Pinned'), findsOneWidget);
    // A normal account can still pin it personally; only the
    // Global Manager unpins it for everyone.
    expect(find.byTooltip('Pin room'), findsOneWidget);
    expect(find.byTooltip('Unpin room for everyone'), findsNothing);
  });

  testWidgets('pinned rooms show as normal cards without TOP frames', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    for (final size in const [Size(320, 700), Size(360, 800), Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final state = AppState()
        ..globalPinnedRoomIds.addAll(['a', 'b'])
        ..globalPinnedRoomOrder.addAll(['a', 'b']);
      state.liveRooms = [
        room('a', "JOKER's Room"),
        room('b', "Haroon's Room"),
        room('c', 'Third room'),
      ];
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byType(RoomCard).first,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      final cards = find.byType(RoomCard);
      expect(cards, findsAtLeastNWidgets(2), reason: '$size');
      final first = tester.getRect(cards.at(0));
      final second = tester.getRect(cards.at(1));
      expect(first.width, closeTo(second.width, 0.01), reason: '$size');
      expect(first.height, closeTo(second.height, 0.01), reason: '$size');
      expect(first.top, closeTo(second.top, 0.01), reason: '$size');
      expect(find.text('Pinned'), findsNWidgets(2), reason: '$size');
      expect(find.text('Join'), findsAtLeastNWidgets(2), reason: '$size');
      final images = tester
          .widgetList<Image>(find.byType(Image))
          .map((image) => image.image)
          .whereType<AssetImage>()
          .map((image) => image.assetName);
      expect(
        images.where((name) => name.contains('pinned-frame')),
        isEmpty,
        reason: '$size',
      );
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    }
    final home = File('lib/views/home/home_screen.dart').readAsStringSync();
    expect(home, isNot(contains('TopPinnedRoomRow')));
    expect(
      home.indexOf('_flags(state)'),
      lessThan(home.indexOf('SliverGrid(')),
    );
    final card = File('lib/widgets/room_card.dart').readAsStringSync();
    expect(card, isNot(contains('pinned-frame')));
  });

  test('global pin wiring and rules are in place', () {
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    final service = File('lib/services/social_service.dart').readAsStringSync();
    final card = File('lib/widgets/room_card.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(service, contains("collection('globalPinnedRooms')"));
    expect(state, contains('globalPinnedRoomIdsStream'));
    expect(state, contains('_toggleGlobalPinRoom'));
    expect(card, contains('Pin room for everyone'));
    expect(rules, contains('match /globalPinnedRooms/{w}{'));
    expect(
      rules,
      contains(
        'allow create,update:if z26()&&w.size()<=128&&'
        "kh(['roomId','pinnedBy','createdAt'])",
      ),
    );
    expect(rules, contains('allow delete:if z26();}'));
  });

  testWidgets('normal grid cards do not overflow on small screens', (
    tester,
  ) async {
    for (final size in [Size(320, 700), Size(360, 800), Size(412, 915)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final state = AppState()..pinnedRoomIds.add('x');
      RoomModel big(String id) => RoomModel(
        id: id,
        title: 'A very long room title that must stay on one line only',
        hostId: 1,
        hostUid: 'host-$id',
        hostName: 'Host',
        category: 'Birthday',
        online: 987654321,
        coins: 260316658,
      );
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            home: Scaffold(
              body: GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                childAspectRatio: ((size.width - 44) / 2) / 200,
                children: [
                  RoomCard(room: big('x'), grid: true),
                  RoomCard(room: big('y'), grid: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Join'), findsNWidgets(2), reason: '$size');
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    }
  });
}
