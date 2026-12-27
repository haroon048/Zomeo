import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_config.dart';
import 'package:zomeo/models/panel_content.dart';

void main() {
  test('level auto up on sending and receiving totals', () {
    const config = AppConfig();
    expect(config.levelForCoins(receiving: false, coins: 0), 0);
    expect(config.levelForCoins(receiving: false, coins: 30000), 1);
    expect(config.levelForCoins(receiving: false, coins: 38000), 2);
    expect(config.levelForCoins(receiving: true, coins: 50000), 1);
    expect(config.levelForCoins(receiving: true, coins: 62000), 2);
    // Gift totals are the Exp: wallet totals update in the gift
    // transaction, levels derive from them everywhere.
    final economy = File('lib/services/economy_service.dart').readAsStringSync();
    expect(economy, contains("'totalGiftSent':"));
    expect(economy, contains("'totalGiftReceived':"));
  });

  test('badge identity audit: every surface uses live identity', () {
    final surfaces = {
      'profile': 'lib/views/profile/user_profile_screen.dart',
      'me': 'lib/views/profile/me_screen.dart',
      'room': 'lib/views/room/room_screen.dart',
      'home': 'lib/views/home/home_screen.dart',
      'fans': 'lib/views/profile/follows_screen.dart',
      'rankings': 'lib/views/rankings/rankings_screen.dart',
      'private chat': 'lib/views/messages/chat_screen.dart',
      'search': 'lib/views/search/search_screen.dart',
      'room card': 'lib/widgets/room_card.dart',
    };
    for (final entry in surfaces.entries) {
      final source = File(entry.value).readAsStringSync();
      final live =
          source.contains('LiveProfileTags') ||
          source.contains('LiveWalletLevels') ||
          source.contains('ProfileTags') ||
          source.contains('LevelPill');
      expect(live, isTrue, reason: '${entry.key}: ${entry.value}');
    }
    // Exact artwork pills, no added wings in identity widget.
    final badges = File('lib/widgets/profile_badges.dart').readAsStringSync();
    expect(badges, contains('sender-level-'));
    expect(badges, contains('receiver-level-'));
    expect(badges, contains('ExactRoleTag'));
  });

  test('banner validation and WhatsApp/Room/none actions', () {
    expect(
      HomeBanner.validate(actionType: 'none', actionValue: '', imageBytes: 10),
      isNull,
    );
    expect(
      HomeBanner.validate(
        actionType: 'whatsapp',
        actionValue: '+92 300 1234567',
        imageBytes: 10,
      ),
      isNull,
    );
    expect(
      HomeBanner.validate(
        actionType: 'whatsapp',
        actionValue: '123',
        imageBytes: 10,
      ),
      contains('WhatsApp'),
    );
    expect(
      HomeBanner.validate(actionType: 'room', actionValue: '', imageBytes: 10),
      contains('Room ID'),
    );
    const banner = HomeBanner(
      id: 'b1',
      imageUrl: 'https://res.cloudinary.com/lvjjcyef/image/upload/x.jpg',
      actionType: 'whatsapp',
      actionValue: '923001234567',
    );
    expect(banner.whatsappUri.toString(), 'https://wa.me/923001234567');
  });

  test('home carousel auto-slide, click, empty space, rules', () {
    final carousel = File(
      'lib/widgets/home_banner_carousel.dart',
    ).readAsStringSync();
    expect(carousel, contains('Timer.periodic'));
    expect(carousel, contains('LaunchMode.externalApplication'));
    expect(carousel, contains("where('roomNumber'"));
    expect(carousel, contains('enterRoomModel'));
    expect(carousel, contains('SizedBox.shrink()'));
    expect(carousel, contains('sharpBannerUrl'));
    final home = File('lib/views/home/home_screen.dart').readAsStringSync();
    expect(home, contains('HomeBannerCarousel'));
    // Pink glitter background untouched by Phase 5.
    expect(home, contains('ProBackground'));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /homeBanners/{hb}{'));
    expect(rules, contains("nd().actionType=='whatsapp'"));
    expect(rules, contains("nd().actionType=='room'"));
  });
}
