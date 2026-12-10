import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/host_stats.dart';

class HostStatsService {
  HostStatsService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  Stream<List<HostDayStats>> daysStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('hostStats')
        .doc(uid)
        .collection('days')
        .orderBy('dateKey', descending: true)
        .limit(14)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => HostDayStats.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<GiftReceipt>> receivedGiftsStream(String uid) {
    if (!isReady || uid.isEmpty) return Stream.value(const []);
    return firestore
        .collection('giftTransactions')
        .where('recipientUid', isEqualTo: uid)
        .limit(1000)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = Map<String, dynamic>.from(doc.data());
            final created = data['createdAt'];
            if (created is Timestamp) data['createdAt'] = created.toDate();
            return GiftReceipt.fromMap(data);
          }).toList(),
        );
  }

  Future<void> addLiveSeconds(String uid, String dateKey, int seconds) async {
    if (!isReady || uid.isEmpty || seconds <= 0) return;
    var remaining = seconds;
    while (remaining > 0) {
      final chunk = remaining > 300 ? 300 : remaining;
      await _addChunk(uid, dateKey, chunk);
      remaining -= chunk;
    }
  }

  Future<void> _addChunk(String uid, String dateKey, int seconds) {
    final ref = firestore
        .collection('hostStats')
        .doc(uid)
        .collection('days')
        .doc(dateKey);
    return firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final current = (snapshot.data()?['liveSeconds'] as num?)?.toInt() ?? 0;
      final next = current + seconds > 86400 ? 86400 : current + seconds;
      if (next == current && snapshot.exists) return;
      transaction.set(ref, {
        'dateKey': dateKey,
        'liveSeconds': next,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
