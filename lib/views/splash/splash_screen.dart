import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../auth/login_screen.dart';
import '../auth/profile_setup_screen.dart';
import '../shell/app_shell.dart';

/// No splash screen (Haroon, 24 Dec): the app opens straight
/// into Home/Login. This only routes as soon as the saved
/// profile loads, showing the plain app background meanwhile --
/// no logo, no name, no waiting timer.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _routing = false;

  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    if (_routing) return;
    _routing = true;
    Widget next = const LoginScreen();
    final authService = AuthService();
    try {
      final profile = await authService.loadCurrentProfile().timeout(
        const Duration(seconds: 3),
        onTimeout: () => authService.currentUser == null
            ? null
            : authService.fallbackProfile(authService.currentUser!),
      );
      if (profile != null && mounted) {
        context.read<AppState>().setAuthenticatedProfile(profile);
        next = profile.needsSetup
            ? const ProfileSetupScreen()
            : const AppShell();
      }
    } catch (_) {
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
    return const Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(child: SizedBox.expand()),
    );
  }
}
