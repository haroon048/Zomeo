import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'dart:math' as math;

import '../models/user_profile.dart';
import 'email_index.dart';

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

  /// Minimal profile built from the Auth session alone. Used when the
  /// Firestore profile read fails (rules/offline) but the user is still
  /// signed in: a database error must never look like a logout.
  UserProfile fallbackProfile(User user) {
    final email = user.email ?? '';
    final nickname = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (email.contains('@') ? email.split('@').first : 'Zomeo user');
    return UserProfile(
      uid: user.uid,
      email: email,
      nickname: nickname,
      gender: '',
      country: 'PK',
      level: 1,
      bio: 'New to Zomeo.',
      isAnonymous: user.isAnonymous,
    );
  }

  Future<UserProfile> loadOrCreateProfile(User user) async {
    await writeEmailIndex(firestore, user);
    final ref = firestore.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    if (snapshot.exists && snapshot.data() != null) {
      final data = Map<String, dynamic>.from(snapshot.data()!);
      final nickname = data['nickname'] as String? ?? user.displayName ?? '';
      final updates = <String, dynamic>{};
      if (data.containsKey('email')) {
        updates['email'] = FieldValue.delete();
        data.remove('email');
      }
      if (data['nicknameLower'] != nickname.trim().toLowerCase()) {
        updates['nicknameLower'] = nickname.trim().toLowerCase();
        data['nicknameLower'] = nickname.trim().toLowerCase();
      }
      if (updates.isNotEmpty) {
        updates['updatedAt'] = FieldValue.serverTimestamp();
        try {
          await ref.update(updates);
        } catch (_) {
          // Profile repair is best-effort; it must never block login.
        }
      }
      data['email'] = user.email ?? '';
      var profile = UserProfile.fromMap(user.uid, data);
      if (profile.zomeoId.isEmpty) {
        profile = await _allocateZomeoId(profile);
      }
      return profile;
    }
    final data = <String, dynamic>{
      'nickname': (user.displayName ?? '').trim(),
      'nicknameLower': (user.displayName ?? '').trim().toLowerCase(),
      'gender': '',
      'country': 'PK',
      'level': 1,
      'bio': 'New to Zomeo.',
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
        // Rules not published yet or offline: login must not break.
        // ID will be allocated on a later login.
        return profile;
      }
    }
    return profile;
  }

  Future<UserProfile> saveProfile({
    required String nickname,
    required String gender,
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
    try {
      await ref.set({
        'email': FieldValue.delete(),
        'nickname': nickname.trim(),
        'nicknameLower': nickname.trim().toLowerCase(),
        'gender': gender,
        'country': 'PK',
        'bio': 'New to Zomeo.',
        'isAnonymous': user.isAnonymous,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      if (error.code != 'permission-denied') rethrow;
      // A stale equipped cosmetic or legacy field can make the general
      // profile rule deny the full write. Retry with only the fields
      // this screen owns.
      await ref.update({
        'nickname': nickname.trim(),
        'nicknameLower': nickname.trim().toLowerCase(),
        'gender': gender,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    final snapshot = await ref.get();
    final data = Map<String, dynamic>.from(snapshot.data() ?? {});
    data['email'] = user.email ?? '';
    return UserProfile.fromMap(user.uid, data);
  }

  Future<void> signOut() => auth.signOut();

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
        default:
          return error.message ?? 'Authentication failed. Please try again.';
      }
    }
    if (error is FirebaseException && error.code == 'permission-denied') {
      return 'Profile load nahi ho saka. Thodi dair baad dobara try karo; '
          'phir bhi na ho to screenshot bhej do.';
    }
    return 'Something went wrong. Please try again.';
  }
}
