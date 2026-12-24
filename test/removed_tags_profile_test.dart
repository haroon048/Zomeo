import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/widgets/profile_badges.dart';

UserProfile _profile({
  List<String> tags = const [],
  String agencyId = '',
  String bdId = '',
  String hostAgencyId = '',
  int vipTier = 0,
  int svipTier = 0,
  String equippedFrameId = '',
}) => UserProfile(
  uid: 'u1',
  email: '',
  nickname: 'Haroon',
  gender: 'male',
  country: 'PK',
  level: 9,
  bio: '',
  isAnonymous: false,
  zomeoId: '22153976',
  tags: tags,
  agencyId: agencyId,
  bdId: bdId,
  hostAgencyId: hostAgencyId,
  vipTier: vipTier,
  svipTier: svipTier,
  equippedFrameId: equippedFrameId,
);

void main() {
  test('live profile wins over a stale snapshot after tag removal', () {
    final stale = _profile(
      tags: const ['Admin', 'Agency', 'BD', 'Host'],
      agencyId: 'A1',
      bdId: 'B1',
      hostAgencyId: 'owner1',
      vipTier: 8,
      svipTier: 5,
      equippedFrameId: 'admin-frame',
    );
    final live = _profile(tags: const ['Admin']);
    final merged = UserProfileScreen.mergeProfiles(stale, live);
    expect(merged.tags, ['Admin']);
    expect(merged.agencyId, isEmpty);
    expect(merged.bdId, isEmpty);
    expect(merged.hostAgencyId, isEmpty);
    expect(merged.vipTier, 0);
    expect(merged.svipTier, 0);
    expect(merged.equippedFrameId, isEmpty);
    expect(merged.zomeoId, '22153976');
  });

  testWidgets('leftover codes do not re-create removed role tags', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ProfileTags(
            level: 0,
            tags: ['Admin'],
            agencyId: 'A1',
            bdId: 'B1',
            hostAgencyId: 'owner1',
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Admin'), findsOneWidget);
    expect(find.bySemanticsLabel('Agency'), findsNothing);
    expect(find.bySemanticsLabel('BD'), findsNothing);
    expect(find.bySemanticsLabel('Host'), findsNothing);
  });

  test('every removal path clears the tag and its backing field', () {
    final manager = File(
      'lib/services/manager_service.dart',
    ).readAsStringSync();
    expect(manager, contains("removedTags.contains('agency') ? ''"));
    expect(manager, contains("removedTags.contains('bd') ? ''"));
    expect(manager, contains("removedTags.contains('host')"));
    expect(manager, contains("'globalmanager': 'Global Manager'"));
    expect(manager, contains("'agency': 'Agency'"));
    final agency = File('lib/services/agency_service.dart').readAsStringSync();
    expect(
      "'host'".allMatches(agency).length,
      greaterThanOrEqualTo(2),
      reason: 'remove host and disband both drop the Host tag',
    );
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room, isNot(contains('...m.senderTags,\n      ...(member?.tags')));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains(".hasOnly(['Host'])"));
  });
}
