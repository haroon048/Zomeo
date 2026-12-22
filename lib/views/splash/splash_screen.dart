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
    _timer = Timer(const Duration(milliseconds: 450), _route);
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
      final profile = await _profileFuture;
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
        body: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.0, 0.45, 1.0],
                  colors: [
                    Color(0xFF17C3B2),
                    Color(0xFF2F7CF6),
                    Color(0xFFB45CF0),
                  ],
                ),
              ),
            ),
            const CustomPaint(painter: _PatternPainter()),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 150,
              child: CustomPaint(painter: _ArchPainter()),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 200,
              child: CustomPaint(painter: _MosquePainter()),
            ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppLogo(size: 104, color: Colors.white),
                  const SizedBox(height: 18),
                  Text(
                    'ZOMEO',
                    style: AppTheme.display(
                      30,
                    ).copyWith(color: Colors.white, letterSpacing: 10),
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
                              color: Colors.white.withValues(alpha: opacity),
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

class _PatternPainter extends CustomPainter {
  const _PatternPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (double y = 20; y < size.height * 0.72; y += 54) {
      final offset = ((y / 54).round() % 2 == 0) ? 0.0 : 27.0;
      for (double x = offset; x < size.width; x += 54) {
        final c = Offset(x, y);
        canvas.drawCircle(c, 7, paint);
        canvas.drawLine(
          Offset(c.dx - 11, c.dy),
          Offset(c.dx + 11, c.dy),
          paint,
        );
        canvas.drawLine(
          Offset(c.dx, c.dy - 11),
          Offset(c.dx, c.dy + 11),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    Path arch(double dy) {
      return Path()
        ..moveTo(-12, 128 + dy)
        ..quadraticBezierTo(w * 0.24, 58 + dy, w * 0.5, 34 + dy)
        ..quadraticBezierTo(w * 0.76, 58 + dy, w + 12, 128 + dy);
    }

    canvas.drawPath(
      arch(0),
      Paint()
        ..color = const Color(0xFFFFC94D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      arch(13),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _MosquePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = const Color(0xFF1B2340).withValues(alpha: 0.42);
    final base = h - 62;
    canvas.drawRect(Rect.fromLTWH(0, base, w, 62), paint);
    void dome(double cx, double radius, double top) {
      final path = Path()
        ..moveTo(cx - radius, base)
        ..quadraticBezierTo(cx, top, cx + radius, base)
        ..close();
      canvas.drawPath(path, paint);
    }

    void minaret(double cx, double top, double halfWidth) {
      canvas.drawRect(
        Rect.fromLTWH(cx - halfWidth, top, halfWidth * 2, base - top),
        paint,
      );
      final cap = Path()
        ..moveTo(cx - halfWidth - 3, top)
        ..quadraticBezierTo(cx, top - 22, cx + halfWidth + 3, top)
        ..close();
      canvas.drawPath(cap, paint);
      canvas.drawLine(
        Offset(cx, top - 22),
        Offset(cx, top - 32),
        paint..strokeWidth = 2,
      );
    }

    dome(w * 0.5, 64, base - 168);
    dome(w * 0.30, 34, base - 96);
    dome(w * 0.70, 34, base - 96);
    minaret(w * 0.16, base - 148, 7);
    minaret(w * 0.84, base - 148, 7);
    minaret(w * 0.05, base - 104, 6);
    minaret(w * 0.95, base - 104, 6);
    final crescent = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.5, base - 104), radius: 13),
      )
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.5 + 6, base - 107), radius: 11),
      )
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(crescent, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
