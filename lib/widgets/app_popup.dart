import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum AppPopupType { success, error, warning, info }

class _PopupRequest {
  const _PopupRequest({
    required this.message,
    required this.type,
    this.title,
    this.duration,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final AppPopupType type;
  final String? title;
  final Duration? duration;
  final String? actionLabel;
  final VoidCallback? onAction;
}

/// One shared, modern popup for every app error / success / warning /
/// info message, so the whole app speaks in one professional voice.
///
/// Popups slide in from the top, queue one at a time (never stacking
/// over each other), auto-dismiss, and can be closed by hand. They are
/// shown on the root navigator overlay, so a message still appears
/// after the screen that triggered it has closed.
class AppPopup {
  AppPopup._();

  /// Set once from the app root so popups survive screen changes.
  static GlobalKey<NavigatorState>? navigatorKey;

  static final Queue<_PopupRequest> _queue = Queue<_PopupRequest>();
  static bool _showing = false;
  static OverlayEntry? _entry;
  static Timer? _timer;
  static void Function()? _dismissCurrent;

  static void show(
    BuildContext? context,
    String message, {
    AppPopupType? type,
    String? title,
    Duration? duration,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final text = message.trim();
    if (text.isEmpty) return;
    _queue.add(
      _PopupRequest(
        message: text,
        type: type ?? detectType(text),
        title: title,
        duration: duration,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
    _pump(context);
  }

  static void success(BuildContext? context, String message) =>
      show(context, message, type: AppPopupType.success);

  static void error(BuildContext? context, String message) =>
      show(context, message, type: AppPopupType.error);

  static void warning(BuildContext? context, String message) =>
      show(context, message, type: AppPopupType.warning);

  static void info(BuildContext? context, String message) =>
      show(context, message, type: AppPopupType.info);

  /// Hides the popup on screen right now; the next queued one follows.
  static void dismissCurrent() => _dismissCurrent?.call();

  /// Professional confirmation popup with the same look. Returns true
  /// only when the user taps the confirm button.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    IconData icon = Icons.help_outline_rounded,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: _PopupIcon(
          type: destructive ? AppPopupType.error : AppPopupType.warning,
          icon: icon,
        ),
        title: Text(title, textAlign: TextAlign.center),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  /// Picks the popup kind from the wording, so existing messages keep
  /// their exact text and still get the right icon and colour.
  static AppPopupType detectType(String message) {
    final text = message.toLowerCase();
    const errorWords = [
      'could not',
      'failed',
      'failure',
      'error',
      'invalid',
      'denied',
      'not enough',
      'insufficient',
      'daily free limit',
      'quota',
      'wrong',
      'unable',
      'try again',
      'not allowed',
      'permission',
      'no internet',
      'offline',
      'blocked',
      'banned',
      'expired',
    ];
    for (final word in errorWords) {
      if (text.contains(word)) return AppPopupType.error;
    }
    const warningWords = [
      'please ',
      'please.',
      'first',
      'only',
      'required',
      'select ',
      'enter ',
      'write ',
      'locked',
      'muted by host',
      'already',
      'at least',
      'maximum',
      'minimum',
    ];
    for (final word in warningWords) {
      if (text.contains(word)) return AppPopupType.warning;
    }
    const successWords = [
      'success',
      'sent',
      'updated',
      'saved',
      'copied',
      'applied',
      'claimed',
      'welcome',
      'refreshed',
      'pinned',
      'unpinned',
      'removed',
      'added',
      'created',
      'completed',
      'done',
      'approved',
      'transferred',
      'exchanged',
      'withdrawn',
      'thank you',
      'verified',
      'connected',
    ];
    for (final word in successWords) {
      if (text.contains(word)) return AppPopupType.success;
    }
    return AppPopupType.info;
  }

  static void _pump(BuildContext? context) {
    if (_showing || _queue.isEmpty) return;
    final overlay =
        navigatorKey?.currentState?.overlay ??
        (context == null ? null : Overlay.maybeOf(context, rootOverlay: true));
    if (overlay == null) {
      // No overlay yet (app still starting): try again next frame.
      WidgetsBinding.instance.addPostFrameCallback((_) => _pump(context));
      return;
    }
    _showing = true;
    final request = _queue.removeFirst();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _AppPopupCard(
        request: request,
        onDismissed: () {
          _timer?.cancel();
          _timer = null;
          if (_entry == entry) _entry = null;
          _dismissCurrent = null;
          entry.remove();
          _showing = false;
          _pump(context);
        },
        registerDismiss: (dismiss) => _dismissCurrent = dismiss,
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    _timer = Timer(request.duration ?? _defaultDuration(request), () {
      _dismissCurrent?.call();
    });
  }

  static Duration _defaultDuration(_PopupRequest request) {
    final base = switch (request.type) {
      AppPopupType.success => 3200,
      AppPopupType.info => 3600,
      AppPopupType.warning => 4500,
      AppPopupType.error => 5500,
    };
    final extra = request.message.length > 90 ? 1500 : 0;
    return Duration(milliseconds: base + extra);
  }
}

class _PopupStyle {
  const _PopupStyle(this.icon, this.color, this.title);

  final IconData icon;
  final Color color;
  final String title;
}

_PopupStyle _styleFor(AppPopupType type) => switch (type) {
  AppPopupType.success => const _PopupStyle(
    Icons.check_circle_rounded,
    AppTheme.ok,
    'Success',
  ),
  AppPopupType.error => const _PopupStyle(
    Icons.error_rounded,
    AppTheme.err,
    'Something went wrong',
  ),
  AppPopupType.warning => const _PopupStyle(
    Icons.warning_amber_rounded,
    AppTheme.selection,
    'Please note',
  ),
  AppPopupType.info => const _PopupStyle(
    Icons.info_rounded,
    AppTheme.gold2,
    'Mini Voice Party',
  ),
};

class _PopupIcon extends StatelessWidget {
  const _PopupIcon({required this.type, this.icon});

  final AppPopupType type;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(type);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
        border: Border.all(color: style.color.withValues(alpha: 0.75)),
      ),
      child: Icon(icon ?? style.icon, size: 24, color: style.color),
    );
  }
}

class _AppPopupCard extends StatefulWidget {
  const _AppPopupCard({
    required this.request,
    required this.onDismissed,
    required this.registerDismiss,
  });

  final _PopupRequest request;
  final VoidCallback onDismissed;
  final void Function(void Function() dismiss) registerDismiss;

  @override
  State<_AppPopupCard> createState() => _AppPopupCardState();
}

class _AppPopupCardState extends State<_AppPopupCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, -0.35),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    widget.registerDismiss(_dismiss);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (_leaving || !mounted) return;
    _leaving = true;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final style = _styleFor(request.type);
    final title = request.title ?? style.title;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SlideTransition(
                position: _slide,
                child: FadeTransition(
                  opacity: _fade,
                  child: Semantics(
                    liveRegion: true,
                    label: '$title. ${request.message}',
                    child: Material(
                      color: Colors.transparent,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF3D1016), Color(0xFF24060B)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: style.color.withValues(alpha: 0.65),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.5),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _PopupIcon(type: request.type),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      title,
                                      style: AppTheme.display(
                                        15.5,
                                        color: AppTheme.champagne,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      request.message,
                                      style: AppTheme.body(
                                        13.5,
                                        weight: FontWeight.w600,
                                        color: AppTheme.text,
                                      ),
                                    ),
                                    if (request.actionLabel != null) ...[
                                      const SizedBox(height: 8),
                                      TextButton(
                                        onPressed: () {
                                          request.onAction?.call();
                                          _dismiss();
                                        },
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 6,
                                          ),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        ),
                                        child: Text(request.actionLabel!),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Close',
                                visualDensity: VisualDensity.compact,
                                onPressed: _dismiss,
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 20,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
