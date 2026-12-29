import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:provider/provider.dart';
import 'core/app_localization.dart';
import 'providers/app_state.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'services/push_service.dart';
import 'theme/app_theme.dart';
import 'views/splash/splash_screen.dart';
import 'widgets/app_popup.dart';
import 'widgets/ban_popup.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    // Official flow: initialize before any WebRTC API so Android creates
    // its audio device module with communication attributes and
    // LiveKit owns the audio session/focus/speaker routing.
    await lk.LiveKitClient.initialize(
      // ignore: experimental_member_use
      initialAudioSessionOptions: const lk.AudioSessionOptions.communication(),
    );
  } catch (_) {
    // Voice diagnostics will surface a join failure; never block
    // the whole app on audio-engine initialization.
  }
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Never leave a blank screen if Firebase config/init fails.
    runApp(const _StartupErrorApp());
    return;
  }
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: 100 << 20,
  );
  PaintingBinding.instance.imageCache.maximumSizeBytes = 128 << 20;
  PaintingBinding.instance.imageCache.maximumSize = 400;
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(const ZomeoApp());
}

class ZomeoApp extends StatelessWidget {
  const ZomeoApp({super.key});

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    AppPopup.navigatorKey = navigatorKey;
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      child: Consumer<AppState>(
        builder: (context, state, _) => MaterialApp(
          title: 'Mini Voice Party',
          debugShowCheckedModeBanner: false,
          locale: AppStrings.locale,
          supportedLocales: AppStrings.supportedLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.theme,
          navigatorKey: navigatorKey,
          // BanGate shows the ban popup over any screen, then logs
          // the banned user out to the login screen.
          builder: (context, child) => Directionality(
            textDirection: AppStrings.textDirection,
            child: BanGate(navigatorKey: navigatorKey, child: child!),
          ),
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp();
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Mini Voice Party could not start. Please check your internet '
              'connection and reopen the app.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
