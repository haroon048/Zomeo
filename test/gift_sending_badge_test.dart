import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/providers/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sending box shows at once under every selected seat', () {
    final state = AppState();
    final gift = EconomyCatalog.gifts.first;
    state.showSeatSendingNow(
      [
        (uid: 'u1', name: 'One'),
        (uid: 'u2', name: 'Two'),
        (uid: 'u3', name: 'Three'),
      ],
      gift: gift,
      quantity: 2,
    );
    for (final uid in ['u1', 'u2', 'u3']) {
      final sending = state.recentGiftFor(uid, '');
      expect(sending, isNotNull);
      expect(sending!.recipientUid, uid);
      expect(sending.giftName, gift.name);
      expect(sending.giftQuantity, 2);
    }
    expect(state.recentGiftFor('u4', 'Four'), isNull);
    state.clearSeatSending(['u2']);
    expect(state.recentGiftFor('u2', 'Two'), isNull);
    expect(state.recentGiftFor('u1', 'One'), isNotNull);
  });

  test('sending badge is a fast box, not a slow pill', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();
    final badge = screen.substring(screen.indexOf('class _GiftSeatBadge'));
    expect(badge, contains('Duration(milliseconds: 180)'));
    expect(badge, contains('Curves.easeOutBack'));
    expect(badge, contains('borderRadius: BorderRadius.circular(6)'));
    expect(badge, contains("'Sending... \$coinsLabel'"));
    final sheet = File('lib/views/room/gift_sheet.dart').readAsStringSync();
    expect(sheet, contains('Duration(milliseconds: 300)'));
    expect(sheet, isNot(contains('Duration(milliseconds: 1100)')));
  });
}
