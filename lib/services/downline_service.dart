import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/commission_plan.dart';

/// One direct downline member with real sending/diamond
/// numbers. Sending is the gift sending in that member's
/// chain: for a host, gifts received; for agency/BD/admin/
/// super/manager/global, the sending their commission entries
/// were paid on. Diamonds are pending + valid from both the
/// wallet and the commission wallet.
class DownlineRow {
  final String uid;
  final String name;
  final String zomeoId;
  final String role;
  final String avatarUrl;
  final int weeklySending;
  final int monthlySending;
  final int pendingDiamonds;
  final int validDiamonds;
  final DateTime? lastSendingAt;

  const DownlineRow({
    required this.uid,
    required this.name,
    this.zomeoId = '',
    this.role = '',
    this.avatarUrl = '',
    this.weeklySending = 0,
    this.monthlySending = 0,
    this.pendingDiamonds = 0,
    this.validDiamonds = 0,
    this.lastSendingAt,
  });

  int get totalDiamonds => pendingDiamonds + validDiamonds;

  /// Working = real sending in the last 7 days.
  bool workingAt(DateTime now) =>
      lastSendingAt != null &&
      now.difference(lastSendingAt!) <= const Duration(days: 7);

  DownlineRow copyWith({
    int? weeklySending,
    int? monthlySending,
    int? pendingDiamonds,
    int? validDiamonds,
    DateTime? lastSendingAt,
  }) => DownlineRow(
    uid: uid,
    name: name,
    zomeoId: zomeoId,
    role: role,
    avatarUrl: avatarUrl,
    weeklySending: weeklySending ?? this.weeklySending,
    monthlySending: monthlySending ?? this.monthlySending,
    pendingDiamonds: pendingDiamonds ?? this.pendingDiamonds,
    validDiamonds: validDiamonds ?? this.validDiamonds,
    lastSendingAt: lastSendingAt ?? this.lastSendingAt,
  );
}

enum DownlineSort { sending, diamonds, name }

class DownlineService {
  DownlineService({FirebaseFirestore? firestore}) : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  /// PKT calendar week (Monday start) and month windows.
  static ({DateTime weekStart, DateTime monthStart}) windows(
    DateTime nowUtc,
  ) {
    final pkt = nowUtc.toUtc().add(const Duration(hours: 5));
    final today = DateTime.utc(pkt.year, pkt.month, pkt.day);
    final monday = today.subtract(Duration(days: pkt.weekday - 1));
    return (
      weekStart: monday.subtract(const Duration(hours: 5)),
      monthStart: DateTime.utc(
        pkt.year,
        pkt.month,
        1,
      ).subtract(const Duration(hours: 5)),
    );
  }

  /// Pure aggregation over (sending, at) events, shared with
  /// tests so weekly/monthly/status can never drift.
  static ({int weekly, int monthly, DateTime? last}) aggregate(
    Iterable<({int sending, DateTime? at})> events,
    DateTime nowUtc,
  ) {
    final w = windows(nowUtc);
    var weekly = 0;
    var monthly = 0;
    DateTime? last;
    for (final event in events) {
      final at = event.at;
      if (at == null) continue;
      if (!at.isBefore(w.weekStart)) weekly += event.sending;
      if (!at.isBefore(w.monthStart)) monthly += event.sending;
      if (last == null || at.isAfter(last)) last = at;
    }
    return (weekly: weekly, monthly: monthly, last: last);
  }

  static List<DownlineRow> searchSort(
    List<DownlineRow> rows, {
    String query = '',
    DownlineSort sort = DownlineSort.sending,
  }) {
    final q = query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? [...rows]
        : rows
              .where(
                (r) =>
                    r.name.toLowerCase().contains(q) ||
                    r.zomeoId.toLowerCase().contains(q) ||
                    r.uid.toLowerCase().contains(q),
              )
              .toList();
    filtered.sort((a, b) {
      return switch (sort) {
        DownlineSort.sending => b.monthlySending.compareTo(a.monthlySending),
        DownlineSort.diamonds => b.totalDiamonds.compareTo(a.totalDiamonds),
        DownlineSort.name => a.name.toLowerCase().compareTo(
          b.name.toLowerCase(),
        ),
      };
    });
    return filtered;
  }

  /// Direct downline of [parentUid]: hierarchy children plus,
  /// for an agency, its hosts (hostAgencyId). Real data only;
  /// an empty result is an honest empty list.
  Future<List<DownlineRow>> downline(String parentUid) async {
    if (!isReady || parentUid.isEmpty) return const [];
    final byUid = <String, Map<String, dynamic>>{};
    final children = await firestore
        .collection('users')
        .where('hierarchyParentUid', isEqualTo: parentUid)
        .limit(200)
        .get();
    for (final doc in children.docs) {
      byUid[doc.id] = doc.data();
    }
    final hosts = await firestore
        .collection('users')
        .where('hostAgencyId', isEqualTo: parentUid)
        .limit(200)
        .get();
    for (final doc in hosts.docs) {
      if (doc.id != parentUid) byUid[doc.id] = doc.data();
    }
    final now = DateTime.now().toUtc();
    final rows = <DownlineRow>[];
    for (final entry in byUid.entries) {
      rows.add(await _rowFor(entry.key, entry.value, now));
    }
    return searchSort(rows);
  }

  Future<DownlineRow> _rowFor(
    String uid,
    Map<String, dynamic> profile,
    DateTime now,
  ) async {
    String text(String key) =>
        profile[key] is String ? profile[key] as String : '';
    final tags = profile['tags'] is List
        ? (profile['tags'] as List).whereType<String>().toList()
        : const <String>[];
    var role = CommissionPlan.normalizeRole(text('hierarchyRole'));
    if (role.isEmpty) {
      role = tags.contains('Agency')
          ? 'agency'
          : tags.contains('BD')
          ? 'bd'
          : tags.contains('Admin')
          ? 'admin'
          : tags.contains('Super Admin')
          ? 'superadmin'
          : tags.contains('Manager')
          ? 'manager'
          : tags.contains('Global Manager')
          ? 'globalmanager'
          : 'host';
    }
    var row = DownlineRow(
      uid: uid,
      name: text('nickname').isEmpty ? 'Mini Voice Party user' : text('nickname'),
      zomeoId: profile['zomeoId']?.toString() ?? '',
      role: role,
      avatarUrl: text('avatarUrl'),
    );
    // Diamonds: wallet valid+pending and commission valid+pending.
    var pending = 0;
    var valid = 0;
    try {
      final wallet = await firestore.collection('wallets').doc(uid).get();
      valid += (wallet.data()?['beans'] as num?)?.toInt() ?? 0;
      pending += (wallet.data()?['pendingBeans'] as num?)?.toInt() ?? 0;
    } catch (_) {
      // One unreadable wallet must not blank the downline.
    }
    try {
      final commission = await firestore
          .collection('commissionWallets')
          .doc(uid)
          .get();
      valid += (commission.data()?['balanceCoins'] as num?)?.toInt() ?? 0;
      pending += (commission.data()?['pendingCoins'] as num?)?.toInt() ?? 0;
    } catch (_) {}
    row = row.copyWith(pendingDiamonds: pending, validDiamonds: valid);

    // Sending events.
    final events = <({int sending, DateTime? at})>[];
    try {
      if (role == 'host') {
        final gifts = await firestore
            .collection('giftTransactions')
            .where('recipientUid', isEqualTo: uid)
            .limit(1000)
            .get();
        for (final doc in gifts.docs) {
          final created = doc.data()['createdAt'];
          events.add((
            sending: (doc.data()['totalCoins'] as num?)?.toInt() ?? 0,
            at: created is Timestamp ? created.toDate() : null,
          ));
        }
      } else {
        final entries = await firestore
            .collection('commissionEntries')
            .where('uid', isEqualTo: uid)
            .limit(1000)
            .get();
        for (final doc in entries.docs) {
          if (doc.data()['type'] != 'gift_commission') continue;
          final created = doc.data()['createdAt'];
          events.add((
            sending: (doc.data()['giftCoins'] as num?)?.toInt() ?? 0,
            at: created is Timestamp ? created.toDate() : null,
          ));
        }
      }
    } catch (_) {}
    final totals = aggregate(events, now);
    return row.copyWith(
      weeklySending: totals.weekly,
      monthlySending: totals.monthly,
      lastSendingAt: totals.last,
    );
  }
}
