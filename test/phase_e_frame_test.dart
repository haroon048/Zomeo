import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/models/app_user.dart';
import 'package:zomeo/models/equipped_id.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/widgets/avatar_widget.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/live_identity.dart';

AppUser user({
  String frame = '',
  String seat = '',
  int vip = 0,
  int svip = 0,
}) => AppUser(
  id: 1001,
  uid: 'u1',
  name: 'Haroon',
  level: 1,
  country: 'PK',
  bio: '',
  equippedFrameId: frame,
  equippedSeatFrameId: seat,
  vipTier: vip,
  svipTier: svip,
);

void main() {
  test('legacy equipped id/type values resolve to the catalog frame', () {
    expect(normalizeEquippedId('owner-frame'), 'owner-frame');
    expect(normalizeEquippedId('Owner_Frame'), 'owner-frame');
    expect(
      normalizeEquippedId('assets/frames/owner-frame-moving.webp'),
      'owner-frame',
    );
    expect(
      normalizeEquippedId({'type': 'frame', 'id': 'malik-sab-frame'}),
      'malik-sab-frame',
    );
    expect(normalizeEquippedId({'name': 'Malik Sab'}), 'malik-sab-frame');
    expect(normalizeEquippedId(['', 'Mrs Malik']), 'mrs-malik-frame');
    expect(normalizeEquippedId({'type': 'frame'}), '');
    expect(normalizeEquippedId(null), '');
    expect(normalizeEquippedId(''), '');

    final profile = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'equippedFrameId': {'type': 'frame', 'name': 'OFFICIAL'},
    });
    expect(profile.equippedFrameId, 'official-frame');
    // Explicit empty current field is an unequip: a legacy field
    // must not resurrect the removed frame.
    final unequipped = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'equippedFrameId': '',
      'frameId': 'owner-frame',
    });
    expect(unequipped.equippedFrameId, '');
    final legacyField = UserProfile.fromMap('u1', {
      'nickname': 'Haroon',
      'frameId': 'Owner Frame',
    });
    expect(legacyField.equippedFrameId, 'owner-frame');
  });

  test('legacy member doc types never kill the members stream', () {
    final member = RoomMember.fromMap('u1', {
      'nickname': 'Haroon',
      'level': '70',
      'seatIndex': '2',
      'online': true,
      'equippedFrameId': {'id': 'global-manager-frame', 'type': 'frame'},
      'vipTier': '8',
      'svipTier': 3,
    });
    expect(member.level, 70);
    expect(member.seatIndex, 2);
    expect(member.equippedFrameId, 'global-manager-frame');
    expect(member.vipTier, 8);
    expect(member.muted, isTrue); // missing muted keeps old default
  });

  test('frame priority: equipped > seat > CP > SVIP > VIP', () {
    expect(
      AvatarWidget.resolveFrameId(
        equippedFrameId: 'owner-frame',
        equippedSeatFrameId: 'cs-frame',
        cpTogether: true,
      ),
      'owner-frame',
    );
    expect(
      AvatarWidget.resolveFrameId(
        equippedSeatFrameId: 'cs-frame',
        cpTogether: true,
      ),
      'cs-frame',
    );
    expect(AvatarWidget.resolveFrameId(cpTogether: true), 'cp-matching-frame');
    expect(AvatarWidget.resolveFrameId(), '');
    // Unknown legacy id does not block CP/tier below it.
    expect(
      AvatarWidget.resolveFrameId(
        equippedFrameId: 'deleted-old-frame',
        cpTogether: true,
      ),
      'cp-matching-frame',
    );
    expect(
      AvatarWidget.showCpHeart(
        equippedFrameId: 'owner-frame',
        cpTogether: true,
      ),
      isTrue,
    );
    expect(
      AvatarWidget.showCpHeart(
        equippedSeatFrameId: 'cs-frame',
        cpTogether: true,
      ),
      isTrue,
    );
    expect(AvatarWidget.showCpHeart(cpTogether: true), isFalse);
    expect(AvatarWidget.showCpHeart(equippedFrameId: 'owner-frame'), isFalse);
  });

  testWidgets('equipped frame wins over SVIP/VIP, one frame only', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: AvatarWidget(
            user: user(frame: 'official-frame', vip: 8, svip: 5),
            size: 80,
            framed: true,
            profileMode: true,
          ),
        ),
      ),
    );
    await tester.pump();
    final frames = tester.widgetList<AnimatedDecorationFrame>(
      find.byType(AnimatedDecorationFrame),
    );
    expect(frames.length, 1);
    expect(frames.single.frameId, 'official-frame');
    // Moving official frame artwork is the supplied moving asset.
    expect(AnimatedDecorationFrame.isMovingFrame('official-frame'), isTrue);
    expect(
      AnimatedDecorationFrame.assetFor('official-frame'),
      'assets/frames/official-frame-moving.webp',
    );
    expect(tester.takeException(), isNull);
  });

  test('official frame is grant-only in Store, named frames keep name', () {
    final store = EconomyCatalog.storeItemsFor('Frame');
    expect(store.any((item) => item.id == 'official-frame'), isFalse);
    expect(store.any((item) => item.id == 'owner-frame'), isFalse);
    expect(EconomyCatalog.storeItemById('malik-sab-frame')?.name, 'Malik Sab');
    expect(EconomyCatalog.storeItemById('mrs-malik-frame')?.name, 'Mrs Malik');
    expect(EconomyCatalog.storeItemById('official-frame')?.name, 'OFFICIAL');
    final dress = File(
      'lib/views/profile/my_dress_screen.dart',
    ).readAsStringSync();
    expect(dress, contains('ownedStoreItems.contains(item.id)'));
    expect(dress, contains('_isEquipped(state, item)'));
  });

  test('live profile user respects unequip/removal exactly', () {
    const profile = UserProfile(
      uid: 'u1',
      email: '',
      nickname: 'Haroon',
      gender: '',
      country: 'PK',
      level: 1,
      bio: '',
      isAnonymous: false,
      equippedFrameId: '',
      vipTier: 0,
      svipTier: 0,
    );
    final live = LiveProfileAvatar.userForProfile(
      profile,
      user(frame: 'owner-frame', vip: 8, svip: 5),
    );
    expect(live.equippedFrameId, '');
    expect(live.vipTier, 0);
    expect(live.svipTier, 0);
  });

  test('every frame surface follows the live profile', () {
    String read(String path) => File(path).readAsStringSync();
    for (final path in [
      'lib/views/rankings/rankings_screen.dart',
      'lib/views/rankings/family_ranking_screen.dart',
      'lib/views/family/family_screen.dart',
      'lib/views/settings/blocked_screen.dart',
      'lib/views/moments/moments_screen.dart',
      'lib/views/messages/messages_screen.dart',
      'lib/views/messages/chat_screen.dart',
      'lib/views/room/gift_sheet.dart',
      'lib/widgets/ranking_card.dart',
    ]) {
      expect(read(path), contains('LiveProfileAvatar'), reason: path);
    }
    final room = read('lib/views/room/room_screen.dart');
    expect(room, contains('AvatarWidget.resolveFrameId'));
    expect(room, contains('liveUser.equippedFrameId'));
    expect(
      room,
      isNot(contains('user.vipTier > 0\n                  ? user.vipTier')),
    );
    final chat = read('lib/views/messages/chat_screen.dart');
    expect(chat, isNot(contains('showTierFrame: false')));
    expect(chat, contains('equippedFrameId: _profile.equippedFrameId'));
  });
}
