import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import 'vip_decor.dart';

/// The only room-entry effects: the two supplied videos, played as-is
/// (same picture and music audio) full-screen to everyone in the room
/// when a user with that entry equipped joins. Tap or Skip dismisses.
class EntryEffectOverlay extends StatefulWidget {
  final String effectId;
  final String name;
  final String avatarUrl;
  final VoidCallback onDone;

  /// Settings -> Media & Playback -> Sound effects off.
  final bool muted;

  const EntryEffectOverlay({
    super.key,
    required this.effectId,
    required this.name,
    required this.avatarUrl,
    required this.onDone,
    this.muted = false,
  });

  static const videoAssets = <String, String>{
    'entry-dancing-cat-princess':
        'assets/entries/entry-dancing-cat-princess.mp4',
    'entry-rose-cat': 'assets/entries/entry-rose-cat.mp4',
    'vip-entry-1': 'assets/entries/vip-entry-1.mp4',
    'vip-entry-2': 'assets/entries/vip-entry-2.mp4',
    'vip-entry-3': 'assets/entries/vip-entry-3.mp4',
    'vip-entry-4': 'assets/entries/vip-entry-4.mp4',
    'vip-entry-5': 'assets/entries/vip-entry-5.mp4',
    'vip-entry-6': 'assets/entries/vip-entry-6.mp4',
    'vip-entry-7': 'assets/entries/vip-entry-7.mp4',
    'vip-entry-8': 'assets/entries/vip-entry-8.mp4',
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
          await controller.setVolume(widget.muted ? 0 : 1);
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

class VipEntryEffect extends StatefulWidget {
  final int level;
  final int svipLevel;
  final String name;
  final String avatarUrl;
  final VoidCallback onDone;

  const VipEntryEffect({
    super.key,
    required this.level,
    this.svipLevel = 0,
    required this.name,
    this.avatarUrl = '',
    required this.onDone,
  });

  static bool hasEffect(int level) => level >= 1 && level <= 8;

  static bool hasSvipEffect(int level) => level >= 1 && level <= 5;

  static String assetFor(int level) => hasVideoEntry(level)
      ? 'assets/entries/vip-entry-$level.jpg'
      : 'assets/entries/vip-entry-$level.png';

  /// VIP 1-8 entries are the supplied full-screen videos (played
  /// as-is with their own audio); they close when the video ends,
  /// this duration is only the safety cap (longest clip ~12s).
  static bool hasVideoEntry(int level) => level >= 1 && level <= 8;

  static Duration durationFor(int level) => !hasEffect(level)
      ? Duration.zero
      : hasVideoEntry(level)
      ? const Duration(milliseconds: 15000)
      : Duration(milliseconds: 3000 + (level - 1) * 140);

  static Duration svipDurationFor(int level) => hasSvipEffect(level)
      ? Duration(milliseconds: 3400 + (level - 1) * 160)
      : Duration.zero;

  @override
  State<VipEntryEffect> createState() => _VipEntryEffectState();
}

class _VipEntryEffectState extends State<VipEntryEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;
  Timer? _timer;
  bool _done = false;

  bool get _isSvip => VipEntryEffect.hasSvipEffect(widget.svipLevel);

  // VIP supplied entries are full-screen videos, not cards:
  // they win even when the same account also holds an SVIP tier
  // (the SVIP card used to swallow them, so only a card showed).
  bool get _isVipVideo => VipEntryEffect.hasVideoEntry(widget.level);

  Duration get _duration => _isVipVideo
      ? VipEntryEffect.durationFor(widget.level)
      : _isSvip
      ? VipEntryEffect.svipDurationFor(widget.svipLevel)
      : VipEntryEffect.durationFor(widget.level);

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: _duration);
    if (!_isSvip && !VipEntryEffect.hasEffect(widget.level)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
      return;
    }
    _anim.forward();
    _timer = Timer(_duration, _finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  double _phase(double t, double start, double end, Curve curve) {
    final v = ((t - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(v);
  }

  @override
  Widget build(BuildContext context) {
    if (_isVipVideo) {
      return EntryEffectOverlay(
        effectId: 'vip-entry-${widget.level}',
        name: widget.name,
        avatarUrl: widget.avatarUrl,
        onDone: _finish,
      );
    }
    final style = _isSvip
        ? SvipDecor.styleOf(widget.svipLevel)
        : VipStyle.of(widget.level);
    if (style == null) return const SizedBox.shrink();
    // SVIP ranks above VIP, so it uses the top end of the scale for
    // glow/size while showing the supplied SVIP frame art as-is.
    final level = _isSvip ? widget.svipLevel + 3 : widget.level;
    final asset = _isSvip
        ? SvipDecor.entryAsset(widget.svipLevel) ??
              SvipDecor.frameAsset(widget.svipLevel)
        : VipEntryEffect.assetFor(level);
    final size = MediaQuery.sizeOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _finish,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final t = _anim.value;
          final fadeIn = _phase(t, 0, 0.10, Curves.easeOut);
          final fadeOut = 1 - _phase(t, 0.86, 1, Curves.easeIn);
          final opacity = math.min(fadeIn, fadeOut);
          final enter = _phase(t, 0, 0.20, Curves.easeOutBack);
          final zoom = 1 + 0.035 * t * (0.6 + level * 0.09);
          final scale = (0.80 + 0.20 * enter) * zoom;
          final shine = _phase(t, 0.24, 0.64, Curves.easeInOut);
          final bannerWidth = _isSvip
              ? size.width * 0.74
              : size.width * (0.92 + level * 0.01);
          return Opacity(
            opacity: opacity.clamp(0.0, 1.0),
            child: Material(
              type: MaterialType.transparency,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: Colors.black),
                  Transform.scale(
                    scale: 1.12,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Image.asset(
                        asset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const ColoredBox(color: Colors.black),
                      ),
                    ),
                  ),
                  ColoredBox(
                    color: Colors.black.withValues(alpha: 0.70 - level * 0.02),
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      painter: _VipSparklePainter(
                        level: level,
                        t: t,
                        color: style.light,
                      ),
                    ),
                  ),
                  Center(
                    child: Transform.scale(
                      scale: scale,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: bannerWidth,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: style.light.withValues(
                                  alpha: 0.45 + level * 0.05,
                                ),
                                width: 1 + level * 0.18,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: style.main.withValues(
                                    alpha: 0.38 + level * 0.045,
                                  ),
                                  blurRadius: 20 + level * 6,
                                  spreadRadius: 1 + level * 0.7,
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: AspectRatio(
                                aspectRatio: _isSvip
                                    ? 1.0
                                    : (level == 4 || level == 6)
                                    ? 2.336
                                    : 2.105,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      asset,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          ColoredBox(color: style.dark),
                                    ),
                                    Positioned.fill(
                                      child: IgnorePointer(
                                        child: CustomPaint(
                                          painter: _VipShinePainter(
                                            progress: shine,
                                            strength: 0.14 + level * 0.016,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          SizedBox(height: 16 + level * 1.2),
                          _namePill(style),
                        ],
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
            ),
          );
        },
      ),
    );
  }

  Widget _namePill(VipStyle style) {
    final level = _isSvip ? widget.svipLevel + 3 : widget.level;
    final avatarSize = 34.0 + level * 1.6;
    final initial = widget.name.trim().isEmpty
        ? '?'
        : widget.name.trim().substring(0, 1).toUpperCase();
    final fallback = Container(
      width: avatarSize,
      height: avatarSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [style.dark, style.main]),
      ),
      child: Text(
        initial,
        style: AppTheme.display(avatarSize * 0.46).copyWith(color: style.light),
      ),
    );
    return Container(
      constraints: const BoxConstraints(maxWidth: 340),
      padding: EdgeInsets.symmetric(
        horizontal: 14 + level * 0.8,
        vertical: 8 + level * 0.5,
      ),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: style.light.withValues(alpha: 0.75),
          width: 1 + level * 0.12,
        ),
        boxShadow: [
          BoxShadow(
            color: style.main.withValues(alpha: 0.45),
            blurRadius: 14 + level * 3,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: avatarSize,
            height: avatarSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: style.light, width: 1.6),
            ),
            child: ClipOval(
              child: widget.avatarUrl.startsWith('http')
                  ? Image.network(
                      CloudinaryService.sharpAvatarUrl(widget.avatarUrl),
                      cacheWidth: 720,
                      cacheHeight: 720,
                      filterQuality: FilterQuality.high,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => fallback,
                    )
                  : fallback,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              widget.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.display(16 + level * 0.9).copyWith(
                color: Colors.white,
                shadows: [
                  Shadow(
                    color: style.main.withValues(alpha: 0.9),
                    blurRadius: 8 + level * 1.5,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: 9 + level * 0.5,
              vertical: 3 + level * 0.3,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [style.dark, style.main, style.dark],
              ),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: style.light.withValues(alpha: 0.9),
                width: 1,
              ),
            ),
            child: Text(
              _isSvip ? 'SVIP ${widget.svipLevel}' : 'VIP $level',
              style: AppTheme.display(12.5 + level * 0.55).copyWith(
                color: style.light,
                shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VipShinePainter extends CustomPainter {
  final double progress;
  final double strength;

  const _VipShinePainter({required this.progress, required this.strength});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final bandWidth = size.width * 0.34;
    final cx = -bandWidth + (size.width + bandWidth * 2) * progress;
    final rect = Rect.fromLTWH(cx - bandWidth / 2, 0, bandWidth, size.height);
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: strength),
          Colors.white.withValues(alpha: 0),
        ],
        const [0, 0.5, 1],
      );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.32);
    canvas.translate(-size.width / 2, -size.height / 2);
    canvas.drawRect(
      Rect.fromLTWH(
        rect.left,
        -size.height * 0.4,
        bandWidth,
        size.height * 1.8,
      ),
      paint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VipShinePainter old) =>
      old.progress != progress || old.strength != strength;
}

class _VipSparklePainter extends CustomPainter {
  final int level;
  final double t;
  final Color color;

  const _VipSparklePainter({
    required this.level,
    required this.t,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(level * 131 + 7);
    final count = 12 + level * 6;
    for (var i = 0; i < count; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * size.height;
      final baseR = 2.2 + rng.nextDouble() * (2.4 + level * 0.55);
      final speed = 1.4 + rng.nextDouble() * 2.2;
      final phase = rng.nextDouble() * math.pi * 2;
      final twinkle = 0.5 + 0.5 * math.sin(t * math.pi * 2 * speed + phase);
      final alpha = (0.12 + 0.78 * twinkle) * (0.45 + level * 0.07);
      final r = baseR * (0.65 + 0.6 * twinkle);
      final paint = Paint()
        ..color = color.withValues(alpha: alpha.clamp(0.0, 1.0));
      final path = Path()
        ..moveTo(x, y - r * 2.1)
        ..quadraticBezierTo(x, y, x + r * 2.1, y)
        ..quadraticBezierTo(x, y, x, y + r * 2.1)
        ..quadraticBezierTo(x, y, x - r * 2.1, y)
        ..quadraticBezierTo(x, y, x, y - r * 2.1)
        ..close();
      canvas.drawPath(path, paint);
      canvas.drawCircle(
        Offset(x, y),
        r * 0.32,
        Paint()..color = Colors.white.withValues(alpha: alpha.clamp(0.0, 1.0)),
      );
    }
  }

  @override
  bool shouldRepaint(_VipSparklePainter old) =>
      old.t != t || old.level != level || old.color != color;
}
