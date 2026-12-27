import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Phase C issue 8 regression guards: legacy identity/type shapes
// must not permission-deny a gift, and whole-room/combo sends must
// fail honestly before any partial send.
void main() {
  final economy = File(
    'lib/services/economy_service.dart',
  ).readAsStringSync();
  final state = File('lib/providers/app_state.dart').readAsStringSync();
  final rules = File('firestore.rules').readAsStringSync();

  test('fresh recipient wallet clips legacy identity to rules caps', () {
    expect(economy, contains("'nickname': clip(profile.nickname, 80)"));
    expect(economy, contains("'country': clip(profile.country, 40)"));
    expect(economy, contains("'level': profile.level.clamp(0, 100)"));
  });

  test('commission chain uid caps match client and rules', () {
    expect(economy, contains('value.length <= 128'));
    expect(economy, contains('settingsOwnerUid.length <= 128'));
    expect(rules, contains('a.size()>=5&&a.size()<=128'));
    expect(rules, contains("get('hierarchyParentUid','').size()<=128"));
  });

  test('gift chat line clips long legacy nickname under 500', () {
    expect(economy, contains('recipientDisplayName.substring(0, 120)'));
  });

  test('rules tolerate legacy nickname/hostAgencyId/room total types', () {
    expect(rules, contains("nd().senderName==z20(z113(au()),'nickname')"));
    expect(
      rules,
      contains("nd().recipientName==z20(z113(nd().recipientUid),'nickname')"),
    );
    expect(rules, contains("get('hostAgencyId','')is string"));
    expect(rules, contains("z22(od(),'giftCoinsTotal',0)"));
  });

  test('whole-room gift checks balance for everyone before sending', () {
    final whole = state.substring(
      state.indexOf('Future<int> sendGiftToWholeRoom'),
      state.indexOf('void claimTreasureBox'),
    );
    expect(whole, contains('wholeTotal > availableGiftCoins'));
    expect(
      whole.indexOf('wholeTotal > availableGiftCoins'),
      lessThan(whole.indexOf('await sendGiftTo(')),
    );
  });

  test('combo tap stops honestly while quota blocked', () {
    final tap = state.substring(
      state.indexOf('String? tapGiftCombo()'),
      state.indexOf('// After a resource-exhausted gift failure'),
    );
    expect(tap, contains('_giftQuotaBlockedUntil'));
    expect(tap, contains('service limit'));
    expect(tap, isNot(contains('resource-exhausted')));
  });

  test('normal gift sender never reads commission wallets', () {
    // Increment-only commission credit (Phase B chain): reading
    // another role wallet would permission-deny a normal sender.
    expect(economy, contains('FieldValue.increment(amount)'));
    expect(
      economy,
      isNot(contains("transaction.get(\n            firestore.collection('commissionWallets')")),
    );
  });
}
