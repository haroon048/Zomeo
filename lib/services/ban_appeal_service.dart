import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// One ban appeal sent to the manager. A banned user is logged out,
/// so the appeal carries the account email / Mini Voice Party ID the
/// user typed on the login screen; the manager reads these in the
/// Global Manager Panel and unbans from ID Ban / Unban if approved.
class BanAppeal {
  final String id;
  final String email;
  final String zomeoId;
  final String message;
  final String status;
  final DateTime? createdAt;

  const BanAppeal({
    required this.id,
    this.email = '',
    this.zomeoId = '',
    this.message = '',
    this.status = 'open',
    this.createdAt,
  });

  factory BanAppeal.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return BanAppeal(
      id: id,
      email: data['email'] as String? ?? '',
      zomeoId: data['zomeoId'] as String? ?? '',
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'open',
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }
}

class BanAppealService {
  BanAppealService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  /// Sends an appeal to the manager. Works while logged out (the
  /// banned user has just been logged out) as well as signed in.
  Future<void> sendAppeal({
    required String email,
    required String zomeoId,
    required String message,
  }) {
    final cleanMessage = message.trim();
    if (cleanMessage.isEmpty) {
      throw Exception('Write your message for the manager first.');
    }
    if (!isReady) {
      throw Exception('Please check your internet connection and try again.');
    }
    return firestore.collection('banAppeals').add({
      'email': email.trim().toLowerCase(),
      'zomeoId': zomeoId.trim(),
      'message': cleanMessage.length > 500
          ? cleanMessage.substring(0, 500)
          : cleanMessage,
      'status': 'open',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<BanAppeal>> appealsStream() {
    if (!isReady) return Stream.value(const []);
    return firestore.collection('banAppeals').limit(100).snapshots().map((
      snapshot,
    ) {
      final items = snapshot.docs
          .map((doc) => BanAppeal.fromMap(doc.id, doc.data()))
          .toList();
      items.sort((a, b) {
        final aOpen = a.status == 'open' ? 0 : 1;
        final bOpen = b.status == 'open' ? 0 : 1;
        if (aOpen != bOpen) return aOpen.compareTo(bOpen);
        final aTime = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bTime = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bTime.compareTo(aTime);
      });
      return items;
    });
  }

  Future<void> markReviewed(String appealId) {
    return firestore.collection('banAppeals').doc(appealId).update({
      'status': 'reviewed',
      'reviewedAt': FieldValue.serverTimestamp(),
    });
  }
}
