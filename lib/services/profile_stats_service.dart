import 'package:cloud_firestore/cloud_firestore.dart';

/// One user in a Sent/Received gift list, aggregated from the real
/// `giftTransactions` documents (never from wallet totals, so the list
/// always matches actual gift history).
class GiftUserAggregate {
  final String uid;
  final String name;
  final int totalCoins;
  final int giftCount;
  final DateTime? lastAt;

  const GiftUserAggregate({
    required this.uid,
    required this.name,
    required this.totalCoins,
    required this.giftCount,
    this.lastAt,
  });
}

class VisitorRecord {
  final String uid;
  final int count;
  final DateTime? lastVisit;

  const VisitorRecord({required this.uid, required this.count, this.lastVisit});
}

class ProfileStatsService {
  ProfileStatsService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;

  /// Pure aggregation over gift transaction maps, kept static so it can be
  /// unit-tested without Firestore. [sent] picks recipients of my gifts,
  /// otherwise senders of gifts I received. Sorted by total coins desc.
  static List<GiftUserAggregate> aggregateGiftTransactions(
    Iterable<Map<String, dynamic>> docs, {
    required String myUid,
    required bool sent,
  }) {
    final byUid = <String, GiftUserAggregate>{};
    for (final data in docs) {
      final senderUid = data['senderUid'] as String? ?? '';
      final recipientUid = data['recipientUid'] as String? ?? '';
      if (sent ? senderUid != myUid : recipientUid != myUid) continue;
      final otherUid = sent ? recipientUid : senderUid;
      if (otherUid.isEmpty || otherUid == myUid) continue;
      final otherName =
          (sent ? data['recipientName'] : data['senderName']) as String? ?? '';
      final coins = (data['totalCoins'] as num?)?.toInt() ?? 0;
      final created = data['createdAt'];
      final at = created is Timestamp
          ? created.toDate()
          : created is DateTime
          ? created
          : null;
      final existing = byUid[otherUid];
      byUid[otherUid] = GiftUserAggregate(
        uid: otherUid,
        name: otherName.trim().isNotEmpty
            ? otherName.trim()
            : (existing?.name ?? 'Mini Voice Party user'),
        totalCoins: (existing?.totalCoins ?? 0) + coins,
        giftCount: (existing?.giftCount ?? 0) + 1,
        lastAt: _latest(existing?.lastAt, at),
      );
    }
    final list = byUid.values.toList()
      ..sort((a, b) => b.totalCoins.compareTo(a.totalCoins));
    return list;
  }

  /// Live Sent/Received gift users for the signed-in user. The query is a
  /// single-field equality (no composite index) and the Firestore rules only
  /// allow listing transactions where I am sender or recipient, so this is
  /// intentionally only ever called for my own uid.
  static DateTime? _latest(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return b.isAfter(a) ? b : a;
  }

  Stream<List<GiftUserAggregate>> giftUsersStream(
    String myUid, {
    required bool sent,
  }) {
    return firestore
        .collection('giftTransactions')
        .where(sent ? 'senderUid' : 'recipientUid', isEqualTo: myUid)
        .limit(500)
        .snapshots()
        .map(
          (snapshot) => aggregateGiftTransactions(
            snapshot.docs.map((doc) => doc.data()),
            myUid: myUid,
            sent: sent,
          ),
        );
  }

  Stream<List<VisitorRecord>> visitorsStream(String uid) {
    return firestore
        .collection('users')
        .doc(uid)
        .collection('visitors')
        .limit(100)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) {
            final data = doc.data();
            final last = data['lastVisit'];
            return VisitorRecord(
              uid: doc.id,
              count: (data['count'] as num?)?.toInt() ?? 1,
              lastVisit: last is Timestamp ? last.toDate() : null,
            );
          }).toList();
          list.sort((a, b) {
            final at = a.lastVisit;
            final bt = b.lastVisit;
            if (at == null && bt == null) return 0;
            if (at == null) return 1;
            if (bt == null) return -1;
            return bt.compareTo(at);
          });
          return list;
        });
  }

  /// Records that [myUid] viewed [targetUid]'s profile. Best-effort: callers
  /// ignore failures (e.g. rules not published yet) so profile viewing never
  /// breaks because of visitor tracking.
  Future<void> recordVisit(String myUid, String targetUid) async {
    if (myUid.isEmpty || targetUid.isEmpty || myUid == targetUid) return;
    final ref = firestore
        .collection('users')
        .doc(targetUid)
        .collection('visitors')
        .doc(myUid);
    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ref);
      final count = (snapshot.data()?['count'] as num?)?.toInt() ?? 0;
      transaction.set(ref, {
        'visitorUid': myUid,
        'count': count + 1,
        'lastVisit': FieldValue.serverTimestamp(),
      });
    });
  }
}
