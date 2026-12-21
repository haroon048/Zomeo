import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/chat_message.dart';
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

  test('sending stays for the room session, not after re-entry', () {
    final state = AppState();
    final oldGift = ChatMessage(
      id: 'gift-old',
      sender: 'Sender',
      text: 'sent Rose x1 to One (100 coins)',
      isGift: true,
      recipientUid: 'u1',
      recipientName: 'One',
      giftName: 'Rose',
      giftQuantity: 1,
      // Long past the old few-second expiry: still this session's
      // latest sending, so the seat keeps showing it.
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    );
    state.rememberSessionSeatGifts([oldGift]);
    expect(state.recentGiftFor('u1', 'One')?.id, 'gift-old');

    // Leaving and re-entering clears the session: no old sending
    // until a new gift is sent in the new visit.
    state.clearSeatSendingSession();
    expect(state.recentGiftFor('u1', 'One'), isNull);

    final gift = EconomyCatalog.gifts.first;
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: gift,
      quantity: 1,
    );
    expect(state.recentGiftFor('u1', 'One'), isNotNull);
  });

  test('failed gift restores the earlier session sending', () {
    final state = AppState();
    state.rememberSessionSeatGifts([
      ChatMessage(
        id: 'gift-first',
        sender: 'Sender',
        text: 'sent Rose x1 to One (100 coins)',
        isGift: true,
        recipientUid: 'u1',
        recipientName: 'One',
        giftName: 'Rose',
        giftQuantity: 1,
        createdAt: DateTime.now(),
      ),
    ]);
    final gift = EconomyCatalog.gifts.last;
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: gift,
      quantity: 3,
    );
    expect(state.recentGiftFor('u1', 'One')?.giftName, gift.name);
    state.clearSeatSending(['u1']);
    expect(state.recentGiftFor('u1', 'One')?.id, 'gift-first');
  });

  test('sending badge is a fast box, not a slow pill', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();
    final badge = screen.substring(
      screen.indexOf('class _GiftSeatBadge'),
      screen.indexOf('class _GlobalGiftMarquee'),
    );
    expect(badge, contains('Duration(milliseconds: 180)'));
    expect(badge, contains('Curves.easeOutBack'));
    expect(badge, contains('borderRadius: BorderRadius.circular(6)'));
    expect(badge, contains("'Sending... \$coinsLabel'"));
    // The box itself never hides on a timer; it stays under the
    // seat for the whole room session.
    expect(badge, isNot(contains('_visible = false')));
    expect(screen, isNot(contains('_hiddenSeatGiftIds')));
    final sheet = File('lib/views/room/gift_sheet.dart').readAsStringSync();
    expect(sheet, contains('Duration(milliseconds: 300)'));
    expect(sheet, isNot(contains('Duration(milliseconds: 1100)')));
  });
}
