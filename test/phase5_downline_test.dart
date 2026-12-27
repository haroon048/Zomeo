import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/services/downline_service.dart';

void main() {
  test('weekly/monthly sending windows and working status', () {
    // 28 Dec 2026 is a Monday (PKT). Week starts that Monday.
    final now = DateTime.utc(2026, 12, 28, 10);
    final totals = DownlineService.aggregate([
      (sending: 100, at: DateTime.utc(2026, 12, 28, 1)),
      (sending: 50, at: DateTime.utc(2026, 12, 20, 1)),
      (sending: 25, at: DateTime.utc(2026, 11, 30, 1)),
    ], now);
    expect(totals.weekly, 100);
    expect(totals.monthly, 150);
    expect(totals.last, DateTime.utc(2026, 12, 28, 1));

    const working = DownlineRow(uid: 'a', name: 'A');
    expect(working.workingAt(now), isFalse);
    final active = working.copyWith(
      lastSendingAt: now.subtract(const Duration(days: 6)),
    );
    expect(active.workingAt(now), isTrue);
    final stale = working.copyWith(
      lastSendingAt: now.subtract(const Duration(days: 8)),
    );
    expect(stale.workingAt(now), isFalse);
  });

  test('search by name/ID and sort sending/diamonds/name', () {
    const rows = [
      DownlineRow(
        uid: 'u1',
        name: 'Zara',
        zomeoId: '1001',
        monthlySending: 500,
        pendingDiamonds: 10,
        validDiamonds: 90,
      ),
      DownlineRow(
        uid: 'u2',
        name: 'Ali',
        zomeoId: '1002',
        monthlySending: 900,
        pendingDiamonds: 5,
        validDiamonds: 5,
      ),
    ];
    expect(rows.first.totalDiamonds, 100);
    expect(
      DownlineService.searchSort(rows).map((r) => r.uid),
      ['u2', 'u1'],
    );
    expect(
      DownlineService.searchSort(
        rows,
        sort: DownlineSort.diamonds,
      ).map((r) => r.uid),
      ['u1', 'u2'],
    );
    expect(
      DownlineService.searchSort(rows, sort: DownlineSort.name).first.name,
      'Ali',
    );
    expect(DownlineService.searchSort(rows, query: '1001').single.uid, 'u1');
    expect(DownlineService.searchSort(rows, query: 'zar').single.uid, 'u1');
    expect(DownlineService.searchSort(rows, query: 'none'), isEmpty);
  });

  test('downline in every panel, drill-down, honest empty, rules', () {
    for (final path in [
      'lib/views/agency/agency_screen.dart',
      'lib/views/admin/bd_center_screen.dart',
      'lib/views/admin/admin_panel_screen.dart',
      'lib/views/admin/super_admin_panel_screen.dart',
      'lib/views/admin/manager_role_panel_screen.dart',
      'lib/views/admin/manager_panel_screen.dart',
    ]) {
      expect(File(path).readAsStringSync(), contains('DownlineCard'),
          reason: path);
    }
    final card = File('lib/widgets/downline_card.dart').readAsStringSync();
    expect(card, contains('DownlineScreen'));
    expect(card, contains('Working'));
    expect(card, contains('Not working'));
    expect(card, contains('Abhi koi downline member linked nahi hai'));
    final service = File(
      'lib/services/downline_service.dart',
    ).readAsStringSync();
    expect(service, contains("where('hierarchyParentUid'"));
    expect(service, contains("where('hostAgencyId'"));
    expect(service, contains('pendingBeans'));
    expect(service, contains('pendingCoins'));
    final rules = File('firestore.rules').readAsStringSync();
    // Ancestor (parent chain) can read downline commission data.
    expect(rules, contains('function z143(a)'));
    expect(rules, contains('z143(u)'));
    expect(rules, contains('z143(ou())'));
    expect(rules, contains('z143(od().recipientUid)'));
  });
}
