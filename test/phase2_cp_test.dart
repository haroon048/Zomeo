import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/models/relationship_model.dart';
import 'package:zomeo/services/relationship_service.dart';
import 'package:zomeo/widgets/avatar_widget.dart';

RelationshipRecord _record(String type, String status, List<Object?> members) =>
    RelationshipRecord.fromMap('r1', {
      'type': type,
      'status': status,
      'members': members,
      'requestedBy': 'a',
    });

void main() {
  test('Brother/Sister legacy types never become CP', () {
    expect(
      _record('Brother', 'active', ['a', 'b']).type,
      RelationshipType.brother,
    );
    expect(
      _record('SISTER', 'active', ['a', 'b']).type,
      RelationshipType.sister,
    );
    expect(_record('couple', 'Active', ['a', 'b']).type, RelationshipType.cp);
    expect(_record('cp', ' Active ', ['a', 'b']).isActive, isTrue);
    expect(_record('cp', 'pending', ['a', 'b']).isActive, isFalse);
  });

  test('legacy member types do not kill the CP stream', () {
    final record = _record('cp', 'active', ['a', 42, null, 'b', '']);
    expect(record.members, ['a', 'b']);
    expect(RelationshipService.cpPartnersFromRecords([record], {'a', 'b'}), {
      'a': 'b',
      'b': 'a',
    });
  });

  test('only active CP partners map, alone or removed gives none', () {
    final active = _record('cp', 'active', ['a', 'b']);
    final brother = _record('brother', 'active', ['a', 'c']);
    final pending = _record('cp', 'pending', ['a', 'd']);
    expect(
      RelationshipService.cpPartnersFromRecords(
        [brother, pending],
        {'a', 'c', 'd'},
      ),
      isEmpty,
    );
    // Partner not seated: map may know the partner, but the seat
    // check (both seated) is what gates the frame/heart.
    expect(AvatarWidget.resolveFrameId(cpTogether: false), isEmpty);
    expect(AvatarWidget.resolveFrameId(cpTogether: true), 'cp-matching-frame');
    expect(
      AvatarWidget.showCpHeart(
        equippedFrameId: 'owner-frame',
        cpTogether: true,
      ),
      isTrue,
    );
    expect(
      AvatarWidget.showCpHeart(cpTogether: true),
      isFalse,
      reason: 'CP frame itself shows, no stacked heart badge',
    );
    expect(
      AvatarWidget.showCpHeart(
        equippedFrameId: 'owner-frame',
        cpTogether: false,
      ),
      isFalse,
    );
    // Self-pair never maps.
    expect(
      RelationshipService.cpPartnersFromRecords(
        [
          _record('cp', 'active', ['a', 'a']),
        ],
        {'a'},
      ),
      isEmpty,
    );
    expect(active.partnerFor('a'), 'b');
  });

  test('room seat, card, Dress and rankings CP wiring stays live', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    expect(room, contains('activeCpPartnerStreamForUids'));
    expect(
      room,
      contains('state.seats.any((seat) => seat?.uid == cpPartnerUid)'),
    );
    expect(room, contains('AvatarWidget.showCpHeart('));

    final banner = File(
      'lib/widgets/relationship_banner.dart',
    ).readAsStringSync();
    expect(
      banner,
      contains(
        'bool get _cpFrame => type == RelationshipType.cp && active && !pending;',
      ),
    );
    expect(banner, contains('clipBehavior: Clip.none'));

    final profile = File(
      'lib/views/profile/user_profile_screen.dart',
    ).readAsStringSync();
    expect(profile, contains("label: 'CP frame'"));
    expect(
      profile,
      contains('record.type == RelationshipType.cp && record.isActive'),
    );

    final rankings = File(
      'lib/views/rankings/rankings_screen.dart',
    ).readAsStringSync();
    expect(rankings, contains("frameIdOverride: 'cp-matching-frame'"));
    expect(rankings, contains('cpRankingStream()'));
  });
}
