import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/app_user.dart';
import 'package:zomeo/widgets/avatar_widget.dart';
import 'package:zomeo/widgets/decoration_frame.dart';

AppUser _user({
  String equipped = '',
  String seat = '',
  int vip = 0,
  int svip = 0,
}) => AppUser(
  id: 1,
  uid: 'u1',
  name: 'Haroon',
  level: 1,
  country: 'PK',
  bio: '',
  equippedFrameId: equipped,
  equippedSeatFrameId: seat,
  vipTier: vip,
  svipTier: svip,
);

Future<String?> _shownFrame(
  WidgetTester tester,
  AppUser user, {
  String? frameId,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: AvatarWidget(
          user: user,
          size: 64,
          framed: true,
          frameId: frameId,
        ),
      ),
    ),
  );
  final frames = tester.widgetList<AnimatedDecorationFrame>(
    find.byType(AnimatedDecorationFrame),
  );
  return frames.isEmpty ? null : frames.first.frameId;
}

void main() {
  testWidgets('seat frame shows when no equipped frame, on every surface', (
    tester,
  ) async {
    expect(
      await _shownFrame(tester, _user(seat: 'admin-frame', vip: 8, svip: 5)),
      'admin-frame',
    );
  });

  testWidgets('equipped frame wins over seat, SVIP and VIP', (tester) async {
    expect(
      await _shownFrame(
        tester,
        _user(equipped: 'owner-frame', seat: 'admin-frame', vip: 8, svip: 5),
      ),
      'owner-frame',
    );
  });

  testWidgets('legacy equipped type and unknown override resolve', (
    tester,
  ) async {
    expect(
      await _shownFrame(
        tester,
        _user(equipped: 'assets/frames/Malik_Sab.webp'),
      ),
      'malik-sab-frame',
    );
    // Empty/unknown override never blocks the equipped frame.
    expect(
      await _shownFrame(tester, _user(equipped: 'bd-frame'), frameId: ''),
      'bd-frame',
    );
    expect(
      await _shownFrame(
        tester,
        _user(seat: 'agency-frame'),
        frameId: 'not-a-frame',
      ),
      'agency-frame',
    );
    // A valid explicit override (CP card) still wins.
    expect(
      await _shownFrame(
        tester,
        _user(equipped: 'owner-frame'),
        frameId: 'cp-matching-frame',
      ),
      'cp-matching-frame',
    );
  });

  test('seat frame is passed through and Dress can unequip official', () {
    for (final path in [
      'lib/views/home/home_screen.dart',
      'lib/views/search/search_screen.dart',
      'lib/views/profile/follows_screen.dart',
      'lib/views/profile/user_profile_screen.dart',
      'lib/views/agency/agency_screen.dart',
      'lib/widgets/relationship_banner.dart',
      'lib/views/room/gift_sheet.dart',
      'lib/views/room/room_information_screen.dart',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('equippedSeatFrameId:'),
        reason: path,
      );
    }
    final dress = File(
      'lib/views/profile/my_dress_screen.dart',
    ).readAsStringSync();
    expect(dress, contains('if (!owned && !using)'));
  });
}
