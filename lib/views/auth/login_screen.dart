import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_localization.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/ban_popup.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../shell/app_shell.dart';
import 'profile_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _auth = AuthService();
  bool _signUp = false;
  bool _terms = false;
  bool _busy = false;
  String? _busyAction;
  bool _showPassword = false;
  String? _emailError;
  String? _passwordError;
  String? _termsError;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banNotice = context.watch<AppState>().banNotice;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        festive: true,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight > 48
                        ? constraints.maxHeight - 48
                        : 0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 460),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _hero(),
                          if (banNotice != null) ...[
                            const SizedBox(height: 16),
                            _banNoticeCard(context),
                          ],
                          const SizedBox(height: 16),
                          ProCard(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _modeToggle(),
                                const SizedBox(height: 20),
                                _fieldLabel('Email'),
                                const SizedBox(height: 7),
                                TextField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  autocorrect: false,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.email],
                                  style: AppTheme.body(
                                    15,
                                    weight: FontWeight.w600,
                                    color: AppTheme.ink,
                                  ),
                                  decoration: _fieldDecoration(
                                    hintText: 'you@example.com',
                                    errorText: _emailError,
                                    icon: Icons.mail_outline,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _fieldLabel('Password'),
                                const SizedBox(height: 7),
                                TextField(
                                  controller: _passwordCtrl,
                                  obscureText: !_showPassword,
                                  textInputAction: TextInputAction.done,
                                  autofillHints: const [AutofillHints.password],
                                  onSubmitted: (_) => _submit(),
                                  style: AppTheme.body(
                                    15,
                                    weight: FontWeight.w600,
                                    color: AppTheme.ink,
                                  ),
                                  decoration:
                                      _fieldDecoration(
                                        hintText: 'At least 6 characters'.tr,
                                        errorText: _passwordError,
                                        icon: Icons.lock_outline,
                                      ).copyWith(
                                        suffixIcon: IconButton(
                                          tooltip:
                                              (_showPassword
                                                      ? 'Hide password'
                                                      : 'Show password')
                                                  .tr,
                                          icon: Icon(
                                            _showPassword
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            color: AppTheme.muted,
                                          ),
                                          onPressed: () => setState(
                                            () =>
                                                _showPassword = !_showPassword,
                                          ),
                                        ),
                                      ),
                                ),
                                if (!_signUp)
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _busy ? null : _forgotPassword,
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.violet,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        'Forgot password?'.tr,
                                        style: AppTheme.body(
                                          13.5,
                                          weight: FontWeight.w800,
                                          color: AppTheme.violet,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (_signUp) ...[
                                  const SizedBox(height: 8),
                                  InkWell(
                                    onTap: _busy
                                        ? null
                                        : () =>
                                              setState(() => _terms = !_terms),
                                    borderRadius: BorderRadius.circular(14),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Checkbox(
                                            value: _terms,
                                            activeColor: AppTheme.violet,
                                            checkColor: Colors.white,
                                            side: const BorderSide(
                                              color: AppTheme.muted,
                                              width: 1.4,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(5),
                                            ),
                                            onChanged: _busy
                                                ? null
                                                : (value) => setState(
                                                    () =>
                                                        _terms = value ?? false,
                                                  ),
                                          ),
                                          Expanded(
                                            child: Text(
                                              'I agree to the Terms of Service and Privacy Policy.'
                                                  .tr,
                                              style: AppTheme.body(
                                                12.5,
                                                weight: FontWeight.w600,
                                                color: AppTheme.muted,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  if (_termsError != null)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        48,
                                        2,
                                        0,
                                        0,
                                      ),
                                      child: Text(
                                        _termsError!,
                                        style: AppTheme.body(
                                          12,
                                          weight: FontWeight.w600,
                                          color: AppTheme.err,
                                        ),
                                      ),
                                    ),
                                ],
                                const SizedBox(height: 16),
                                GoldButton(
                                  label:
                                      (_busy
                                              ? 'Please wait...'
                                              : _signUp
                                              ? 'Create account'
                                              : 'Log in')
                                          .tr,
                                  onPressed: _busy ? null : _submit,
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Divider(color: AppTheme.line),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        'or continue with'.tr,
                                        style: AppTheme.body(
                                          12.5,
                                          weight: FontWeight.w700,
                                          color: AppTheme.muted,
                                        ),
                                      ),
                                    ),
                                    const Expanded(
                                      child: Divider(color: AppTheme.line),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _socialButton(
                                  label: 'Continue with Google'.tr,
                                  action: 'google',
                                  leading: const _GoogleMark(size: 22),
                                  background: Colors.white,
                                  foreground: AppTheme.ink,
                                  borderColor: AppTheme.line,
                                ),
                                const SizedBox(height: 12),
                                _socialButton(
                                  label: 'Continue with Facebook'.tr,
                                  action: 'facebook',
                                  leading: const _FacebookMark(size: 22),
                                  background: const Color(0xFF1877F2),
                                  foreground: Colors.white,
                                  borderColor: const Color(0xFF1877F2),
                                ),
                                const SizedBox(height: 12),
                                GoldButton(
                                  label: 'Continue as guest'.tr,
                                  ghost: true,
                                  onPressed: _busy ? null : _guest,
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _contactManager(context),
                                  icon: const Icon(
                                    Icons.support_agent_rounded,
                                    size: 19,
                                  ),
                                  label: Text('Contact Manager'.tr),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.selection,
                                    side: const BorderSide(
                                      color: AppTheme.line,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 13,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'By continuing, you agree to the Terms of Service and Privacy Policy.'
                                      .tr,
                                  textAlign: TextAlign.center,
                                  style: AppTheme.body(
                                    11.5,
                                    weight: FontWeight.w600,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: const BoxDecoration(gradient: AppTheme.brandGradient),
        child: Stack(
          children: [
            Positioned(
              top: -46,
              right: -28,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.13),
                ),
              ),
            ),
            Positioned(
              bottom: -58,
              right: 58,
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.gold2.withValues(alpha: 0.55),
                    width: 2,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const AppLogo(size: 58),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Mini Voice Party',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(25, color: AppTheme.gold2),
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 92),
                        child: const ProPill(
                          label: 'LIVE',
                          icon: Icons.mic,
                          gradient: AppTheme.festiveGradient,
                          textColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Welcome to Mini Voice Party'.tr,
                    style: AppTheme.display(23, color: Colors.white),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    (_signUp
                            ? 'Create your account to join live voice rooms.'
                            : 'Log in with Google, Facebook or email to join live voice rooms.')
                        .tr,
                    style: AppTheme.body(
                      14,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.86),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.card2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _modeButton(
              label: 'Log in'.tr,
              selected: !_signUp,
              onTap: _busy ? null : () => setState(() => _signUp = false),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _modeButton(
              label: 'Sign up'.tr,
              selected: _signUp,
              onTap: _busy ? null : () => setState(() => _signUp = true),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    final radius = BorderRadius.circular(999);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          constraints: const BoxConstraints(minHeight: 44),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            gradient: selected ? AppTheme.brandGradient : null,
            borderRadius: radius,
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppTheme.deepPurple.withValues(alpha: 0.26),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTheme.display(
              15,
              color: selected ? Colors.white : AppTheme.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _socialButton({
    required String label,
    required String action,
    required Widget leading,
    required Color background,
    required Color foreground,
    required Color borderColor,
  }) {
    final busy = _busyAction == action;
    final radius = BorderRadius.circular(16);
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: background,
        borderRadius: radius,
        child: InkWell(
          onTap: _busy ? null : () => _social(action),
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: borderColor),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.deepPurple.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (busy)
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: foreground,
                    ),
                  )
                else
                  leading,
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    busy ? 'Please wait...'.tr : label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(15, color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label.tr,
      style: AppTheme.body(13, weight: FontWeight.w700, color: AppTheme.ink),
    );
  }

  InputDecoration _fieldDecoration({
    required String hintText,
    required String? errorText,
    required IconData icon,
  }) {
    final radius = BorderRadius.circular(16);
    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecoration(
      hintText: hintText.tr,
      errorText: errorText?.tr,
      filled: true,
      fillColor: AppTheme.bg,
      prefixIcon: Icon(icon, color: AppTheme.violet, size: 21),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: AppTheme.body(
        14,
        weight: FontWeight.w600,
        color: AppTheme.muted,
      ),
      errorStyle: AppTheme.body(
        12,
        weight: FontWeight.w600,
        color: AppTheme.err,
      ),
      border: border(AppTheme.line),
      enabledBorder: border(AppTheme.line),
      focusedBorder: border(AppTheme.violet, 1.6),
      errorBorder: border(AppTheme.err),
      focusedErrorBorder: border(AppTheme.err, 1.6),
    );
  }

  bool _validate() {
    final email = _emailCtrl.text.trim();
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    setState(() {
      _emailError = emailOk ? null : 'Enter a valid email address.';
      _passwordError = _passwordCtrl.text.length < 6
          ? 'Password must be at least 6 characters.'
          : null;
      _termsError = !_signUp || _terms ? null : 'Accept the terms to continue.';
    });
    return _emailError == null && _passwordError == null && _termsError == null;
  }

  Future<void> _submit() async {
    if (_busy || !_validate()) return;
    setState(() => _busy = true);
    try {
      final profile = _signUp
          ? await _auth.signUp(_emailCtrl.text, _passwordCtrl.text)
          : await _auth.signIn(_emailCtrl.text, _passwordCtrl.text);
      if (!mounted) return;
      _openProfile(profile);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _social(String action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyAction = action;
    });
    try {
      final profile = action == 'google'
          ? await _auth.signInWithGoogle()
          : await _auth.signInWithFacebook();
      if (!mounted) return;
      _openProfile(profile);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyAction = null;
        });
      }
    }
  }

  Future<void> _guest() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final profile = await _auth.continueAsGuest();
      if (!mounted) return;
      _openProfile(profile);
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailCtrl.text.trim();
    final emailOk = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    if (!emailOk) {
      setState(() => _emailError = 'Enter your email first.');
      return;
    }
    setState(() => _busy = true);
    try {
      await _auth.sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent.')),
      );
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _contactManager(BuildContext context) {
    final state = context.read<AppState>();
    showContactManagerSheet(
      context,
      email: state.banEmail.isNotEmpty
          ? state.banEmail
          : _emailCtrl.text.trim(),
      zomeoId: state.banZomeoId,
    );
  }

  /// Shown after a banned user has been logged out: why the account
  /// is banned, with Contact Manager for the appeal.
  Widget _banNoticeCard(BuildContext context) {
    final state = context.read<AppState>();
    final notice = state.banNotice!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.err, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.block_rounded, color: AppTheme.err, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  notice.banTitle,
                  style: AppTheme.display(16, color: AppTheme.champagne),
                ),
              ),
              IconButton(
                tooltip: 'Dismiss',
                onPressed: state.clearBanNotice,
                icon: const Icon(
                  Icons.close_rounded,
                  color: AppTheme.muted,
                  size: 19,
                ),
              ),
            ],
          ),
          Text(
            notice.banUntilText,
            style: AppTheme.body(13, color: AppTheme.muted),
          ),
          if (notice.reason.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Reason: ${notice.reason.trim()}',
              style: AppTheme.body(
                13,
                weight: FontWeight.w700,
                color: AppTheme.champagne,
              ),
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _contactManager(context),
            icon: const Icon(Icons.support_agent_rounded, size: 18),
            label: Text('Contact Manager'.tr),
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.selection,
              foregroundColor: AppTheme.darkText,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openProfile(UserProfile profile) {
    context.read<AppState>().setAuthenticatedProfile(profile);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) =>
            profile.needsSetup ? const ProfileSetupScreen() : const AppShell(),
      ),
      (_) => false,
    );
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
  }
}

class _GoogleMark extends StatelessWidget {
  const _GoogleMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GoogleMarkPainter()),
    );
  }
}

class _GoogleMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.21;
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width / 2 - stroke / 2,
    );
    Paint arc(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    const start = -0.35;
    canvas.drawArc(rect, start, 1.75, false, arc(const Color(0xFF4285F4)));
    canvas.drawArc(
      rect,
      start + 1.75,
      1.55,
      false,
      arc(const Color(0xFF34A853)),
    );
    canvas.drawArc(
      rect,
      start + 3.3,
      1.45,
      false,
      arc(const Color(0xFFFBBC05)),
    );
    canvas.drawArc(
      rect,
      start + 4.75,
      1.28,
      false,
      arc(const Color(0xFFEA4335)),
    );
    final bar = Paint()..color = const Color(0xFF4285F4);
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.52,
        size.height * 0.44,
        size.width * 0.48,
        stroke * 0.92,
      ),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FacebookMark extends StatelessWidget {
  const _FacebookMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Center(
        child: Text(
          'f',
          style: TextStyle(
            fontFamily: AppTheme.displayFont,
            fontSize: size * 1.05,
            height: 1,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
