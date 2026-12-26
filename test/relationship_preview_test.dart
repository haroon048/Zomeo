import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/relationship_model.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/services/relationship_service.dart';
import 'package:zomeo/widgets/relationship_banner.dart';

UserProfile profile(
  String uid,
  String name,
  String preset, {
  String equippedFrameId = '',
}) => UserProfile(
  uid: uid,
  email: '',
  nickname: name,
  gender: '',
  country: 'PK',
  level: 12,
  bio: '',
  isAnonymous: false,
  avatarPreset: preset,
  equippedFrameId: equippedFrameId,
);

void main() {
  setUpAll(() async {
    final icons = FontLoader('MaterialIcons');
    final iconFile = File(
      '${Platform.environment['HOME']}/flutter/bin/cache/artifacts/'
      'material_fonts/MaterialIcons-Regular.otf',
    );
    if (iconFile.existsSync()) {
      icons.addFont(
        Future.value(ByteData.sublistView(iconFile.readAsBytesSync())),
      );
      await icons.load();
    }
    for (final entry in {
      'Baloo2': ['Baloo2-Bold', 'Baloo2-ExtraBold'],
      'Nunito': ['Nunito-Regular', 'Nunito-Bold', 'Nunito-ExtraBold'],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        loader.addFont(rootBundle.load('assets/fonts/$name.ttf'));
      }
      await loader.load();
    }
  });
  test('relationship ids and days', () {
    expect(
      RelationshipService.relationshipId(RelationshipType.cp, 'b', 'a'),
      'cp_a_b',
    );
    expect(
      RelationshipRecord.relationshipDays(
        DateTime(2026, 12, 20, 23),
        DateTime(2026, 12, 22, 1),
      ),
      2,
    );
    expect(RelationshipRecord.relationshipDays(null, DateTime.now()), 0);
  });

  testWidgets('relationship banners preview', (tester) async {
    tester.view.physicalSize = const Size(760, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    final owner = profile(
      'owner',
      'Haroon',
      'preset-1',
      equippedFrameId: 'joker-frame',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: key,
          child: Scaffold(
            backgroundColor: const Color(0xFF1D1203),
            body: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Relationship',
                    style: TextStyle(
                      color: Color(0xFFFFE6A3),
                      fontSize: 28,
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'CP',
                    style: TextStyle(
                      color: Color(0xFFFFE6A3),
                      fontSize: 21,
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RelationshipBanner(
                    type: RelationshipType.cp,
                    active: true,
                    owner: owner,
                    partner: profile('partner', 'Farisa', 'preset-5'),
                    days: 62,
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Brother',
                    style: TextStyle(
                      color: Color(0xFFFFE6A3),
                      fontSize: 21,
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RelationshipBanner(
                    type: RelationshipType.brother,
                    owner: owner,
                    partner: profile('brother', 'Prince', 'preset-3'),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Sister',
                    style: TextStyle(
                      color: Color(0xFFFFE6A3),
                      fontSize: 21,
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  RelationshipBanner(
                    type: RelationshipType.sister,
                    owner: owner,
                    partner: profile('sister', 'Farisa', 'preset-7'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('62'), findsOneWidget);
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName)
        .toList();
    expect(assets, contains('assets/relationship/cp_profile.webp'));
    expect(assets, contains('assets/relationship/brother_panel.webp'));
    expect(assets, contains('assets/relationship/sister_panel.webp'));
    // Supplied moving emblems glow/move in the card centre.
    expect(assets, contains('assets/relationship/cp_moving.webp'));
    expect(assets, contains('assets/relationship/brother_moving.webp'));
    expect(assets, contains('assets/relationship/sister_moving.webp'));
    // Active CP card: supplied CP matching frame is set on BOTH
    // DPs, above the owner's equipped joker frame.
    expect(
      assets.where((a) => a == 'assets/frames/cp-matching-frame.webp'),
      hasLength(2),
    );
    // Brother/Sister cards keep the equipped ID frame on the DP.
    expect(assets, contains('assets/frames/joker-frame.webp'));
    // Tab cleanup: no duplicate stats/Honors/fake toggle shell.
    final tabSource = File(
      'lib/views/profile/relationship_tab.dart',
    ).readAsStringSync();
    expect(tabSource, isNot(contains('_shell')));
    expect(tabSource, isNot(contains('Honors')));
    // Mic seat: equipped frame wins over CP matching frame.
    final roomSource = File(
      'lib/views/room/room_screen.dart',
    ).readAsStringSync();
    expect(roomSource, contains('AvatarWidget.resolveFrameId'));
    final avatarSource = File(
      'lib/widgets/avatar_widget.dart',
    ).readAsStringSync();
    expect(
      avatarSource.indexOf('normalizeEquippedId(equippedFrameId)'),
      lessThan(avatarSource.indexOf("'cp-matching-frame'")),
    );
    expect(find.text('Days'), findsNWidgets(3));
    expect(find.text('Prince'), findsOneWidget);
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '../zomeo-relationship-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  });

  testWidgets('pending CP and brother do not force CP frame', (tester) async {
    final owner = profile(
      'owner',
      'Haroon',
      'preset-1',
      equippedFrameId: 'joker-frame',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                RelationshipBanner(
                  type: RelationshipType.cp,
                  owner: owner,
                  partner: profile('partner', 'Farisa', 'preset-5'),
                  pending: true,
                ),
                RelationshipBanner(
                  type: RelationshipType.brother,
                  owner: owner,
                  partner: profile('brother', 'Prince', 'preset-3'),
                ),
                RelationshipBanner(
                  type: RelationshipType.cp,
                  owner: owner,
                  partner: null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((image) => (image.image as AssetImage).assetName)
        .toList();
    expect(assets, isNot(contains('assets/frames/cp-matching-frame.webp')));
    expect(assets, contains('assets/frames/joker-frame.webp'));
    // Room seat priority + both-seated rule stay in source.
    final roomSource = File(
      'lib/views/room/room_screen.dart',
    ).readAsStringSync();
    expect(roomSource, contains('cpTogether'));
    expect(roomSource, contains('activeCpPartnerStream'));
    // Dress tab CP frame card is live from the relationship stream.
    final profileSource = File(
      'lib/views/profile/user_profile_screen.dart',
    ).readAsStringSync();
    expect(profileSource, contains("'CP frame'"));
    expect(profileSource, contains("frameId: 'cp-matching-frame'"));
  });

  testWidgets('CP card is Brother-height in every state, caption clear', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final owner = profile(
      'owner',
      'Haroon',
      'preset-1',
      equippedFrameId: 'super-admin-frame',
    );
    Widget card(Key key, RelationshipBanner banner) =>
        SizedBox(key: key, width: 320, child: banner);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                card(
                  const Key('cp-active'),
                  RelationshipBanner(
                    type: RelationshipType.cp,
                    active: true,
                    owner: owner,
                    partner: profile('partner', 'Farisa', 'preset-5'),
                    days: 62,
                  ),
                ),
                const SizedBox(height: 10),
                const Text('Send a CP request from a user profile.'),
                card(
                  const Key('cp-pending'),
                  RelationshipBanner(
                    type: RelationshipType.cp,
                    active: true,
                    owner: owner,
                    partner: profile('partner', 'Farisa', 'preset-5'),
                    pending: true,
                  ),
                ),
                card(
                  const Key('cp-empty'),
                  RelationshipBanner(
                    type: RelationshipType.cp,
                    active: true,
                    owner: owner,
                    partner: null,
                  ),
                ),
                card(
                  const Key('brother'),
                  RelationshipBanner(
                    type: RelationshipType.brother,
                    owner: owner,
                    partner: null,
                  ),
                ),
                card(
                  const Key('sister'),
                  RelationshipBanner(
                    type: RelationshipType.sister,
                    owner: owner,
                    partner: null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final brotherHeight = tester
        .getSize(find.byKey(const Key('brother')))
        .height;
    expect(brotherHeight, closeTo(320 * 264 / 560, 0.01));
    for (final key in ['cp-active', 'cp-pending', 'cp-empty', 'sister']) {
      expect(
        tester.getSize(find.byKey(Key(key))).height,
        closeTo(brotherHeight, 0.01),
        reason: '$key must use the Brother card height',
      );
    }
    final cardBottom = tester
        .getBottomLeft(find.byKey(const Key('cp-active')))
        .dy;
    final captionTop = tester
        .getTopLeft(find.text('Send a CP request from a user profile.'))
        .dy;
    expect(captionTop, greaterThanOrEqualTo(cardBottom + 10));
    expect(tester.takeException(), isNull);
  });
}
