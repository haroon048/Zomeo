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

  test('new setup needs gender date of birth and country once', () {
    final pending = UserProfile.fromMap('u2', {
      'nickname': 'Haroon',
      'gender': 'Male',
      'country': 'PK',
      'profileComplete': false,
    });
    expect(pending.needsSetup, isTrue);

    final complete = UserProfile.fromMap('u2', {
      'nickname': 'Haroon',
      'gender': 'Male',
      'country': 'PK',
      'dateOfBirth': '2000-01-12',
      'profileComplete': true,
    });
    expect(complete.needsSetup, isFalse);
    expect(complete.countryLabel, 'Pakistan');
    expect(complete.birthdayLabel, '12 Jan 2000');
    expect(complete.ageYears, greaterThanOrEqualTo(25));
  });

  test('copyWith keeps one-time profile identity', () {
    final profile = UserProfile.fromMap('u3', {
      'nickname': 'Haroon',
      'gender': 'Male',
      'country': 'AE',
      'dateOfBirth': '1999-12-31',
      'profileComplete': true,
    }).copyWith(nickname: 'Farhan');
    expect(profile.gender, 'Male');
    expect(profile.country, 'AE');
    expect(profile.countryLabel, 'UAE');
    expect(profile.dateOfBirth, '1999-12-31');
    expect(profile.needsSetup, isFalse);
  });
}
