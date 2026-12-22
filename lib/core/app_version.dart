/// Single source shown in the app for the current release.
/// tools/bump_version.py keeps this in sync with pubspec.yaml on
/// every Firebase App Distribution release.
class AppVersion {
  static const String name = '1.0.1';
  static const int build = 2;
  static const String label = 'Version $name ($build)';
}
