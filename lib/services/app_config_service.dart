import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/app_config.dart';

/// Reads the Global Manager Panel settings from `appConfig/global`.
/// Only a global manager can write that document (enforced in the
/// panel, in ManagerService and in the Firestore rules); every
/// signed-in user can read it.
class AppConfigService {
  AppConfigService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get _db => _firestore ?? FirebaseFirestore.instance;

  Stream<AppConfig> stream() {
    if (Firebase.apps.isEmpty) return Stream.value(const AppConfig());
    return _db
        .collection('appConfig')
        .doc('global')
        .snapshots()
        .map((snap) => AppConfig.fromMap(snap.data()));
  }

  /// One fresh read, used before a VIP/SVIP purchase so the price
  /// charged always matches the price the rules validate against.
  Future<AppConfig> fetch() async {
    if (Firebase.apps.isEmpty) return const AppConfig();
    try {
      final snap = await _db.collection('appConfig').doc('global').get();
      return AppConfig.fromMap(snap.data());
    } catch (_) {
      return const AppConfig();
    }
  }
}
