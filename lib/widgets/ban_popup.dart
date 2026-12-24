import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/moderation_status.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../services/ban_appeal_service.dart';
import '../theme/app_theme.dart';
import '../views/auth/login_screen.dart';

/// Watches for a ban while the user is inside the app. As soon as
/// the manager bans the ID, the ban popup shows over whatever screen
/// is open; the user can contact the manager (appeal) or log out,
/// and either way ends up logged out on the login screen.
class BanGate extends StatefulWidget {
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  const BanGate({super.key, required this.navigatorKey, required this.child});

  @override
  State<BanGate> createState() => _BanGateState();
}

class _BanGateState extends State<BanGate> {
  bool _showing = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final notice = state.banNotice;
    if (notice != null && state.banPopupPending && !_showing) {
      _showing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showBanPopup(state, notice);
      });
    }
    return widget.child;
  }

  Future<void> _showBanPopup(AppState state, ModerationStatus notice) async {
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null || !mounted) {
      _showing = false;
      return;
    }
    state.markBanPopupShown();
    await showDialog<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => BanPopupDialog(notice: notice),
    );
    _showing = false;
    if (!mounted) return;
    // Ban means logout: leave the room, sign out and land on the
    // login screen, where Contact Manager stays available.
    try {
      await state.leaveRoom();
    } catch (_) {}
    try {
      await state.pushService.stop();
    } catch (_) {}
    try {
      await AuthService().signOut();
    } catch (_) {}
    state.logout();
    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }
}

/// The popup a banned user sees: ban title, duration, reason, then
/// Contact Manager (appeal) and Log out.
class BanPopupDialog extends StatelessWidget {
  final ModerationStatus notice;

  const BanPopupDialog({super.key, required this.notice});

  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppTheme.line),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 26, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: AppTheme.err.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.err, width: 1.4),
              ),
              child: const Icon(
                Icons.block_rounded,
                size: 30,
                color: AppTheme.err,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              notice.banTitle,
              textAlign: TextAlign.center,
              style: AppTheme.display(19, color: AppTheme.champagne),
            ),
            const SizedBox(height: 8),
            Text(
              notice.banUntilText,
              textAlign: TextAlign.center,
              style: AppTheme.body(13.5, color: AppTheme.muted),
            ),
            if (notice.reason.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Reason: ${notice.reason.trim()}',
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  13.5,
                  weight: FontWeight.w700,
                  color: AppTheme.champagne,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'You will be logged out now. If you think this ban is a '
              'mistake, contact the manager and send your appeal.',
              textAlign: TextAlign.center,
              style: AppTheme.body(13.5, color: AppTheme.muted),
            ),
          ],
        ),
        actions: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () async {
                  await showContactManagerSheet(
                    context,
                    email: state.authEmail,
                    zomeoId: state.myProfile?.zomeoId ?? '',
                  );
                  if (context.mounted) Navigator.of(context).pop();
                },
                icon: const Icon(Icons.support_agent_rounded, size: 19),
                label: const Text('Contact Manager'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.selection,
                  foregroundColor: AppTheme.darkText,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: const Text('Log out'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.champagne,
                  side: const BorderSide(color: AppTheme.line),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Contact Manager appeal form. Used from the ban popup (email / ID
/// already filled) and from the login screen after the banned user
/// has been logged out.
Future<void> showContactManagerSheet(
  BuildContext context, {
  String email = '',
  String zomeoId = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ContactManagerSheet(email: email, zomeoId: zomeoId),
  );
}

class ContactManagerSheet extends StatefulWidget {
  final String email;
  final String zomeoId;

  const ContactManagerSheet({
    super.key,
    this.email = '',
    this.zomeoId = '',
  });

  @override
  State<ContactManagerSheet> createState() => _ContactManagerSheetState();
}

class _ContactManagerSheetState extends State<ContactManagerSheet> {
  late final _emailCtrl = TextEditingController(text: widget.email);
  late final _idCtrl = TextEditingController(text: widget.zomeoId);
  final _messageCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _idCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _emailCtrl.text.trim();
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!emailOk && _idCtrl.text.trim().isEmpty) {
      setState(
        () => _error = 'Enter your account email or your Mini Voice Party ID.',
      );
      return;
    }
    if (_messageCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Write your message for the manager first.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await BanAppealService().sendAppeal(
        email: email,
        zomeoId: _idCtrl.text,
        message: _messageCtrl.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Your appeal has been sent to the manager. '
            'Please wait for the review.',
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error is Exception
              ? error.toString().replaceFirst('Exception: ', '')
              : 'Could not send your appeal. Please try again.';
        });
      }
    }
  }

  InputDecoration _decoration(String hint, IconData icon) {
    final radius = BorderRadius.circular(14);
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppTheme.bg,
      prefixIcon: Icon(icon, color: AppTheme.selection, size: 20),
      hintStyle: AppTheme.body(14, color: AppTheme.muted),
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppTheme.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppTheme.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppTheme.selection, width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: AppTheme.line)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppTheme.selection.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.selection),
                  ),
                  child: const Icon(
                    Icons.support_agent_rounded,
                    color: AppTheme.selection,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Contact Manager',
                        style: AppTheme.display(
                          18,
                          color: AppTheme.champagne,
                        ),
                      ),
                      Text(
                        'Send your ban appeal to the manager.',
                        style: AppTheme.body(12.5, color: AppTheme.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              style: AppTheme.body(15, color: AppTheme.ink),
              decoration: _decoration(
                'Your account email',
                Icons.mail_outline,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _idCtrl,
              keyboardType: TextInputType.number,
              style: AppTheme.body(15, color: AppTheme.ink),
              decoration: _decoration(
                'Your Mini Voice Party ID',
                Icons.badge_outlined,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageCtrl,
              maxLines: 4,
              maxLength: 500,
              style: AppTheme.body(15, color: AppTheme.ink),
              decoration: _decoration(
                'Write your appeal message...',
                Icons.chat_bubble_outline,
              ),
            ),
            if (_error != null) ...[
              Text(
                _error!,
                style: AppTheme.body(
                  12.5,
                  weight: FontWeight.w700,
                  color: AppTheme.err,
                ),
              ),
              const SizedBox(height: 10),
            ],
            FilledButton.icon(
              onPressed: _busy ? null : _send,
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: Text(_busy ? 'Sending...' : 'Send appeal'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.selection,
                foregroundColor: AppTheme.darkText,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
