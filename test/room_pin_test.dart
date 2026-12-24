import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/providers/app_state.dart';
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
}
