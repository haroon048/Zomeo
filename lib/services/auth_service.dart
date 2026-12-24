import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_profile.dart';
import 'email_index.dart';

class SocialSignInCancelled implements Exception {
  const SocialSignInCancelled(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthService {
  AuthService({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth,
      _firestore = firestore;

  final FirebaseAuth? _auth;
  final FirebaseFirestore? _firestore;

  FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  User? get currentUser {
    if (Firebase.apps.isEmpty) return null;
    return auth.currentUser;
  }

  Future<UserProfile> signIn(String email, String password) async {
    final credential = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return loadOrCreateProfile(credential.user!);
  }

  Future<UserProfile> signUp(String email, String password) async {
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return loadOrCreateProfile(credential.user!);
  }

  static Future<void>? _googleInit;

  Future<void> _ensureGoogleInitialized() async {
    final pending = _googleInit ??= GoogleSignIn.instance.initialize();
    try {
      await pending;
    } catch (_) {
      if (identical(_googleInit, pending)) _googleInit = null;
      rethrow;
    }
  }

  Future<UserProfile> signInWithGoogle() async {
    await _ensureGoogleInitialized();
    final GoogleSignInAccount account;
    try {
      account = await GoogleSignIn.instance.authenticate();
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        throw const SocialSignInCancelled('Google sign-in was cancelled.');
      }
      rethrow;
    }
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'google-id-token-missing',
        message: 'Google sign-in did not return a token. Please try again.',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await auth.signInWithCredential(credential);
    return loadOrCreateProfile(
      result.user!,
      fallbackNickname: account.displayName,
    );
  }

  Future<UserProfile> signInWithFacebook() async {
    final result = await FacebookAuth.instance.login(
      permissions: const ['email', 'public_profile'],
      loginTracking: LoginTracking.enabled,
    );
    switch (result.status) {
      case LoginStatus.cancelled:
        throw const SocialSignInCancelled('Facebook sign-in was cancelled.');
      case LoginStatus.failed:
      case LoginStatus.operationInProgress:
        throw FirebaseAuthException(
          code: 'facebook-login-failed',
          message:
              result.message ??
              'Facebook sign-in failed. Please try again later.',
        );
      case LoginStatus.success:
        break;
    }
    final token = result.accessToken;
    if (token == null || token.tokenString.isEmpty) {
      throw FirebaseAuthException(
        code: 'facebook-token-missing',
        message: 'Facebook sign-in did not return a token. Please try again.',
      );
    }
    if (token is LimitedToken) {
      throw FirebaseAuthException(
        code: 'facebook-limited-login',
        message:
            'Facebook limited login is not supported yet. '
            'Please use Google or email instead.',
      );
    }
    final credential = FacebookAuthProvider.credential(token.tokenString);
    final signedIn = await auth.signInWithCredential(credential);
    return loadOrCreateProfile(signedIn.user!);
  }

  Future<UserProfile> continueAsGuest() async {
    final user = currentUser ?? (await auth.signInAnonymously()).user!;
    return loadOrCreateProfile(user);
  }

  Future<void> sendPasswordReset(String email) {
    return auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserProfile?> loadCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;
    return loadOrCreateProfile(user);
  }

  UserProfile fallbackProfile(User user) {
    final email = user.email ?? '';
    final nickname = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (email.contains('@')
              ? email.split('@').first
              : 'Mini Voice Party user');
    return UserProfile(
      uid: user.uid,
      email: email,
      nickname: nickname,
      gender: '',
      country: 'PK',
      level: 1,
      bio: 'New to Mini Voice Party.',
      isAnonymous: user.isAnonymous,
      // Session-only fallback (slow/failed profile load): the real
      // setup state is unknown, so never bounce an existing user
      // back to Set up profile from here. The next real load decides.
      profileComplete: true,
    );
  }

  static String _cleanNickname(String? value) {
    final clean = (value ?? '').trim();
    return clean.length > 40 ? clean.substring(0, 40).trim() : clean;
  }

  Future<UserProfile> loadOrCreateProfile(
    User user, {
    String? fallbackNickname,
  }) async {
    writeEmailIndex(firestore, user).catchError((_) {});
    final ref = firestore.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    if (snapshot.exists && snapshot.data() != null) {
      final data = Map<String, dynamic>.from(snapshot.data()!);
      var nickname = _cleanNickname(data['nickname'] as String?);
      final updates = <String, dynamic>{};
      if (nickname.isEmpty) {
        nickname = _cleanNickname(user.displayName ?? fallbackNickname);
        if (nickname.isNotEmpty) {
          updates['nickname'] = nickname;
          data['nickname'] = nickname;
        }
      }
      if (data.containsKey('email')) {
        updates['email'] = FieldValue.delete();
        data.remove('email');
      }
      final gender = (data['gender'] as String? ?? '').trim();
      if (!data.containsKey('profileComplete') &&
          nickname.trim().length >= 2 &&
          gender.isNotEmpty) {
        updates['profileComplete'] = true;
        data['profileComplete'] = true;
      }
      if (data['nicknameLower'] != nickname.trim().toLowerCase()) {
        updates['nicknameLower'] = nickname.trim().toLowerCase();
        data['nicknameLower'] = nickname.trim().toLowerCase();
      }
      if (updates.isNotEmpty) {
        updates['updatedAt'] = FieldValue.serverTimestamp();
        try {
          await ref.update(updates);
        } catch (_) {}
      }
      data['email'] = user.email ?? '';
      var profile = UserProfile.fromMap(user.uid, data);
      if (profile.zomeoId.isEmpty) {
        profile = await _allocateZomeoId(profile);
      }
      return profile;
    }
    final nickname = _cleanNickname(user.displayName ?? fallbackNickname);
    final data = <String, dynamic>{
      'nickname': nickname,
      'nicknameLower': nickname.toLowerCase(),
      'gender': '',
      'country': 'PK',
      'dateOfBirth': '',
      'age': 0,
      'profileComplete': false,
      'level': 1,
      'bio': 'New to Mini Voice Party.',
      'isAnonymous': user.isAnonymous,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    await ref.set(data);
    data['email'] = user.email ?? '';
    return _allocateZomeoId(UserProfile.fromMap(user.uid, data));
  }

  Future<UserProfile> _allocateZomeoId(UserProfile profile) async {
    final random = math.Random.secure();
    for (var attempt = 0; attempt < 12; attempt++) {
      final id = '${10000000 + random.nextInt(90000000)}';
      try {
        await firestore.runTransaction((transaction) async {
          final userRef = firestore.collection('users').doc(profile.uid);
          final current = await transaction.get(userRef);
          final existing = current.data()?['zomeoId']?.toString() ?? '';
          if (existing.isNotEmpty) return;
          final reservation = firestore.collection('zomeoIds').doc(id);
          final reserved = await transaction.get(reservation);
          if (reserved.exists) {
            throw StateError('zomeo-id-taken');
          }
          transaction.set(reservation, {
            'uid': profile.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          transaction.update(userRef, {
            'zomeoId': id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
        final snapshot = await firestore
            .collection('users')
            .doc(profile.uid)
            .get();
        final data = Map<String, dynamic>.from(snapshot.data() ?? {});
        data['email'] = profile.email;
        return UserProfile.fromMap(profile.uid, data);
      } on StateError {
        continue;
      } catch (_) {
        return profile;
      }
    }
    return profile;
  }

  Future<UserProfile> saveProfile({
    required String nickname,
    required String gender,
    required String country,
    required DateTime dateOfBirth,
    String bio = '',
    String avatarUrl = '',
  }) async {
    final user = auth.currentUser;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'no-current-user',
        message: 'Please log in again.',
      );
    }
    try {
      await user.updateDisplayName(nickname.trim());
    } catch (_) {}
    final ref = firestore.collection('users').doc(user.uid);
    final cleanCountry = country.trim().toUpperCase();
    final dob =
        '${dateOfBirth.year.toString().padLeft(4, '0')}-'
        '${dateOfBirth.month.toString().padLeft(2, '0')}-'
        '${dateOfBirth.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    var age = now.year - dateOfBirth.year;
    if (now.month < dateOfBirth.month ||
        (now.month == dateOfBirth.month && now.day < dateOfBirth.day)) {
      age--;
    }
    if (age < 0) age = 0;
    try {
      await ref.set({
        'email': FieldValue.delete(),
        'nickname': nickname.trim(),
        'nicknameLower': nickname.trim().toLowerCase(),
        'gender': gender,
        'profileComplete': true,
        'country': cleanCountry,
        'dateOfBirth': dob,
        'age': age,
        'bio': bio.trim().isEmpty ? 'New to Mini Voice Party.' : bio.trim(),
        if (avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
        'isAnonymous': user.isAnonymous,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      try {
        await ref.update({
          'nickname': nickname.trim(),
          'nicknameLower': nickname.trim().toLowerCase(),
          'gender': gender,
          'profileComplete': true,
          'country': cleanCountry,
          'dateOfBirth': dob,
          'age': age,
          if (bio.trim().isNotEmpty) 'bio': bio.trim(),
          if (avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } on FirebaseException catch (retryError) {
        // Rules not published yet may reject dateOfBirth; saving
        // nickname+gender+country still lets the user enter, and
        // the full identity saves once the new rules are published.
        if (retryError.code != 'permission-denied') rethrow;
        await ref.update({
          'nickname': nickname.trim(),
          'nicknameLower': nickname.trim().toLowerCase(),
          'gender': gender,
          'country': cleanCountry,
          if (bio.trim().isNotEmpty) 'bio': bio.trim(),
          if (avatarUrl.isNotEmpty) 'avatarUrl': avatarUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }
    final snapshot = await ref.get();
    final data = Map<String, dynamic>.from(snapshot.data() ?? {});
    data['email'] = user.email ?? '';
    return UserProfile.fromMap(user.uid, data);
  }

  Future<void> signOut() async {
    if (_googleInit != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    try {
      await FacebookAuth.instance.logOut();
    } catch (_) {}
    await auth.signOut();
  }

  Future<void> deleteAccount() async {
    final user = auth.currentUser;
    if (user == null) return;
    final lastSignIn = user.metadata.lastSignInTime;
    if (lastSignIn != null &&
        DateTime.now().difference(lastSignIn) > const Duration(minutes: 5)) {
      throw FirebaseAuthException(
        code: 'requires-recent-login',
        message: 'Please log in again before destroying your account.',
      );
    }
    await firestore.collection('users').doc(user.uid).delete();
    await user.delete();
  }

  static String messageFor(Object error) {
    if (error is SocialSignInCancelled) return error.message;
    if (error is GoogleSignInException) {
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled => 'Google sign-in was cancelled.',
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google sign-in is not set up yet. Please use email for now.',
        GoogleSignInExceptionCode.interrupted ||
        GoogleSignInExceptionCode.uiUnavailable =>
          'Google sign-in was interrupted. Please try again.',
        _ => 'Google sign-in failed. Please try again.',
      };
    }
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Enter a valid email address.';
        case 'user-disabled':
          return 'This account has been disabled.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email or password is incorrect.';
        case 'email-already-in-use':
          return 'An account already exists with this email. Log in instead.';
        case 'weak-password':
          return 'Password must be at least 6 characters.';
        case 'too-many-requests':
          return 'Too many attempts. Please wait and try again.';
        case 'network-request-failed':
          return 'Network error. Check your internet and try again.';
        case 'requires-recent-login':
          return 'Please log out, log in again, then delete your account.';
        case 'operation-not-allowed':
          return 'This sign-in method is not enabled yet.';
        case 'account-exists-with-different-credential':
          return 'An account already exists with this email using another '
              'sign-in method. Log in with that method instead.';
        case 'facebook-login-failed':
          return 'Facebook sign-in is not set up yet or failed. '
              'Please use Google or email for now.';
        default:
          return error.message ?? 'Authentication failed. Please try again.';
      }
    }
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Could not load your profile. Please try again in a little while; '
          'if it still does not work, please send a screenshot.';
    }
    return 'Something went wrong. Please try again.';
  }
}
