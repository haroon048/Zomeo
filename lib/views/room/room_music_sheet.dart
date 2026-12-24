import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../services/audio_picker_service.dart';
import '../../services/error_text.dart';
import '../../services/room_music_service.dart';
import '../../theme/app_theme.dart';

Future<void> showRoomMusicSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppTheme.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const RoomMusicSheet(),
  );
}

class RoomMusicMiniPlayer extends StatelessWidget {
  const RoomMusicMiniPlayer({super.key, this.onClose});

  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final music = state.roomMusic;
    return GestureDetector(
      key: const ValueKey('room-song-option'),
      onTap: music == null ? () => showRoomMusicSheet(context) : null,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        ),
        child: Row(
          children: [
            _MusicDisc(playing: music?.playing ?? false, size: 34),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                music?.title ?? 'Song — tap to add / play a song',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  12.5,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            if (music != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: state.isRoomMusicOwner
                    ? () => state.playAdjacentRoomMusic(-1)
                    : null,
                icon: const Icon(Icons.skip_previous, color: Colors.white),
              ),
            IconButton(
              key: const ValueKey('room-music-play-pause'),
              visualDensity: VisualDensity.compact,
              tooltip: music?.playing == true ? 'Pause music' : 'Play music',
              onPressed: music != null && state.canControlRoomMusic
                  ? () => state.toggleRoomMusicPlayback()
                  : () => showRoomMusicSheet(context),
              icon: Icon(
                music?.playing == true
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                color: AppTheme.gold2,
                size: 34,
              ),
            ),
            if (music != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: state.isRoomMusicOwner
                    ? () => state.playAdjacentRoomMusic(1)
                    : null,
                icon: const Icon(Icons.skip_next, color: Colors.white),
              ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Music library',
              onPressed: () => showRoomMusicSheet(context),
              icon: const Icon(Icons.queue_music, color: Colors.white),
            ),
            if (music != null && state.canControlRoomMusic)
              IconButton(
                key: const ValueKey('room-music-close'),
                visualDensity: VisualDensity.compact,
                tooltip: 'Close music for everyone',
                onPressed: () async {
                  try {
                    await state.stopRoomMusic();
                    onClose?.call();
                  } catch (_) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Could not close the music. Please try again.',
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                    ),
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 18),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RoomMusicSheet extends StatefulWidget {
  const RoomMusicSheet({super.key});

  @override
  State<RoomMusicSheet> createState() => _RoomMusicSheetState();
}

class _RoomMusicSheetState extends State<RoomMusicSheet> {
  final _searchCtrl = TextEditingController();
  String _category = 'All';
  String _uploadCategory = 'Trending';
  bool _busy = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _addMusic(AppState state) async {
    if (_busy || state.roomMusicLoading) return;
    try {
      final file = await AudioPickerService.pickAudio();
      if (file == null || !mounted) return;
      if (file.size > 25 * 1024 * 1024) {
        _show('This song is larger than 25 MB. Please select a smaller song.');
        return;
      }
      setState(() => _busy = true);
      // Song starts playing on this phone right away while it uploads;
      // the room broadcast then joins at the same position.
      final startedAt = DateTime.now();
      if (state.canPlayRoomMusic) {
        await state.previewLocalMusic(file.path);
      }
      final item = await state.addMusicToLibrary(
        filePath: file.path,
        sizeBytes: file.size,
        filename: file.name,
        category: _uploadCategory,
      );
      if (!mounted) return;
      _show('Added to the music library.');
      if (state.canPlayRoomMusic) {
        await state.playRoomMusicItem(
          item,
          positionMs: DateTime.now().difference(startedAt).inMilliseconds,
        );
      }
    } catch (error) {
      await state.stopLocalMusicPreview();
      if (mounted) _show(friendlyErrorText('Could not add music', error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) _show(friendlyErrorText('Music action failed', error));
    }
  }

  Future<void> _delete(AppState state, MusicLibraryItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete song?'),
        content: Text(
          '"${item.title}" will be deleted from the music library.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _run(() => state.deleteMusicFromLibrary(item));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final music = state.roomMusic;
    final query = _searchCtrl.text.trim().toLowerCase();
    final items = state.musicLibrary.where((item) {
      final categoryOk = _category == 'All' || item.category == _category;
      final queryOk = query.isEmpty || item.title.toLowerCase().contains(query);
      return categoryOk && queryOk;
    }).toList();
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.88,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new, size: 20),
                    ),
                    Expanded(
                      child: Text(
                        'My Music',
                        textAlign: TextAlign.center,
                        style: AppTheme.display(19),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search song',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppTheme.card2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              _PlayerCard(
                state: state,
                onPrevious: () => _run(() => state.playAdjacentRoomMusic(-1)),
                onNext: () => _run(() => state.playAdjacentRoomMusic(1)),
                onToggle: () => _run(state.toggleRoomMusicPlayback),
                onLoop: () => _run(state.toggleRoomMusicLoop),
                onStop: () => _run(state.stopRoomMusic),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    for (final category in [
                      'All',
                      ...MusicLibraryItem.categories,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: _category == category,
                          onSelected: (_) {
                            setState(() {
                              _category = category;
                              if (category != 'All') {
                                _uploadCategory = category;
                              }
                            });
                          },
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Playlist (${items.length})',
                        style: AppTheme.display(16),
                      ),
                    ),
                    Text(
                      'Add category: $_uploadCategory',
                      style: AppTheme.body(11.5, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? _EmptyMusic(
                        error: state.musicLibraryError,
                        hasAny: state.musicLibrary.isNotEmpty,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final current =
                              music?.libraryId == item.id ||
                              music?.url == item.url;
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4,
                            ),
                            leading: _MusicDisc(
                              playing: current && (music?.playing ?? false),
                              size: 42,
                            ),
                            title: Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w800,
                                color: current
                                    ? AppTheme.violet
                                    : AppTheme.text,
                              ),
                            ),
                            subtitle: Text(
                              '${item.category} • ${_formatBytes(item.sizeBytes)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  current && (music?.playing ?? false)
                                      ? Icons.graphic_eq
                                      : Icons.play_arrow,
                                  color: const Color(0xFF00BFA6),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () => _delete(state, item),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: AppTheme.err,
                                  ),
                                ),
                              ],
                            ),
                            onTap: () {
                              if (!state.canPlayRoomMusic) {
                                _show('Take a mic seat first to play music.');
                                return;
                              }
                              _run(() => state.playRoomMusicItem(item));
                            },
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  state.canPlayRoomMusic
                      ? 'The song will be uploaded so everyone in the room can hear it. Max 25 MB.'
                      : 'Take a mic seat to play music. The song will be uploaded so everyone in the room can hear it. Max 25 MB.',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(11.5, color: AppTheme.muted),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: TextButton.icon(
                      onPressed: _busy || state.roomMusicLoading
                          ? null
                          : () => _addMusic(state),
                      icon: _busy || state.roomMusicLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.add_circle_outline,
                              color: Colors.white,
                            ),
                      label: Text(
                        _busy || state.roomMusicLoading
                            ? state.roomMusicUploadProgress != null
                                  ? 'Uploading ${(state.roomMusicUploadProgress! * 100).round()}% — song is playing'
                                  : 'Uploading music...'
                            : 'Add Music',
                        style: AppTheme.display(16, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return 'song';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(mb >= 10 ? 0 : 1)} MB';
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.state,
    required this.onPrevious,
    required this.onNext,
    required this.onToggle,
    required this.onLoop,
    required this.onStop,
  });

  final AppState state;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onToggle;
  final VoidCallback onLoop;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final music = state.roomMusic;
    final player = state.roomMusicService.player;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2B0B10), Color(0xFF7A0E18)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _MusicDisc(playing: music?.playing ?? false, size: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      music?.title ?? 'No music playing',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(17, color: Colors.white),
                    ),
                    Text(
                      music == null
                          ? 'Select a song from your mobile with Add Music'
                          : '${music.category} • ${music.ownerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        12,
                        color: Colors.white.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Loop',
                onPressed: music != null && state.canControlRoomMusic
                    ? onLoop
                    : null,
                icon: Icon(
                  Icons.repeat_one,
                  color: music?.loop == true ? AppTheme.gold2 : Colors.white70,
                ),
              ),
              IconButton(
                tooltip: 'Stop',
                onPressed: music != null && state.canControlRoomMusic
                    ? onStop
                    : null,
                icon: const Icon(
                  Icons.stop_circle_outlined,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          StreamBuilder<Duration>(
            stream: player.positionStream,
            initialData: player.position,
            builder: (context, snapshot) {
              final duration = player.duration ?? Duration.zero;
              final position = snapshot.data ?? Duration.zero;
              final max = duration.inMilliseconds <= 0
                  ? 1.0
                  : duration.inMilliseconds.toDouble();
              final value = position.inMilliseconds.clamp(0, max).toDouble();
              return Row(
                children: [
                  Text(
                    _formatDuration(position),
                    style: AppTheme.body(11, color: Colors.white70),
                  ),
                  Expanded(
                    child: Slider(
                      value: value,
                      max: max,
                      activeColor: AppTheme.gold2,
                      inactiveColor: Colors.white24,
                      onChanged: music != null && state.canControlRoomMusic
                          ? (_) {}
                          : null,
                      onChangeEnd: music != null && state.canControlRoomMusic
                          ? (value) => state.seekRoomMusic(
                              Duration(milliseconds: value.round()),
                            )
                          : null,
                    ),
                  ),
                  Text(
                    _formatDuration(duration),
                    style: AppTheme.body(11, color: Colors.white70),
                  ),
                ],
              );
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: music != null && state.isRoomMusicOwner
                    ? onPrevious
                    : null,
                icon: const Icon(Icons.skip_previous, color: Colors.white),
              ),
              IconButton(
                iconSize: 46,
                onPressed: music != null && state.canControlRoomMusic
                    ? onToggle
                    : null,
                icon: Icon(
                  music?.playing == true
                      ? Icons.pause_circle_filled
                      : Icons.play_circle_filled,
                  color: AppTheme.gold2,
                ),
              ),
              IconButton(
                onPressed: music != null && state.isRoomMusicOwner
                    ? onNext
                    : null,
                icon: const Icon(Icons.skip_next, color: Colors.white),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.volume_up, color: Colors.white70, size: 20),
              SizedBox(
                width: 92,
                child: Slider(
                  value: state.roomMusicVolume,
                  activeColor: Colors.white,
                  inactiveColor: Colors.white24,
                  onChanged: (value) => state.setRoomMusicVolume(value),
                ),
              ),
            ],
          ),
          if (state.roomMusicError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                state.roomMusicError!,
                textAlign: TextAlign.center,
                style: AppTheme.body(11.5, color: const Color(0xFFFFB4B4)),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}

class _EmptyMusic extends StatelessWidget {
  const _EmptyMusic({required this.error, required this.hasAny});

  final String? error;
  final bool hasAny;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.library_music_outlined, size: 72, color: AppTheme.line),
            const SizedBox(height: 12),
            Text(
              error ??
                  (hasAny
                      ? 'There are no songs in this category/search.'
                      : 'No music can be displayed'),
              textAlign: TextAlign.center,
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _MusicDisc extends StatefulWidget {
  const _MusicDisc({required this.playing, required this.size});

  final bool playing;
  final double size;

  @override
  State<_MusicDisc> createState() => _MusicDiscState();
}

class _MusicDiscState extends State<_MusicDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (widget.playing) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant _MusicDisc oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.playing && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [Color(0xFFE8B923), Color(0xFF2B0B10), Color(0xFF180307)],
            stops: [0.18, 0.42, 1],
          ),
          border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(
          Icons.music_note,
          size: widget.size * 0.42,
          color: Colors.white,
        ),
      ),
    );
  }
}
