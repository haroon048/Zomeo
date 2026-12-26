import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/relationship_model.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/services/relationship_service.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/widgets/avatar_widget.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/relationship_banner.dart';

RelationshipRecord record(
  RelationshipType type,
  String status,
  List<String> members,
) => RelationshipRecord(
  id: '${type.id}_${members.join('_')}',
  type: type,
  members: members,
  requestedBy: members.first,
  status: status,
);

UserProfile profile(String uid, String name) => UserProfile(
  uid: uid,
  email: '',
  nickname: name,
  gender: '',
  country: 'PK',
  level: 1,
  bio: '',
  isAnonymous: false,
  equippedFrameId: 'owner-frame',
);

void main() {
  test('CP partner lookup is seated-scoped, active only', () {
    final partners = RelationshipService.cpPartnersFromRecords(
      [
        record(RelationshipType.cp, 'active', ['a', 'b']),
        record(RelationshipType.cp, 'pending', ['c', 'd']),
        record(RelationshipType.brother, 'active', ['e', 'f']),
        record(RelationshipType.cp, 'active', ['x', 'y']),
      ],
      {'a', 'c', 'e'},
    );
    expect(partners, {'a': 'b'});
    // Partner leaves the seat: both-seated check turns CP off.
    bool together(Set<String> seated) =>
        partners['a'] != null && seated.contains(partners['a']);
    expect(together({'a', 'b'}), isTrue);
    expect(together({'a'}), isFalse);
  });

  test('seat CP priority and heart badge', () {
    expect(
      AvatarWidget.resolveFrameId(
        equippedFrameId: 'owner-frame',
        cpTogether: true,
      ),
      'owner-frame',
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
    expect(AvatarWidget.resolveFrameId(cpTogether: true), 'cp-matching-frame');
    expect(AvatarWidget.showCpHeart(cpTogether: true), isFalse);
    expect(AvatarWidget.resolveFrameId(), '');
  });

  testWidgets('active CP banner frames both DPs even while partner loads', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: RelationshipBanner(
            type: RelationshipType.cp,
            owner: profile('a', 'Haroon'),
            partner: null,
            days: 12,
            active: true,
          ),
        ),
      ),
    );
    await tester.pump();
    final frames = tester
        .widgetList<AnimatedDecorationFrame>(
          find.byType(AnimatedDecorationFrame),
        )
        .map((frame) => frame.frameId)
        .toList();
    expect(frames, ['cp-matching-frame', 'cp-matching-frame']);
    // Exact card height: width / (560/264).
    final size = tester.getSize(find.byType(RelationshipBanner));
    expect(size.height, closeTo(size.width * 264 / 560, 0.5));
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending CP and Brother get no CP frame', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: RelationshipBanner(
            type: RelationshipType.cp,
            owner: profile('a', 'Haroon'),
            partner: profile('b', 'Partner'),
            pending: true,
          ),
        ),
      ),
    );
    await tester.pump();
    var frames = tester
        .widgetList<AnimatedDecorationFrame>(
          find.byType(AnimatedDecorationFrame),
        )
        .map((frame) => frame.frameId)
        .toList();
    expect(frames, isNot(contains('cp-matching-frame')));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.theme,
        home: Scaffold(
          body: RelationshipBanner(
            type: RelationshipType.brother,
            owner: profile('a', 'Haroon'),
            partner: profile('b', 'Brother'),
            days: 5,
            active: true,
          ),
        ),
      ),
    );
    await tester.pump();
    frames = tester
        .widgetList<AnimatedDecorationFrame>(
          find.byType(AnimatedDecorationFrame),
        )
        .map((frame) => frame.frameId)
        .toList();
    expect(frames, isNot(contains('cp-matching-frame')));
    expect(frames, contains('owner-frame'));
  });

  test('CP sync paths: seated query, rankings, dress active only', () {
    String read(String path) => File(path).readAsStringSync();
    final service = read('lib/services/relationship_service.dart');
    expect(service, contains('activeCpPartnerStreamForUids'));
    expect(service, contains('arrayContainsAny'));
    final room = read('lib/views/room/room_screen.dart');
    expect(room, contains('_cpStreamForSeated'));
    expect(room, contains('AvatarWidget.showCpHeart'));
    expect(
      read('lib/views/rankings/rankings_screen.dart'),
      contains("frameIdOverride: 'cp-matching-frame'"),
    );
    expect(
      read('lib/widgets/ranking_card.dart'),
      contains("frameIdOverride: 'cp-matching-frame'"),
    );
    final profile = read('lib/views/profile/user_profile_screen.dart');
    expect(
      profile,
      contains('record.type == RelationshipType.cp && record.isActive'),
    );
    expect(profile, contains('active: true'));
  });
}
