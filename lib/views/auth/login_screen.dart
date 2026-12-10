import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/gold_button.dart';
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
    return Scaffold(
      backgroundColor: AppTheme.card,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              const AppLogo(size: 44),
              const SizedBox(height: 14),
              Text('Zomeo', style: AppTheme.display(30)),
              const SizedBox(height: 4),
              Text('Welcome to Zomeo', style: AppTheme.display(22)),
              const SizedBox(height: 6),
              Text(
                _signUp
                    ? 'Create your account to join live voice rooms.'
                    : 'Log in with your email to join live voice rooms.',
                style: AppTheme.body(14, color: AppTheme.muted),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: GoldButton(
                      label: 'Log in',
                      ghost: _signUp,
                      onPressed: _busy
                          ? null
                          : () => setState(() => _signUp = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GoldButton(
                      label: 'Sign up',
                      ghost: !_signUp,
                      onPressed: _busy
                          ? null
                          : () => setState(() => _signUp = true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text('Email', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  hintText: 'you@example.com',
                  errorText: _emailError,
                ),
              ),
              const SizedBox(height: 14),
              Text('Password', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordCtrl,
                obscureText: !_showPassword,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'At least 6 characters',
                  errorText: _passwordError,
                  suffixIcon: IconButton(
                    tooltip: _showPassword ? 'Hide password' : 'Show password',
                    icon: Icon(
                      _showPassword ? Icons.visibility_off : Icons.visibility,
                    ),
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              if (!_signUp)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : _forgotPassword,
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (_signUp) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _terms,
                      activeColor: AppTheme.gold,
                      checkColor: AppTheme.darkText,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() => _terms = value ?? false),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'I agree to the Terms of Service and Privacy Policy.',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_termsError != null)
                  Text(
                    _termsError!,
                    style: AppTheme.body(12, color: AppTheme.err),
                  ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: _busy
                      ? 'Please wait...'
                      : _signUp
                      ? 'Create account'
                      : 'Log in',
                  onPressed: _busy ? null : _submit,
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Text(
                  'or',
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Continue as guest',
                  ghost: true,
                  onPressed: _busy ? null : _guest,
                ),
              ),
            ],
          ),
        ),
      ),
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
