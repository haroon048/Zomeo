import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/core/app_version.dart';

void main() {
  test('app version constants match pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)\+(\d+)',
      multiLine: true,
    ).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(AppVersion.name, match!.group(1));
    expect(AppVersion.build, int.parse(match.group(2)!));
    expect(AppVersion.label, contains(AppVersion.name));
  });

  test('release notes mention the current version', () {
    final notes = File('RELEASE_NOTES.md').readAsStringSync();
    expect(notes, contains('Version ${AppVersion.name} (${AppVersion.build})'));
    final latest = File('distribution/release-notes.txt').readAsStringSync();
    expect(latest, contains('${AppVersion.name} (${AppVersion.build})'));
  });

  test('app distribution update check is wired', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('firebase-appdistribution-api'));
    expect(gradle, contains('releaseImplementation'));
    final service = File(
      'lib/services/app_update_service.dart',
    ).readAsStringSync();
    expect(service, contains('com.zomeo.app/app_distribution'));
    expect(service, contains('kReleaseMode'));
    final activity = File(
      'android/app/src/main/kotlin/com/zomeo/app/MainActivity.kt',
    ).readAsStringSync();
    expect(activity, contains('updateIfNewReleaseAvailable'));
    final bump = File('tools/bump_version.py').readAsStringSync();
    expect(bump, contains('app_version.dart'));
    expect(bump, contains('RELEASE_NOTES.md'));
  });
}
