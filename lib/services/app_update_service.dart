import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Firebase App Distribution in-app update alert (Android).
///
/// In a release build distributed through App Distribution, the native
/// SDK prompts the tester to sign in once and then shows its prebuilt
/// update dialog whenever a newer build is available for that tester.
/// Debug builds and non-Android platforms do nothing, and any failure
/// (for example the Tester API not being enabled yet) is ignored so
/// the app never blocks on an update check.
class AppUpdateService {
  static const _channel = MethodChannel('com.zomeo.app/app_distribution');
  static bool _checked = false;

  static Future<void> checkForUpdate() async {
    if (_checked || !kReleaseMode) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _checked = true;
    try {
      await _channel.invokeMethod<void>('checkForUpdate');
    } catch (_) {
      // Update alerts are best-effort; never interrupt the app.
    }
  }
}
