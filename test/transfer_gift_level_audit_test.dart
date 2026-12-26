import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('transfer mirrors stored identity and clips notification', () {
    final service = File(
      'lib/services/coin_seller_service.dart',
    ).readAsStringSync();
    // Sale receipt identity comes from the stored users docs, not
    // the stale/defaulted in-memory profiles rules compare against.
    expect(service, contains("transaction.get(sellerRef)"));
    expect(service, contains("transaction.get(buyerRef)"));
    expect(service, contains("'sellerName': _clip(sellerName, 80)"));
    expect(service, contains("'buyerZomeoId': _clip(buyerZomeoId, 20)"));
    expect(service, contains("'nickname': _clip(buyerName, 80)"));
    expect(service, contains("storedBuyerVipTier"));
    // 100-char note + names must not overflow the 180-char
    // notification body or the 140-char ledger labels.
    expect(service, contains('_clip('));
    expect(service, contains('180,'));
    expect(service, contains('140,'));
    // Full inventory set: a merged legacy doc could retain extra
    // keys and fail the rules hasOnly check for the whole sale.
    expect(service, isNot(contains('SetOptions(merge: true)')));
  });

  test('gift mirrors stored profile and never blind-casts legacy', () {
    final economy = File(
      'lib/services/economy_service.dart',
    ).readAsStringSync();
    expect(economy, contains('storedString(recipientData'));
    expect(economy, contains('List<dynamic>.from(senderData'));
    expect(economy, isNot(contains("senderData['nickname'] as String?")));
    expect(economy, isNot(contains("recipientData['nickname'] as String?")));
    expect(economy, isNot(contains("senderData['tags'] as List).whereType")));
    // Chat gift line level is the Sending level after the gift.
    expect(economy, contains('safeSenderLevel = giftConfig.levelForCoins'));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("z20(z113(au()),'nickname')"));
    expect(
      rules,
      contains("z20(z113(nd().recipientUid),'nickname')"),
    );
    expect(rules, isNot(contains('z113(au()).nickname')));
  });

  test('seat host member and profile levels share live wallet level', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room, contains('_liveSenderLevelText'));
    expect(room, isNot(contains("'Lv.\${member.level}'")));
    expect(room, isNot(contains("'\${user.level}'")));
    expect(room, isNot(contains("'\${host.level}'")));
    final profile = File(
      'lib/views/profile/user_profile_screen.dart',
    ).readAsStringSync();
    expect(profile, contains('state.effectiveTotalGiftSent'));
    expect(profile, contains('state.effectiveTotalGiftReceived'));
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('level: senderLevel,'));
  });
}
