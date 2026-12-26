import 'dart:io';

import 'package:flutter/material.dart';
import 'package:zomeo/services/manager_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/widgets/profile_badges.dart';
import 'package:zomeo/widgets/vip_decor.dart';

void main() {
  testWidgets('profile shows all tags', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileTags(
            level: 18,
            charm: 29,
            svipTier: 5,
            familyName: 'Sweet Family',
            tags: ['Owner', 'BD', 'Agent', 'Admin', 'CS', 'Host', 'Agency'],
            agencyId: 'A1',
            bdId: 'B1',
            hostAgencyId: 'H1',
          ),
        ),
      ),
    );
    for (final t in ['Agent', 'Sweet Family']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    // Exact supplied artwork tags render as images, not text pills.
    for (final t in ['BD', 'Admin', 'Host', 'Agency', 'CS', 'Owner']) {
      expect(find.bySemanticsLabel(t), findsOneWidget, reason: t);
    }
    expect(find.bySemanticsLabel('Sender level 18'), findsOneWidget);
    expect(find.bySemanticsLabel('Receiver level 29'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Sending milestone LV10 badge'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Receiving milestone LV20 badge'),
      findsOneWidget,
    );
    expect(find.byType(SvipBadge), findsOneWidget);
  });

  testWidgets('milestone badges are cumulative on both sides', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 360, child: ProfileTags(level: 35, charm: 30)),
        ),
      ),
    );
    for (final side in ['Sending', 'Receiving']) {
      for (final lv in [10, 20, 30]) {
        expect(
          find.bySemanticsLabel('$side milestone LV$lv badge'),
          findsOneWidget,
          reason: '$side LV$lv stays on the profile',
        );
      }
      expect(
        find.bySemanticsLabel('$side milestone LV40 badge'),
        findsNothing,
        reason: '$side LV40 is not earned yet',
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('global manager tag shows exact artwork', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileTags(level: 1, tags: ['Global Manager', 'Host']),
        ),
      ),
    );
    expect(find.byType(GlobalManagerTag), findsOneWidget);
    expect(find.bySemanticsLabel('Host'), findsOneWidget);
  });

  testWidgets('all panel tags show together and wrap', (tester) async {
    const tags = [
      'Owner',
      'Global Manager',
      'Admin',
      'Super Admin',
      'Host',
      'Co-Host',
      'Agency',
      'BD',
      'CS',
      'CS Leader',
      'CS Host',
      'Manager',
    ];
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(width: 320, child: ProfileTags(level: 10, tags: tags)),
        ),
      ),
    );
    expect(find.byType(GlobalManagerTag), findsOneWidget);
    for (final tag in [
      'Owner',
      'Admin',
      'Super Admin',
      'Host',
      'Agency',
      'BD',
      'Manager',
      'CS',
      'CS Leader',
      'CS Host',
      'Co-Host',
    ]) {
      expect(find.bySemanticsLabel(tag), findsOneWidget, reason: tag);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('compact chat tags are one small uniform height', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 260,
            child: ProfileTags(
              level: 9,
              vipTier: 8,
              compact: true,
              alignment: WrapAlignment.start,
              tags: [
                'Super Admin',
                'Global Manager',
                'Admin',
                'CS Leader',
                'CS',
                'BD',
                'Agency',
                'Host',
                'Co-Host',
                'Manager',
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    for (final tag in ['Super Admin', 'Admin', 'Host', 'Manager']) {
      expect(
        tester.getSize(find.bySemanticsLabel(tag)).height,
        16,
        reason: tag,
      );
    }
    expect(tester.getSize(find.byType(GlobalManagerTag)).height, 16);
  });

  test('chat card has one frame, no golden wings chip', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    final start = room.indexOf('Widget _chatCard');
    final end = room.indexOf('void _emojiSheet', start);
    final card = room.substring(start, end);
    expect(card, isNot(contains('GoldenIdBadge')));
    expect(card, contains('compact: true'));
    expect(card, contains('framed: true'));
  });

  test('no tag limit in panel, services or rules', () {
    expect(
      ManagerService.cleanTags([
        'Global Manager',
        'Admin',
        'Super Admin',
        'Host',
        'Agency',
        'BD',
        'CS',
        'admin',
        ' ',
      ]),
      ['Global Manager', 'Admin', 'Super Admin', 'Host', 'Agency', 'BD', 'CS'],
    );
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains("'CS Host'"));
    expect(panel, contains("'Owner'"));
    expect(panel, isNot(contains('Up to 3')));
    expect(panel, isNot(contains('_tags.length < 3')));
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, isNot(contains('take(3)')));
    expect(manager, isNot(contains('at most 3 tags')));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, isNot(contains("get('tags',[]).size() <= 3")));
  });

  test('exact role tag assets exist and are premium size', () {
    for (final asset in ExactRoleTag.assets.values.toSet()) {
      // WebP q90 keeps the same dimensions at a fraction of the PNG size.
      expect(File(asset).lengthSync(), greaterThan(50000), reason: asset);
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/tags/'));
  });

  test('coin seller and official live voice tags in panel', () {
    expect(
      ExactRoleTag.assets['coin seller'],
      'assets/tags/coin-seller-tag.webp',
    );
    expect(
      ExactRoleTag.assets['official live voice'],
      'assets/tags/official-live-voice-tag.webp',
    );
    expect(ExactRoleTag.assets['assistant'], 'assets/tags/assistant-tag.webp');
    final panel = File(
      'lib/views/admin/manager_panel_screen.dart',
    ).readAsStringSync();
    expect(panel, contains("'Coin Seller'"));
    expect(panel, contains("'Official Live Voice'"));
    expect(panel, contains("'Assistant'"));
  });

  test('coin seller and assistant frames are panel grant only', () {
    final storeFrames = EconomyCatalog.storeItemsFor('Frame').map((e) => e.id);
    expect(storeFrames, isNot(contains('coin-seller-frame')));
    expect(storeFrames, isNot(contains('assistant-frame')));
    expect(
      EconomyCatalog.storeItemById('coin-seller-frame')?.name,
      'COIN SELLER',
    );
    expect(File('assets/frames/coin-seller-frame.webp').existsSync(), isTrue);
    expect(File('assets/frames/assistant-frame.webp').existsSync(), isTrue);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'coin-seller-frame':0"));
    expect(rules, contains("'coin-seller-frame':'COIN SELLER'"));
  });

  testWidgets('receiver level exact artwork mapping and fallback', (
    tester,
  ) async {
    expect(CharmPill.assetFor(1), 'assets/tags/receiver-level-1.webp');
    expect(CharmPill.assetFor(9), 'assets/tags/receiver-level-9.webp');
    expect(CharmPill.assetFor(10), 'assets/tags/receiver-level-10.webp');
    expect(CharmPill.assetFor(35), 'assets/tags/receiver-level-35.webp');
    expect(CharmPill.assetFor(39), 'assets/tags/receiver-level-39.webp');
    expect(CharmPill.assetFor(45), 'assets/tags/receiver-level-45.webp');
    expect(CharmPill.assetFor(47), 'assets/tags/receiver-level-47.webp');
    expect(CharmPill.assetFor(70), 'assets/tags/receiver-level-70.webp');
    // Not supplied: never show a wrong-number exact tag.
    for (final missing in [0, 36, 37, 38, 46, 71]) {
      expect(CharmPill.assetFor(missing), isNull, reason: '$missing');
    }
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              LevelPill(level: 29),
              CharmPill(value: 29),
              CharmPill(value: 36),
            ],
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Sender level 29'), findsOneWidget);
    expect(find.bySemanticsLabel('Receiver level 29'), findsOneWidget);
    expect(find.bySemanticsLabel('Receiver level 36'), findsOneWidget);
    expect(find.text('36'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('sender LV exact artwork mapping and missing levels', () {
    for (final lv in [1, 13, 15, 25, 31, 33, 55, 57, 64, 70]) {
      expect(LevelPill.assetFor(lv), 'assets/tags/sender-level-$lv.webp');
      expect(File('assets/tags/sender-level-$lv.webp').existsSync(), isTrue);
    }
    // Not supplied: never show a wrong-number exact tag.
    for (final missing in [0, 14, 32, 56, 71]) {
      expect(LevelPill.assetFor(missing), isNull, reason: '$missing');
    }
    for (var lv = 1; lv <= 9; lv++) {
      expect(File('assets/tags/receiver-level-$lv.webp').existsSync(), isTrue);
    }
  });

  test('official role frames are panel grant only', () {
    final storeFrames = EconomyCatalog.storeItemsFor('Frame').map((e) => e.id);
    final rules = File('firestore.rules').readAsStringSync();
    for (final id in [
      'super-admin-frame',
      'host-frame',
      'admin-frame',
      'agency-frame',
      'bd-frame',
    ]) {
      expect(storeFrames, isNot(contains(id)), reason: id);
      expect(EconomyCatalog.storeItemById(id), isNotNull, reason: id);
      expect(File('assets/frames/$id.webp').existsSync(), isTrue, reason: id);
      expect(rules, contains("'$id':0"), reason: id);
    }
  });

  testWidgets('premium medal and family use exact artwork', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              PremiumHonorsBadge(size: 68, icon: Icons.star),
              PremiumHonorsBadge(size: 68, locked: true, icon: Icons.star),
              FamilyPill(name: 'Sweet Family'),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(PremiumHonorsBadge), findsNWidgets(2));
    expect(find.byType(Image), findsNWidgets(3));
    expect(find.text('Sweet Family'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('sweet family tag exact emblem animated places', (tester) async {
    expect(File(FamilyPill.sweetFamilyAsset).existsSync(), isTrue);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              ProfileTags(level: 10, familyName: 'Sweet Family'),
              FamilyPill(name: 'Sweet Family', compact: true),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(FamilyPill), findsNWidgets(2));
    expect(find.text('Sweet Family'), findsNWidgets(2));
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    final chatStart = room.indexOf('Widget _chatCard');
    final chatCard = room.substring(
      chatStart,
      room.indexOf('void _emojiSheet', chatStart),
    );
    expect(chatCard, contains("familyName:"));
    expect(chatCard, contains("'Sweet Family'"));
    final privateChat = File(
      'lib/views/messages/chat_screen.dart',
    ).readAsStringSync();
    // Private chat header shows the family as subtitle text
    // from the live profile familyId (no pill in the AppBar).
    expect(privateChat, contains("_profile.familyId == 'sweet-family'"));
    expect(privateChat, contains("? 'Sweet Family'"));
    for (final path in [
      'lib/views/profile/me_screen.dart',
      'lib/views/profile/user_profile_screen.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains("'Sweet Family'"),
        reason: path,
      );
    }
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'familyId'"));
    expect(rules, contains("z113(u).get('familyId','')"));
  });
}
