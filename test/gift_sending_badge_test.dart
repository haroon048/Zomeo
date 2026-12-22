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

  test('seat badge is gift box plus total, no Sending word', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();
    final badge = screen.substring(
      screen.indexOf('class _GiftSeatBadge'),
      screen.indexOf('class _GlobalGiftMarquee'),
    );
    expect(badge, contains('Duration(milliseconds: 180)'));
    expect(badge, contains('Curves.easeOutBack'));
    expect(badge, contains('borderRadius: BorderRadius.circular(6)'));
    expect(badge, isNot(contains('Sending')));
    expect(badge, contains('Icons.card_giftcard'));
    expect(badge, contains('AppState.formatGiftAmount(widget.totalCoins)'));
    // The box itself never hides on a timer; it stays under the
    // seat for the whole room session.
    expect(badge, isNot(contains('_visible = false')));
    expect(screen, isNot(contains('_hiddenSeatGiftIds')));
    final sheet = File('lib/views/room/gift_sheet.dart').readAsStringSync();
    // Send closes the sheet on tap; no artificial delay at all.
    expect(sheet, isNot(contains('Duration(milliseconds: 300)')));
    expect(sheet, isNot(contains('Duration(milliseconds: 1100)')));
    expect(sheet, contains('navigator.pop()'));
  });

  test('seat total adds up: Lion 600 then Kiss U 1000 makes 1.6k', () {
    final state = AppState();
    ChatMessage giftLine(String id, String name, int coins) => ChatMessage(
      id: id,
      senderUid: 'sender1',
      sender: 'Haroon',
      text: 'sent $name x1 to One ($coins coins)',
      isGift: true,
      recipientUid: 'u1',
      recipientName: 'One',
      giftName: name,
      giftQuantity: 1,
      createdAt: DateTime.now(),
    );
    state.rememberSessionSeatGifts([giftLine('g1', 'Lion', 600)]);
    expect(state.seatGiftTotalFor('u1', 'One'), 600);
    expect(AppState.formatGiftAmount(600), '600');
    // Centre popup shows the gift that was sent, sender, amount.
    expect(state.giftPopupMessage?.giftName, 'Lion');
    expect(state.giftPopupMessage?.sender, 'Haroon');
    expect(AppState.giftCoinsOf(state.giftPopupMessage!), 600);

    state.rememberSessionSeatGifts([giftLine('g2', 'Kiss U', 1000)]);
    expect(state.seatGiftTotalFor('u1', 'One'), 1600);
    expect(AppState.formatGiftAmount(1600), '1.6k');
    expect(AppState.formatGiftAmount(1000), '1k');
    expect(state.giftPopupMessage?.giftName, 'Kiss U');

    // Stream replay of the same lines never adds twice.
    state.rememberSessionSeatGifts([
      giftLine('g1', 'Lion', 600),
      giftLine('g2', 'Kiss U', 1000),
    ]);
    expect(state.seatGiftTotalFor('u1', 'One'), 1600);

    // Re-entry starts again from zero.
    state.clearSeatSendingSession();
    expect(state.seatGiftTotalFor('u1', 'One'), 0);
    expect(state.giftPopupMessage, isNull);
  });

  test('own gift total is instant, then confirmed without doubling', () {
    final state = AppState();
    final lion = EconomyCatalog.gifts.firstWhere((g) => g.name == 'Lion');
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: lion,
      quantity: 1,
      token: 'send-1',
    );
    expect(state.seatGiftTotalFor('u1', 'One'), 600);
    expect(state.giftPopupMessage?.giftName, 'Lion');
    // Multi-send pre-show repeats with the same token: still 600.
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: lion,
      quantity: 1,
      token: 'send-1',
    );
    expect(state.seatGiftTotalFor('u1', 'One'), 600);
    // Confirmed chat line lands: total stays 600, not 1200.
    state.rememberSessionSeatGifts([
      ChatMessage(
        id: 'confirmed1',
        sender: 'Me',
        text: 'sent Lion x1 to One (600 coins)',
        isGift: true,
        isMe: true,
        recipientUid: 'u1',
        recipientName: 'One',
        giftName: 'Lion',
        giftQuantity: 1,
        createdAt: DateTime.now(),
      ),
    ]);
    expect(state.seatGiftTotalFor('u1', 'One'), 600);
  });

  test('centre popup shows only gift art, no card/chip/background', () {
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(screen, contains('_GiftCentrePopup'));
    expect(screen, contains('GiftArt(gift: item, size: 190)'));
    // No centre card, gift-name heading or coin chip behind gift.
    final popup = screen.substring(screen.indexOf('class _GiftCentrePopup'));
    final popupBody = popup.substring(
      0,
      popup.indexOf('class _GlobalGiftMarquee'),
    );
    expect(popupBody, isNot(contains('BoxDecoration')));
    expect(popupBody, isNot(contains('RadialGradient')));
    expect(popupBody, isNot(contains('BorderRadius.circular(999)')));
    expect(screen, contains('sent to'));
    expect(screen, contains('coins'));
    // Top WIN banner slides in, holds, slides away, collapses.
    expect(screen, contains('_SlidingGiftBanner'));
    expect(screen, contains('Duration(milliseconds: 3400)'));
    expect(screen, contains('FractionalTranslation'));
    // Chat gift line shows the real gift art inline with name.
    expect(screen, contains('_giftChatLine'));
    expect(screen, contains('GiftArt(gift: item, size: 34)'));
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('giftPopupMessage'));
    expect(state, contains('Duration(milliseconds: 2600)'));
  });

  test('fresh send tap adds again, same token never doubles', () {
    final state = AppState();
    final lion = EconomyCatalog.gifts.firstWhere((g) => g.name == 'Lion');
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: lion,
      quantity: 1,
      token: 'send-a',
    );
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: lion,
      quantity: 1,
      token: 'send-a',
    );
    expect(state.seatGiftTotalFor('u1', 'One'), 600);
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: lion,
      quantity: 1,
      token: 'send-b',
    );
    expect(state.seatGiftTotalFor('u1', 'One'), 1200);
  });

  test('failed background gift rolls back chat, total and popup', () {
    final state = AppState();
    final lion = EconomyCatalog.gifts.firstWhere((g) => g.name == 'Lion');
    state.showSeatSendingNow(
      [(uid: 'u1', name: 'One')],
      gift: lion,
      quantity: 1,
      token: 'key1',
    );
    final line = ChatMessage(
      id: 'key1',
      sender: 'Me',
      text: 'sent Lion x1 to One (600 coins)',
      isGift: true,
      isMe: true,
      recipientUid: 'u1',
      recipientName: 'One',
      giftName: 'Lion',
      giftQuantity: 1,
      createdAt: DateTime.now(),
    );
    state.rememberSessionSeatGifts([line], showPopup: false);
    state.roomChat = [line];
    expect(state.seatGiftTotalFor('u1', 'One'), 600);
    expect(state.latestGiftMessage?.id, 'key1');
    state.rollbackOptimisticGift(key: 'key1', recipientUid: 'u1', amount: 600);
    expect(state.seatGiftTotalFor('u1', 'One'), 0);
    expect(state.latestGiftMessage, isNull);
    expect(state.giftPopupMessage, isNull);
    expect(state.recentGiftFor('u1', 'One'), isNull);
  });
}
