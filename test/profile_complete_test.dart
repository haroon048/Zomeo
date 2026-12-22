import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/user_profile.dart';

void main() {
  test('completed setup never shows again', () {
    final profile = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'gender': '',
      'profileComplete': true,
    });
    expect(profile.profileComplete, isTrue);
    expect(profile.needsSetup, isFalse);
  });

  test('legacy nickname and gender count as completed setup', () {
    final profile = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'gender': 'Male',
    });
    expect(profile.profileComplete, isTrue);
    expect(profile.needsSetup, isFalse);
  });

  test('new profile without gender still needs setup once', () {
    final profile = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'gender': '',
      'profileComplete': false,
    });
    expect(profile.needsSetup, isTrue);
  });

  test('copyWith keeps profileComplete', () {
    final profile = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'gender': 'Male',
      'profileComplete': true,
    }).copyWith(nickname: 'Farhan');
    expect(profile.profileComplete, isTrue);
    expect(profile.needsSetup, isFalse);
  });
}
