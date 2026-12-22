import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../auth/login_screen.dart';
import '../auth/profile_setup_screen.dart';
import '../shell/app_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  Timer? _timer;
  bool _routing = false;
  late final Future<dynamic> _profileFuture;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    // Start loading right away, in parallel with the short splash
    // minimum: routing waits for whichever finishes last, not for
    // splash time PLUS profile load one after the other.
    _profileFuture = AuthService().loadCurrentProfile();
    _timer = Timer(const Duration(milliseconds: 900), _route);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  void _goToLogin() {
    _timer?.cancel();
    _route();
  }

  Future<void> _route() async {
    if (_routing || !mounted) return;
    _routing = true;
    Widget next = const LoginScreen();
    final authService = AuthService();
    try {
      final profile = await _profileFuture.timeout(const Duration(seconds: 3), onTimeout: () => authService.currentUser == null ? null : authService.fallbackProfile(authService.currentUser!));
      if (profile != null && mounted) {
        context.read<AppState>().setAuthenticatedProfile(profile);
        next = profile.needsSetup
            ? const ProfileSetupScreen()
            : const AppShell();
      }
    } catch (_) {
      // A profile/database error is not a logout. If the Auth session
      // still exists, enter the app with a session-only profile instead
      // of bouncing the user back to login.
      final user = authService.currentUser;
      if (user != null && mounted) {
        context.read<AppState>().setAuthenticatedProfile(
          authService.fallbackProfile(user),
        );
        next = const AppShell();
      }
    }
    if (mounted) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute(builder: (_) => next));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _goToLogin,
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(AppTheme.royalBgAsset, fit: BoxFit.cover, cacheWidth: 720),
            ColoredBox(color: Colors.black.withValues(alpha: 0.35)),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(38),
                      border: Border.all(color: AppTheme.gold2, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.festiveRed.withValues(alpha: 0.55),
                          blurRadius: 34,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const AppLogo(size: 168),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Mini Voice Party',
                    textAlign: TextAlign.center,
                    style: AppTheme.display(30, color: AppTheme.gold2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Live voice rooms, gifts and fun',
                    style: AppTheme.body(
                      14,
                      weight: FontWeight.w700,
                      color: AppTheme.champagne,
                    ),
                  ),
                  const SizedBox(height: 36),
                  AnimatedBuilder(
                    animation: _c,
                    builder: (_, __) {
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [0, 1, 2].map((i) {
                          final t = (_c.value + i / 3) % 1.0;
                          final opacity =
                              0.25 + 0.75 * (t < 0.5 ? t * 2 : (1 - t) * 2);
                          return Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.gold2.withValues(alpha: opacity),
                              shape: BoxShape.circle,
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
