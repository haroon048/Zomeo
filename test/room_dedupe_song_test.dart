import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/views/room/room_music_sheet.dart';

RoomModel room({
  required String id,
  String title = "Haroon's Room",
  String hostUid = 'u1',
  String roomNumber = '',
  int online = 0,
  int coins = 0,
  DateTime? createdAt,
}) => RoomModel(
  id: id,
  title: title,
  hostId: 0,
  hostUid: hostUid,
  category: 'Chat',
  online: online,
  roomNumber: roomNumber,
  coins: coins,
  createdAt: createdAt,
);

void main() {
  test('double rooms show once, live copy wins', () {
    final personal = room(id: 'personal_u1', roomNumber: '1111111');
    final copy = room(id: 'abc', online: 3, roomNumber: '2222222');
    final otherHostSameName = room(id: 'xyz', hostUid: 'u2');
    final differentRoom = room(id: 'def', title: 'Music Night');

    final deduped = RoomModel.dedupe([
      personal,
      copy,
      otherHostSameName,
      differentRoom,
    ]);

    expect(deduped.map((r) => r.id), ['abc', 'xyz', 'def']);
    expect(RoomModel.duplicateIds([personal, copy, differentRoom]), {
      'personal_u1',
      'abc',
    });
  });

  test('same room number is a duplicate even if names differ', () {
    final a = room(id: 'a', title: 'One', roomNumber: '1234567');
    final b = room(
      id: 'b',
      title: 'Two',
      hostUid: 'u2',
      roomNumber: '1234567',
      coins: 500,
    );
    expect(RoomModel.dedupe([a, b]).single.id, 'b');
  });

  test('personal room is marked and delete is wired with rules', () {
    expect(room(id: 'personal_u1').isPersonalRoom, isTrue);
    expect(room(id: 'abc').isPersonalRoom, isFalse);

    final rules = File('firestore.rules').readAsStringSync();
    expect(
      rules,
      contains("allow delete:if z26()||(!w.matches('personal_.*')&&"),
    );
    expect(rules, contains('match /roomNumbers/{uq}{'));

    final edit = File(
      'lib/views/room/edit_room_screen.dart',
    ).readAsStringSync();
    expect(edit, contains('Delete room'));
    expect(edit, contains('delete-room-button'));

    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains('Duplicate'));
    expect(panel, contains('Delete Room'));
  });

  testWidgets('song bar is hidden when no song is on', (tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: Scaffold(body: RoomMusicMiniPlayer())),
      ),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('room-song-option')), findsNothing);
    expect(find.text('Song — tap to add / play a song'), findsNothing);
    expect(find.byIcon(Icons.skip_next), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
