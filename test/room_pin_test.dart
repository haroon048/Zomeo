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

  testWidgets('TOP 1 and TOP 2 frames follow the global pin order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState()
      ..globalPinnedRoomIds.addAll(['a', 'b', 'c'])
      ..globalPinnedRoomOrder.addAll(['b', 'a', 'c']);
    state.liveRooms = [
      room('a', 'Room A'),
      room('b', 'Room B'),
      room('c', 'Room C'),
    ];
    // Latest global pin first: b is TOP 1, a is TOP 2, c stays normal.
    final ordered = state.homeRoomList();
    expect(ordered.map((r) => r.id), ['b', 'a', 'c']);
    Widget cards() => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 300,
                  child: RoomCard(room: ordered[0], grid: true, topRank: 1),
                ),
              ),
              Expanded(
                child: SizedBox(
                  height: 300,
                  child: RoomCard(room: ordered[1], grid: true, topRank: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpWidget(cards());
    await tester.pump();
    expect(find.text('Room B'), findsOneWidget);
    expect(find.text('Room A'), findsOneWidget);
    expect(find.text('Pinned'), findsNWidgets(2));
    expect(find.text('LIVE'), findsNWidgets(2));
    expect(find.text('Chat'), findsNWidgets(2));
    expect(find.text('Join'), findsNWidgets(2));
    final images = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName)
        .toList();
    expect(images, contains(RoomCard.topFrameAsset(1)));
    expect(images, contains(RoomCard.topFrameAsset(2)));
    expect(tester.takeException(), isNull);
    // The moving frame assets are really in the bundle.
    for (final rank in [1, 2]) {
      final file = File(RoomCard.topFrameAsset(rank));
      expect(file.existsSync(), isTrue, reason: RoomCard.topFrameAsset(rank));
      expect(file.lengthSync(), greaterThan(10000));
    }
    // Home gives the frames only to the first two globally pinned
    // rooms; a third pinned room and personal pins stay normal.
    final home = File('lib/views/home/home_screen.dart').readAsStringSync();
    expect(home, contains('state.isRoomGloballyPinned(room.id)'));
    expect(home, contains('.take(2)'));
    expect(home, contains('TopPinnedRoomRow(rooms: topPinned)'));
    final card = File('lib/widgets/room_card.dart').readAsStringSync();
    expect(card, contains('topRank: index + 1'));
  });

  testWidgets('TOP 1 and TOP 2 cards are equal side by side', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final state = AppState()
      ..globalPinnedRoomIds.addAll(['a', 'b', 'c'])
      ..globalPinnedRoomOrder.addAll(['a', 'b', 'c']);
    Widget row(List<RoomModel> rooms) => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TopPinnedRoomRow(rooms: rooms),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      row([
        room('a', "JOKER's Room"),
        room('b', "Haroon's Room"),
        room('c', 'Third room'),
      ]),
    );
    await tester.pump();
    final cards = find.byType(RoomCard);
    expect(cards, findsNWidgets(2));
    final first = tester.getRect(cards.at(0));
    final second = tester.getRect(cards.at(1));
    expect(first.width, closeTo(second.width, 0.01));
    expect(first.height, closeTo(second.height, 0.01));
    expect(first.top, second.top);
    expect(first.left, lessThan(second.left));
    expect(first.width, (320 - 24 - TopPinnedRoomRow.gap) / 2);
    expect(
      first.height,
      closeTo(first.width / TopPinnedRoomRow.frameAspectRatio, 0.01),
    );
    // Proportions measured from the sample picture: Pinned badge
    // near 21% of card height, LIVE near 55%, room name near 65%,
    // both cards identical.
    final badge = tester.getRect(find.text('Pinned').first);
    expect((badge.top - first.top) / first.height, closeTo(0.21, 0.03));
    final live = tester.getRect(find.text('LIVE').first);
    expect((live.center.dy - first.top) / first.height, closeTo(0.55, 0.04));
    final name = tester.getRect(find.text("JOKER's Room"));
    expect((name.top - first.top) / first.height, closeTo(0.64, 0.04));
    expect(find.text('Third room'), findsNothing);
    expect(find.text('Pinned'), findsNWidgets(2));
    expect(find.text('LIVE'), findsNWidgets(2));
    expect(find.text('Chat'), findsNWidgets(2));
    expect(find.text('Join'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    // One pinned room: same half-width card, centred, not stretched.
    await tester.pumpWidget(row([room('a', "JOKER's Room")]));
    await tester.pump();
    final single = tester.getRect(find.byType(RoomCard));
    expect(single.width, closeTo(first.width, 0.01));
    expect(single.height, closeTo(first.height, 0.01));
    expect(single.center.dx, closeTo(160, 0.01));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TOP frames are first rooms row under the country flags', (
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
      // Home order stays search, banner, tabs, ranking cards,
      // Global Room header, country flags, then rooms. Scroll the
      // rooms list into view and measure the TOP row there.
      await tester.scrollUntilVisible(
        find.byType(TopPinnedRoomRow),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      final cards = find.byType(RoomCard);
      expect(cards, findsAtLeastNWidgets(2), reason: '$size');
      final first = tester.getRect(cards.at(0));
      final second = tester.getRect(cards.at(1));
      // ignore: avoid_print
      print('TOP measure $size first=$first second=$second');
      expect(first.width, closeTo(second.width, 0.01), reason: '$size');
      expect(first.height, closeTo(second.height, 0.01), reason: '$size');
      expect(first.top, closeTo(second.top, 0.01), reason: '$size');
      expect(first.left, closeTo(6, 0.01), reason: '$size');
      expect(second.right, closeTo(size.width - 6, 0.01), reason: '$size');
      // Whole frame, crown to Join, inside the viewport once the
      // rooms list is scrolled into view.
      expect(first.top, greaterThanOrEqualTo(0), reason: '$size');
      expect(first.bottom, lessThanOrEqualTo(size.height), reason: '$size');
      expect(second.bottom, lessThanOrEqualTo(size.height), reason: '$size');
      expect(find.text('Pinned'), findsNWidgets(2), reason: '$size');
      // The third, normal room below may also be built after
      // scrolling, so Join appears at least on the two TOP cards.
      expect(find.text('Join'), findsAtLeastNWidgets(2), reason: '$size');
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    }
    final home = File('lib/views/home/home_screen.dart').readAsStringSync();
    // Placement: after search, ranking cards, Global Room header
    // and country flags, as the first row of the rooms list,
    // before the normal rooms grid.
    final topRow = home.indexOf('TopPinnedRoomRow(rooms: topPinned)');
    expect(topRow, greaterThan(home.indexOf('_searchBar()')));
    expect(topRow, greaterThan(home.indexOf('_rankingCards(state)')));
    expect(topRow, greaterThan(home.indexOf('_globalRoomHeader(state)')));
    expect(topRow, greaterThan(home.indexOf('_flags(state)')));
    expect(topRow, lessThan(home.indexOf('SliverGrid(')));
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
