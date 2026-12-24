import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/room_music_service.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/room/room_music_sheet.dart';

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

  test('room music position syncs from broadcast start time', () {
    final start = DateTime.fromMillisecondsSinceEpoch(100000);
    final music = RoomMusicState(
      url: 'https://res.cloudinary.com/lvjjcyef/video/upload/song.mp3',
      title: 'Song',
      ownerUid: 'u1',
      ownerName: 'Haroon',
      playing: true,
      positionMs: 5000,
      startedAtEpochMs: start.millisecondsSinceEpoch,
      loop: true,
      category: 'Love',
    );
    expect(
      music.positionAt(start.add(const Duration(seconds: 7))),
      const Duration(seconds: 12),
    );
    expect(
      music
          .copyWith(playing: false)
          .positionAt(start.add(const Duration(minutes: 1))),
      const Duration(seconds: 5),
    );
    expect(MusicLibraryItem.categories, [
      'Trending',
      'Love',
      'Sad',
      'Happy',
      'Rock',
      'Classic',
    ]);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /musicLibrary/{itemId}'));
    expect(rules, contains('match /music/{musicId}'));
    expect(rules, contains('res[.]cloudinary[.]com'));
    expect(
      RoomMusicService.streamUrlFor(
        'https://res.cloudinary.com/lvjjcyef/video/upload/v1/song.mp3',
      ),
      'https://res.cloudinary.com/lvjjcyef/video/upload/br_96k/v1/song.mp3',
    );
    expect(
      RoomMusicService.streamUrlFor('https://example.com/song.mp3'),
      'https://example.com/song.mp3',
    );
  });

  testWidgets('music library sheet and mini player render', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final state = AppState();
    state.musicLibrary = const [
      MusicLibraryItem(
        id: 'song1',
        title: 'Dil Diyan Gallan',
        url: 'https://res.cloudinary.com/lvjjcyef/video/upload/song.mp3',
        category: 'Love',
        sizeBytes: 4 * 1024 * 1024,
      ),
      MusicLibraryItem(
        id: 'song2',
        title: 'Rock Night',
        url: 'https://res.cloudinary.com/lvjjcyef/video/upload/rock.mp3',
        category: 'Rock',
        sizeBytes: 5 * 1024 * 1024,
      ),
    ];
    final key = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: AppTheme.theme,
          home: Scaffold(
            backgroundColor: const Color(0xFF241243),
            body: Column(
              children: [
                const RoomMusicMiniPlayer(),
                Expanded(
                  child: RepaintBoundary(
                    key: key,
                    child: const RoomMusicSheet(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Song — tap to add / play a song'), findsNothing);
    expect(find.byKey(const ValueKey('room-song-option')), findsNothing);
    expect(find.text('No music playing'), findsOneWidget);
    expect(find.text('My Music'), findsOneWidget);
    expect(find.text('Trending'), findsOneWidget);
    expect(find.text('Love'), findsWidgets);
    expect(find.text('Dil Diyan Gallan'), findsOneWidget);
    expect(find.text('Add Music'), findsOneWidget);
    expect(tester.takeException(), isNull);

    state.authUid = 'u1';
    state.roomMusic = const RoomMusicState(
      url: 'https://res.cloudinary.com/lvjjcyef/video/upload/song.mp3',
      title: 'Dil Diyan Gallan',
      ownerUid: 'u1',
      ownerName: 'Haroon',
      playing: true,
      positionMs: 0,
      startedAtEpochMs: 0,
    );
    state.notifyListeners();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('room-song-option')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-music-close')), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byKey(const ValueKey('room-music-play-pause')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(RoomMusicMiniPlayer),
        matching: find.byIcon(Icons.pause_circle_filled),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-room-music-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });
}
