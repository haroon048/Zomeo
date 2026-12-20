import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../theme/app_theme.dart';

/// The only room-entry effects: the two supplied videos, played as-is
/// (same picture and music audio) full-screen to everyone in the room
/// when a user with that entry equipped joins. Tap or Skip dismisses.
class EntryEffectOverlay extends StatefulWidget {
  final String effectId;
  final String name;
  final String avatarUrl;
  final VoidCallback onDone;

  const EntryEffectOverlay({
    super.key,
    required this.effectId,
    required this.name,
    required this.avatarUrl,
    required this.onDone,
  });

  static const videoAssets = <String, String>{
    'entry-dancing-cat-princess':
        'assets/entries/entry-dancing-cat-princess.mp4',
    'entry-rose-cat': 'assets/entries/entry-rose-cat.mp4',
  };

  static bool isVideoEntry(String effectId) =>
      videoAssets.containsKey(effectId);

  /// Safety cap only; the overlay normally closes when the video ends.
  static const duration = Duration(seconds: 20);

  static Duration durationFor(String effectId) =>
      isVideoEntry(effectId) ? duration : Duration.zero;

  @override
  State<EntryEffectOverlay> createState() => _EntryEffectOverlayState();
}

class _EntryEffectOverlayState extends State<EntryEffectOverlay> {
  VideoPlayerController? _controller;
  Timer? _capTimer;
  bool _done = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final asset = EntryEffectOverlay.videoAssets[widget.effectId];
    if (asset == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    final controller = VideoPlayerController.asset(asset);
    _controller = controller;
    controller.addListener(_onVideoTick);
    controller
        .initialize()
        .then((_) async {
          if (!mounted || _done) return;
          await controller.setLooping(false);
          await controller.setVolume(1);
          if (!mounted || _done) return;
          setState(() => _ready = true);
          await controller.play();
        })
        .catchError((_) {
          if (mounted) _finish();
        });
    _capTimer = Timer(EntryEffectOverlay.duration, _finish);
  }

  void _onVideoTick() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    final value = controller.value;
    if (value.duration > Duration.zero &&
        value.position >= value.duration - const Duration(milliseconds: 120) &&
        !value.isPlaying) {
      _finish();
    }
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _capTimer?.cancel();
    _controller?.pause();
    widget.onDone();
  }

  @override
  void dispose() {
    _capTimer?.cancel();
    _controller?.removeListener(_onVideoTick);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.black),
          if (controller != null && _ready)
            FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.hardEdge,
              child: SizedBox(
                width: controller.value.size.width,
                height: controller.value.size.height,
                child: VideoPlayer(controller),
              ),
            )
          else
            Image.asset(
              'assets/entries/${widget.effectId}.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const ColoredBox(color: Colors.black),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 28,
            child: SafeArea(
              top: false,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppTheme.gold.withValues(alpha: 0.8),
                    ),
                  ),
                  child: Text(
                    '${widget.name} entered the room',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 14,
            right: 14,
            child: SafeArea(
              child: Material(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: _finish,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      'Skip',
                      style: AppTheme.body(
                        14,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Store / My Dress preview: the video's own poster frame with a play
/// badge, so the card shows exactly what will play on entry.
class EntryEffectPreview extends StatelessWidget {
  final String effectId;

  const EntryEffectPreview({super.key, required this.effectId});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/entries/$effectId.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const ColoredBox(
            color: Color(0xFF1B0B38),
            child: Icon(Icons.play_circle_fill, color: AppTheme.gold, size: 40),
          ),
        ),
        Center(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.45),
              border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ],
    );
  }
}
