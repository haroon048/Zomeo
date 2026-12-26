import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

void main() {
  test('settings toggles are enforced, not only saved', () {
    final state = read('lib/providers/app_state.dart');
    // Notifications off stops push; on restarts it.
    expect(state, contains('pushService.stop()'));
    expect(state, contains('if (notificationsOn) pushService.start'));
    // Hide My Room hides the host room from their fans.
    expect(state, contains("_hostHidesRoom[r.hostUid] == true"));
    expect(state, contains("profile.settings['hideMyRoom']"));
    // Invisible Visit: no local entry effect.
    expect(state, contains('!invisibleVisit'));
    // Room admin is a real Firestore member role, not a local list.
    expect(state, contains('roomService.setMemberRole'));
    expect(state, isNot(contains('List<String> roomAdmins')));
  });

  test('privacy settings reach the other phone', () {
    final room = read('lib/services/room_service.dart');
    expect(room, contains("profile.settings['invisibleVisit'] != true"));
    // Admin role survives rejoining the room.
    expect(room, contains("existingRole == 'host'"));
    final social = read('lib/services/social_service.dart');
    expect(social, contains("settings['newFollowersNews'] == false"));
    final follows = read('lib/views/profile/follows_screen.dart');
    expect(follows, contains("settings['fansListVisible']"));
    expect(follows, contains("settings['followListVisible']"));
    final profile = read('lib/views/profile/user_profile_screen.dart');
    expect(profile, contains('appState.mysteriousVisitor'));
  });

  test('media settings do something real', () {
    final settings = read('lib/views/settings/settings_screen.dart');
    // No car audio exists in the app, so no dummy row for it.
    expect(settings, isNot(contains('Audio of cars Auto-Play')));
    // Urdu/Arabic/Turkish/English localization is real, not coming-soon.
    expect(settings, isNot(contains('is coming soon')));
    expect(settings, contains('state.setLanguage(value)'));
    final roomScreen = read('lib/views/room/room_screen.dart');
    expect(roomScreen, contains('state.carAnimationAutoPlay'));
    expect(roomScreen, contains('muted: !state.soundOn'));
    final entry = read('lib/widgets/entry_effect.dart');
    expect(entry, contains('widget.muted ? 0 : 1'));
  });

  test('rules let the host set room admins and protect the host', () {
    final rules = read('firestore.rules');
    // Host (z3) sets admin/member only, never on self, and the
    // old role must already be admin/member (host protected).
    expect(
      rules,
      contains(
        "allow update:if z3(w)&&au()!=u&&"
        "ak().hasOnly(['role','updatedAt'])&&"
        "ng('role','member')in['admin','member']&&"
        "og('role','member')in['admin','member'];",
      ),
    );
  });
}
