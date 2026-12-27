import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/models/panel_content.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/services/panel_content_service.dart';

UserProfile profile(List<String> tags) => UserProfile(
  uid: 'u12345678901234567890',
  email: '',
  nickname: 'Test',
  gender: '',
  country: 'PK',
  level: 1,
  bio: '',
  isAnonymous: false,
  tags: tags,
);

void main() {
  test('gift validation: min 10 coins, video 10 sec / 5 MB', () {
    String? check({
      int? price = 100,
      String type = 'image',
      int bytes = 1000,
      double? seconds,
    }) => CustomGift.validate(
      name: 'Rose',
      price: price,
      category: 'Popular',
      mediaType: type,
      mediaBytes: bytes,
      videoSeconds: seconds,
    );
    expect(check(), isNull);
    expect(check(price: 9), contains('10 coins'));
    expect(check(price: 10), isNull);
    expect(check(type: 'video', seconds: 10), isNull);
    expect(check(type: 'video', seconds: 10.5), contains('10 seconds'));
    expect(check(bytes: 5 * 1024 * 1024), isNull);
    expect(check(bytes: 5 * 1024 * 1024 + 1), contains('5 MB'));
  });

  test('only Global creates, Owner/Global hide-delete, lower cannot', () {
    expect(PanelContentService.canCreate(profile(['Agency']), false), isFalse);
    expect(PanelContentService.canCreate(profile(['Owner']), false), isFalse);
    expect(
      PanelContentService.canCreate(profile(['Global Manager']), true),
      isTrue,
    );
    expect(PanelContentService.canModerate(profile(['Owner']), false), isTrue);
    expect(
      PanelContentService.canModerate(profile(['Global Manager']), true),
      isTrue,
    );
    expect(PanelContentService.canModerate(profile(['Admin']), false), isFalse);
  });

  test('custom gift model live in gift bar shape, price never overridden', () {
    const gift = CustomGift(
      id: 'cg1',
      name: 'Golden Rose',
      price: 500,
      category: 'New',
      mediaUrl: 'https://res.cloudinary.com/lvjjcyef/video/upload/x.mp4',
      mediaType: 'video',
      animation: 'sparkle',
    );
    final model = gift.toGift();
    expect(model.isCustom, isTrue);
    expect(model.isVideo, isTrue);
    expect(model.price, 500);
    const config = AppConfig(
      giftOverrides: {'cg1': GiftOverride(price: 1, enabled: false)},
    );
    expect(config.pricedGift(model).price, 500);
  });

  test('gift send/commission/history/banner/combo trace + rules', () {
    final economy = File('lib/services/economy_service.dart').readAsStringSync();
    expect(economy, contains("collection('customGifts')"));
    expect(economy, contains("'giftMediaUrl': gift.mediaUrl"));
    expect(economy, contains('amountsForSending'));
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    expect(state, contains('customGiftsStream'));
    expect(state, contains('if (gift.enabled) gift.toGift()'));
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room, contains('_CustomGiftVideo'));
    expect(room, contains('_giftForMessage'));
    expect(room, contains('state.gifts'));
    final cloudinary = File(
      'lib/services/cloudinary_service.dart',
    ).readAsStringSync();
    expect(cloudinary, contains('uploadGiftMedia'));
    expect(cloudinary, contains('shopnest_unsigned'));
    expect(cloudinary.toLowerCase(), isNot(contains('api_secret')));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /customGifts/{cg}{'));
    expect(rules, contains('allow create:if z26()'));
    expect(rules, contains('allow delete:if z38();}'));
    expect(rules, contains("z144(nd().giftId).get('enabled',false)==true"));
    expect(rules, contains('nd().price>=10'));
    final panel = File(
      'lib/views/admin/panel_content_cards.dart',
    ).readAsStringSync();
    expect(panel, contains('Gift Creation'));
    expect(panel, contains('Preview'));
    expect(panel, contains('Create Gift — Live Karein'));
  });
}
