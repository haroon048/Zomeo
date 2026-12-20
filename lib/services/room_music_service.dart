import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:just_audio/just_audio.dart';

class RoomMusicState {
  const RoomMusicState({
    required this.url,
    required this.title,
    required this.ownerUid,
    required this.ownerName,
    required this.playing,
    required this.positionMs,
    required this.startedAtEpochMs,
    this.loop = false,
    this.libraryId = '',
    this.category = 'Trending',
  });

  final String url;
  final String title;
  final String ownerUid;
  final String ownerName;
  final bool playing;
  final int positionMs;
  final int startedAtEpochMs;
  final bool loop;
  final String libraryId;
  final String category;

  bool get hasTrack => url.isNotEmpty;

  Duration positionAt(DateTime now) {
    var ms = positionMs;
    if (playing && startedAtEpochMs > 0) {
      ms += now.millisecondsSinceEpoch - startedAtEpochMs;
    }
    return Duration(milliseconds: ms < 0 ? 0 : ms);
  }

  Map<String, dynamic> toMap() => {
    'url': url,
    'title': title,
    'ownerUid': ownerUid,
    'ownerName': ownerName,
    'playing': playing,
    'positionMs': positionMs,
    'startedAtEpochMs': startedAtEpochMs,
    'loop': loop,
    'libraryId': libraryId,
    'category': category,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  factory RoomMusicState.fromMap(Map<String, dynamic> data) {
    return RoomMusicState(
      url: data['url'] as String? ?? '',
      title: data['title'] as String? ?? '',
      ownerUid: data['ownerUid'] as String? ?? '',
      ownerName: data['ownerName'] as String? ?? '',
      playing: data['playing'] as bool? ?? false,
      positionMs: (data['positionMs'] as num?)?.toInt() ?? 0,
      startedAtEpochMs: (data['startedAtEpochMs'] as num?)?.toInt() ?? 0,
      loop: data['loop'] as bool? ?? false,
      libraryId: data['libraryId'] as String? ?? '',
      category: data['category'] as String? ?? 'Trending',
    );
  }

  RoomMusicState copyWith({
    bool? playing,
    int? positionMs,
    int? startedAtEpochMs,
    bool? loop,
  }) {
    return RoomMusicState(
      url: url,
      title: title,
      ownerUid: ownerUid,
      ownerName: ownerName,
      playing: playing ?? this.playing,
      positionMs: positionMs ?? this.positionMs,
      startedAtEpochMs: startedAtEpochMs ?? this.startedAtEpochMs,
      loop: loop ?? this.loop,
      libraryId: libraryId,
      category: category,
    );
  }
}

class MusicLibraryItem {
  const MusicLibraryItem({
    required this.id,
    required this.title,
    required this.url,
    required this.category,
    required this.sizeBytes,
  });

  static const categories = [
    'Trending',
    'Love',
    'Sad',
    'Happy',
    'Rock',
    'Classic',
  ];

  final String id;
  final String title;
  final String url;
  final String category;
  final int sizeBytes;

  Map<String, dynamic> toMap() => {
    'title': title,
    'url': url,
    'category': category,
    'sizeBytes': sizeBytes,
    'createdAt': FieldValue.serverTimestamp(),
  };

  factory MusicLibraryItem.fromMap(String id, Map<String, dynamic> data) {
    return MusicLibraryItem(
      id: id,
      title: data['title'] as String? ?? 'Untitled song',
      url: data['url'] as String? ?? '',
      category: data['category'] as String? ?? 'Trending',
      sizeBytes: (data['sizeBytes'] as num?)?.toInt() ?? 0,
    );
  }
}

class RoomMusicService {
  RoomMusicService({FirebaseFirestore? firestore, AudioPlayer? player})
    : _firestore = firestore,
      player =
          player ??
          AudioPlayer(
            handleInterruptions: false,
            handleAudioSessionActivation: false,
          );

  final FirebaseFirestore? _firestore;
  final AudioPlayer player;
  String? _loadedUrl;
  int _syncGeneration = 0;
  StreamSubscription<PlayerState>? _completionSub;
  void Function()? onCompleted;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  DocumentReference<Map<String, dynamic>> _doc(String roomId) => firestore
      .collection('rooms')
      .doc(roomId)
      .collection('music')
      .doc('current');

  Stream<RoomMusicState?> watch(String roomId) {
    if (!isReady) return const Stream.empty();
    return _doc(roomId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (data == null) return null;
      final state = RoomMusicState.fromMap(data);
      return state.hasTrack ? state : null;
    });
  }

  CollectionReference<Map<String, dynamic>> _library(String uid) =>
      firestore.collection('users').doc(uid).collection('musicLibrary');

  Stream<List<MusicLibraryItem>> watchLibrary(String uid) {
    if (!isReady || uid.isEmpty) return const Stream.empty();
    return _library(uid)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => MusicLibraryItem.fromMap(doc.id, doc.data()))
              .where((item) => item.url.isNotEmpty)
              .toList(),
        );
  }

  Future<MusicLibraryItem> addToLibrary(
    String uid,
    MusicLibraryItem item,
  ) async {
    final ref = _library(uid).doc();
    final saved = MusicLibraryItem(
      id: ref.id,
      title: item.title,
      url: item.url,
      category: item.category,
      sizeBytes: item.sizeBytes,
    );
    await ref.set(saved.toMap());
    return saved;
  }

  Future<void> deleteFromLibrary(String uid, String itemId) =>
      _library(uid).doc(itemId).delete();

  Future<void> publish(String roomId, RoomMusicState state) async {
    await _doc(roomId).set(state.toMap());
  }

  Future<void> stopBroadcast(String roomId) async {
    await _doc(roomId).delete();
  }

  /// Cloudinary delivery at 96 kbps: every room member streams a much
  /// smaller file than the original upload, so the song starts fast on
  /// slow internet instead of buffering the full-size song.
  static String streamUrlFor(String url) {
    const marker = '/video/upload/';
    final index = url.indexOf(marker);
    if (index < 0 || !url.contains('res.cloudinary.com')) return url;
    final rest = url.substring(index + marker.length);
    if (rest.startsWith('br_')) return url;
    return '${url.substring(0, index + marker.length)}br_96k/$rest';
  }

  /// Instant local playback from the picked file while it uploads, so the
  /// owner hears the song right away instead of waiting for the upload.
  Future<void> playLocalFile(String filePath) async {
    _syncGeneration++;
    _loadedUrl = null;
    await player.setFilePath(filePath);
    unawaited(player.play());
  }

  Future<void> sync(RoomMusicState? state) async {
    final generation = ++_syncGeneration;
    _completionSub ??= player.playerStateStream.listen((playerState) {
      if (playerState.processingState == ProcessingState.completed) {
        onCompleted?.call();
      }
    });
    if (state == null || !state.hasTrack) {
      _loadedUrl = null;
      await player.stop();
      return;
    }
    final target = state.positionAt(DateTime.now());
    try {
      await player.setLoopMode(state.loop ? LoopMode.one : LoopMode.off);
      if (_loadedUrl != state.url) {
        _loadedUrl = state.url;
        try {
          await player.setUrl(streamUrlFor(state.url), initialPosition: target);
        } catch (_) {
          // Transformed delivery unavailable: fall back to the original.
          await player.setUrl(state.url, initialPosition: target);
        }
      } else {
        final drift = (player.position - target).abs();
        if (drift > const Duration(milliseconds: 2500)) {
          await player.seek(target);
        }
      }
      if (generation != _syncGeneration) return;
      if (state.playing) {
        if (!player.playing) unawaited(player.play());
      } else if (player.playing) {
        await player.pause();
      }
    } catch (_) {
      if (_loadedUrl == state.url) _loadedUrl = null;
      rethrow;
    }
  }

  Future<void> setVolume(double volume) =>
      player.setVolume(volume.clamp(0, 1).toDouble());

  Future<void> stopLocal() async {
    _syncGeneration++;
    _loadedUrl = null;
    await player.stop();
  }

  Future<void> dispose() async {
    await _completionSub?.cancel();
    await player.dispose();
  }
}
