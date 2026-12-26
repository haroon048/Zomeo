import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('panels show no diamond system for now', () {
    const panelFiles = [
      'lib/views/host/host_center_screen.dart',
      'lib/views/agency/agency_screen.dart',
      'lib/views/admin/admin_panel_screen.dart',
      'lib/views/admin/bd_center_screen.dart',
      'lib/views/admin/manager_panel_screen.dart',
      'lib/views/admin/manager_role_panel_screen.dart',
      'lib/views/admin/super_admin_panel_screen.dart',
      'lib/views/messages/team_contacts_screen.dart',
    ];
    for (final path in panelFiles) {
      final source = File(path).readAsStringSync().toLowerCase();
      expect(source, isNot(contains('diamond')), reason: path);
      expect(source, isNot(contains('salarytargetscard')), reason: path);
    }
    final host = File(
      'lib/views/host/host_center_screen.dart',
    ).readAsStringSync();
    expect(host, contains('Coins Balance'));
    expect(host, contains('Gift coins received'));
    // Coin Seller panel is the one exception: it approves
    // diamond withdrawal requests (20,000 Diamond = \$1), it
    // shows no salary/diamond earning system of its own.
    final seller = File(
      'lib/views/coin_seller/coin_seller_panel_screen.dart',
    ).readAsStringSync();
    expect(seller, contains('Withdrawal Requests'));
    expect(seller, contains('20,000 Diamond = '));
    expect(seller.toLowerCase(), isNot(contains('salarytargetscard')));
  });
}
