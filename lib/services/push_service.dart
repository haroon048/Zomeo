import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushService {
  PushService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;
  final StreamController<String> _foreground =
      StreamController<String>.broadcast();
  StreamSubscription<RemoteMessage>? _messageSub;
  StreamSubscription<String>? _tokenSub;
  String? _uid;
  String? _tokenHash;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;
  Stream<String> get foregroundMessages => _foreground.stream;

  static String tokenHash(String token) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(token)) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    final second = token.length;
    return 'dev_${hash.toRadixString(16).padLeft(8, '0')}_$second';
  }

  Future<void> start(String uid) async {
    if (!isReady || uid.isEmpty || kIsWeb) return;
    _uid = uid;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      await _tokenSub?.cancel();
      _tokenSub = messaging.onRegistered.listen((token) {
        final currentUid = _uid;
        if (currentUid != null) {
          _saveToken(currentUid, token).catchError((Object _) {});
        }
      });
      await messaging.register();
      await _messageSub?.cancel();
      _messageSub = FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ?? 'Zomeo';
        final body = message.notification?.body ?? '';
        _foreground.add(body.isEmpty ? title : '$title: $body');
      });
    } catch (_) {}
  }

  Future<void> _saveToken(String uid, String token) async {
    final hash = tokenHash(token);
    _tokenHash = hash;
    await firestore
        .collection('users')
        .doc(uid)
        .collection('devices')
        .doc(hash)
        .set({
          'token': token,
          'platform': defaultTargetPlatform.name,
          'updatedAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> stop({bool deleteTokenRecord = true}) async {
    final uid = _uid;
    final hash = _tokenHash;
    _uid = null;
    _tokenHash = null;
    await _messageSub?.cancel();
    await _tokenSub?.cancel();
    _messageSub = null;
    _tokenSub = null;
    if (deleteTokenRecord &&
        isReady &&
        uid != null &&
        hash != null &&
        hash.isNotEmpty) {
      try {
        await firestore
            .collection('users')
            .doc(uid)
            .collection('devices')
            .doc(hash)
            .delete();
      } catch (_) {}
    }
  }

  Future<void> dispose() async {
    await stop(deleteTokenRecord: false);
    await _foreground.close();
  }
}
