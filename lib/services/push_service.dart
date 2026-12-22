import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushService {
  PushService({FirebaseFirestore? firestore}) : _firestore = firestore;

  static const String channelId = 'zomeo_notifications';
  static const String channelName = 'Mini Voice Party notifications';

  final FirebaseFirestore? _firestore;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _foreground =
      StreamController<String>.broadcast();
  final StreamController<void> _taps = StreamController<void>.broadcast();
  StreamSubscription<RemoteMessage>? _messageSub;
  StreamSubscription<RemoteMessage>? _openedSub;
  StreamSubscription<String>? _tokenSub;
  String? _uid;
  String? _tokenHash;
  bool _localReady = false;
  int _notificationId = 0;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;
  Stream<String> get foregroundMessages => _foreground.stream;
  Stream<void> get notificationTaps => _taps.stream;

  static String tokenHash(String token) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode(token)) {
      hash ^= byte;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    final second = token.length;
    return 'dev_${hash.toRadixString(16).padLeft(8, '0')}_$second';
  }

  Future<void> _initLocalNotifications() async {
    if (_localReady || kIsWeb) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (_) => _taps.add(null),
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            channelId,
            channelName,
            description: 'Messages, gifts and room activity',
            importance: Importance.high,
          ),
        );
    _localReady = true;
    final launch = await _localNotifications.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _taps.add(null);
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final title = message.notification?.title ?? 'Mini Voice Party';
    final body = message.notification?.body ?? '';
    _foreground.add(body.isEmpty ? title : '$title: $body');
    if (!_localReady) return;
    try {
      await _localNotifications.show(
        id: _notificationId++,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: 'Messages, gifts and room activity',
            importance: Importance.high,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(),
        ),
        payload: 'notifications',
      );
    } catch (_) {}
  }

  Future<void> start(String uid) async {
    if (!isReady || uid.isEmpty || kIsWeb) return;
    _uid = uid;
    try {
      await _initLocalNotifications();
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
      _messageSub = FirebaseMessaging.onMessage.listen(_showForeground);
      await _openedSub?.cancel();
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(
        (_) => _taps.add(null),
      );
      final initial = await messaging.getInitialMessage();
      if (initial != null) _taps.add(null);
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
    await _openedSub?.cancel();
    await _tokenSub?.cancel();
    _messageSub = null;
    _openedSub = null;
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
    await _taps.close();
  }
}
