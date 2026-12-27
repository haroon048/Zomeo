import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/models/app_notification.dart';
import 'package:zomeo/models/chat_message.dart';
import 'package:zomeo/models/family_model.dart';
import 'package:zomeo/models/group_member.dart';
import 'package:zomeo/models/moment_model.dart';
import 'package:zomeo/models/room_member.dart';
import 'package:zomeo/services/phase2_service.dart';
import 'package:zomeo/services/room_service.dart';
import 'package:zomeo/services/error_text.dart';
import 'package:zomeo/services/voice_service.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' show StatsReport;
import 'package:zomeo/data/app_catalog.dart';
import 'package:zomeo/data/economy_catalog.dart';
import 'package:zomeo/data/emoji_reactions.dart';
import 'package:zomeo/models/wallet_model.dart';
import 'package:zomeo/models/admin_user.dart';
import 'package:zomeo/models/moderation_status.dart';
import 'package:zomeo/models/withdrawal_request.dart';
import 'package:zomeo/services/push_service.dart';
import 'package:zomeo/services/cloudinary_service.dart';
import 'package:zomeo/models/app_user.dart';
import 'package:zomeo/models/host_stats.dart';
import 'package:zomeo/views/profile/edit_profile_screen.dart';
import 'package:zomeo/widgets/avatar_widget.dart';
import 'package:zomeo/widgets/decoration_frame.dart';
import 'package:zomeo/widgets/vip_decor.dart';
import 'package:zomeo/views/admin/admin_panel_screen.dart';
import 'package:zomeo/views/settings/safety_screen.dart';
import 'package:zomeo/models/room_model.dart';
import 'package:zomeo/models/user_profile.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/agency/agency_screen.dart';
import 'package:zomeo/views/auth/login_screen.dart';
import 'package:zomeo/views/auth/profile_setup_screen.dart';
import 'package:zomeo/views/community/community_screen.dart';
import 'package:zomeo/views/family/family_screen.dart';
import 'package:zomeo/views/games/game_center_screen.dart';
import 'package:zomeo/views/home/home_screen.dart';
import 'package:zomeo/views/host/host_center_screen.dart';
import 'package:zomeo/views/level/level_screen.dart';
import 'package:zomeo/views/messages/chat_screen.dart';
import 'package:zomeo/views/messages/messages_screen.dart';
import 'package:zomeo/views/messages/notifications_screen.dart';
import 'package:zomeo/views/messages/team_contacts_screen.dart';
import 'package:zomeo/views/moments/moments_screen.dart';
import 'package:zomeo/views/profile/follows_screen.dart';
import 'package:zomeo/views/profile/me_screen.dart';
import 'package:zomeo/views/profile/medal_gallery_screen.dart';
import 'package:zomeo/views/profile/my_dress_screen.dart';
import 'package:zomeo/views/profile/upload_room_theme_screen.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/views/rankings/family_ranking_screen.dart';
import 'package:zomeo/views/rankings/rankings_screen.dart';
import 'package:zomeo/views/room/exit_room_screen.dart';
import 'package:zomeo/views/room/room_screen.dart';
import 'package:zomeo/views/search/search_screen.dart';
import 'package:zomeo/views/settings/blocked_screen.dart';
import 'package:zomeo/views/settings/help_screen.dart';
import 'package:zomeo/views/settings/settings_screen.dart';
import 'package:zomeo/views/shell/app_shell.dart';
import 'package:zomeo/views/splash/splash_screen.dart';
import 'package:zomeo/views/store/store_screen.dart';
import 'package:zomeo/views/tasks/tasks_screen.dart';
import 'package:zomeo/views/vip/vip_screen.dart';
import 'package:zomeo/views/wallet/recharge_screen.dart';
import 'package:zomeo/views/wallet/transactions_screen.dart';
import 'package:zomeo/views/wallet/wallet_screen.dart';
import 'package:zomeo/views/wallet/feedback_screen.dart';
import 'package:zomeo/views/wallet/withdraw_screen.dart';

Future<void> pumpScreen(
  WidgetTester tester,
  AppState state,
  Widget child, {
  Size size = const Size(320, 640),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        theme: AppTheme.theme,
        builder: (context, appChild) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: appChild!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(() async {
    for (final entry in {
      'Baloo2': [
        'Baloo2-Medium',
        'Baloo2-SemiBold',
        'Baloo2-Bold',
        'Baloo2-ExtraBold',
      ],
      'Nunito': [
        'Nunito-Regular',
        'Nunito-SemiBold',
        'Nunito-Bold',
        'Nunito-ExtraBold',
        'Nunito-Black',
      ],
    }.entries) {
      final loader = FontLoader(entry.key);
      for (final name in entry.value) {
        final bytes = File('assets/fonts/$name.ttf').readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }
  });

  test('phase 1 room and member models parse Firestore maps', () {
    final room = RoomModel.fromMap('room1', {
      'title': 'Chai Room',
      'hostUid': 'host1',
      'hostName': 'Haroon',
      'hostCountry': 'PK',
      'hostLevel': 3,
      'category': 'Chat',
      'country': 'PK',
      'onlineCount': 2,
      'isLocked': false,
      'isVideo': true,
      'themeIndex': 1,
      'seatLocks': List<bool>.filled(12, false),
    });
    expect(room.isReal, isTrue);
    expect(room.online, 2);
    // Voice-only app: a legacy isVideo flag never turns video on.
    expect(room.isVideo, isFalse);
    final member = RoomMember.fromMap('user1', {
      'nickname': 'Ayesha',
      'country': 'PK',
      'level': 2,
      'role': 'member',
      'seatIndex': 4,
      'muted': false,
      'online': true,
    });
    expect(member.seatIndex, 4);
    expect(member.online, isTrue);
    final profile = UserProfile.fromMap('user1', {
      'nickname': 'Ayesha',
      'gender': 'Female',
      'country': 'PK',
      'level': 2,
      'bio': 'Hello',
      'isAnonymous': false,
    });
    expect(profile.needsSetup, isFalse);
  });

  test('phase 2 models and deterministic ids parse safely', () {
    final moment = MomentModel.fromMap('moment1', {
      'authorUid': 'user1',
      'authorName': 'Haroon',
      'authorCountry': 'PK',
      'authorLevel': 3,
      'text': 'Hello Zomeo',
    });
    expect(moment.authorUid, 'user1');
    final notification = AppNotification.fromMap('n1', {
      'actorUid': 'user2',
      'actorName': 'Ayesha',
      'type': 'follow',
      'title': 'New follower',
      'body': 'Ayesha started following you.',
      'relatedId': 'user2',
      'read': false,
    });
    expect(notification.read, isFalse);
    final family = FamilyModel.fromMap('sweet-family', {
      'name': 'Sweet Family',
      'ownerUid': 'user1',
      'announcement': 'Welcome',
      'backgroundIndex': 1,
      'level': 1,
    });
    expect(family.backgroundIndex, 1);
    final member = GroupMember.fromMap('user1', {
      'nickname': 'Haroon',
      'country': 'PK',
      'level': 3,
      'role': 'owner',
      'lastCheckInDate': '2026-12-10',
      'checkInCount': 2,
    });
    expect(member.checkInCount, 2);
    expect(Phase2Service.chatIdFor('b', 'a'), 'a_b');
    expect(Phase2Service.chatIdFor('a', 'b'), 'a_b');
    expect(Phase2Service.dateKey(DateTime(2026, 1, 2)), '2026-01-02');
    expect(Phase2Service.communityCatalog.length, 5);
    expect(Phase2Service.safeName('  '), 'Mini Voice Party user');
    expect(Phase2Service.safeName('a' * 50).length, 40);
    expect(
      Phase2Service.safeAvatarUrl(
        'https://res.cloudinary.com/lvjjcyef/image/upload/x.png',
      ),
      isNotEmpty,
    );
    expect(
      Phase2Service.safeAvatarUrl('https://example.com/avatar.png'),
      isEmpty,
    );
    expect(Phase2Service.clampText('abcdef', 3), 'abc');
    expect(
      friendlyErrorText('Message could not send', StateError('boom')),
      'Message could not be sent. Please try again in a moment.',
    );
  });

  test('phase 3 voice signaling ids offerer and publisher cap are stable', () {
    expect(VoiceService.pairIdFor('b-user', 'a-user'), 'a-user_b-user');
    expect(VoiceService.pairIdFor('a-user', 'b-user'), 'a-user_b-user');
    expect(VoiceService.isOfferer('a-user', 'b-user'), isTrue);
    expect(VoiceService.isOfferer('b-user', 'a-user'), isFalse);
    final members = List.generate(
      10,
      (index) => RoomMember(
        uid: 'user${index.toString().padLeft(2, '0')}',
        nickname: 'User $index',
        country: 'PK',
        level: 1,
        role: 'member',
        seatIndex: index,
        muted: false,
        online: true,
      ),
    );
    final allowed = VoiceService.allowedPublishers(members);
    expect(allowed.length, VoiceService.maxPublishers);
    expect(allowed.contains('user07'), isTrue);
    expect(allowed.contains('user08'), isFalse);
    expect(
      VoiceService.statusLabel(VoiceStatus.permissionDenied),
      'Microphone permission denied',
    );
    final mutedSeated = RoomMember(
      uid: 'muted-user',
      nickname: 'Muted',
      country: 'PK',
      level: 1,
      role: 'member',
      seatIndex: 0,
      muted: true,
      online: true,
    );
    expect(VoiceService.allowedPublishers([mutedSeated]), isEmpty);
    expect(
      VoiceService.isPublishingMember(mutedSeated, {'muted-user'}),
      isFalse,
    );
    expect(
      VoiceService.wantsPeer(localPublishing: false, remotePublishing: true),
      isTrue,
    );
    expect(
      VoiceService.wantsPeer(localPublishing: false, remotePublishing: false),
      isFalse,
    );
    // Peer identity is stable across seat/mute changes: only
    // holding a mic track matters, so peers are not torn down and
    // renegotiated (which raced offer/answer and killed voice).
    expect(
      VoiceService.signatureFor(localPublishing: true, remotePublishing: false),
      VoiceService.signatureFor(localPublishing: true, remotePublishing: true),
    );
    expect(
      VoiceService.signatureFor(localPublishing: false, remotePublishing: true),
      isNot(
        VoiceService.signatureFor(
          localPublishing: true,
          remotePublishing: true,
        ),
      ),
    );
  });

  test('pk score counts only trusted gift messages in the pk window', () {
    expect(AppState.parseGiftText('sent Rose x2 to Ayesha (20 coins)'), (
      'Ayesha',
      20,
    ));
    expect(AppState.parseGiftText('hello (20 coins)'), isNull);
    final state = AppState();
    addTearDown(state.dispose);
    final start = DateTime(2026, 12, 11, 0, 0);
    state.pkStatus = 'ended';
    state.pkAuid = 'a';
    state.pkAName = 'Ayesha';
    state.pkBuid = 'b';
    state.pkBName = 'Bilal';
    state.pkStartedAt = start;
    state.pkEndsAt = start.add(const Duration(minutes: 3));
    state.roomChat = [
      ChatMessage(
        sender: 'Fan',
        text: 'sent Rose x2 to Ayesha (20 coins)',
        isGift: true,
        createdAt: start.add(const Duration(seconds: 10)),
      ),
      ChatMessage(
        sender: 'Fan',
        text: 'sent Crown x1 to Bilal (999 coins)',
        isGift: false,
        createdAt: start.add(const Duration(seconds: 20)),
      ),
      ChatMessage(
        sender: 'Fan',
        text: 'sent Star x1 to Bilal (50 coins)',
        isGift: true,
        createdAt: start.add(const Duration(minutes: 4)),
      ),
      ChatMessage(
        sender: 'Fan',
        text: 'sent Star x1 to Bilal (50 coins)',
        isGift: true,
        createdAt: start.add(const Duration(seconds: 30)),
      ),
    ];
    expect(state.pkScoreA, 20);
    expect(state.pkScoreB, 50);
    expect(state.pkWinnerName, 'Bilal');
    expect(state.latestGiftMessage?.sender, 'Fan');
  });

  test('phase 4 economy catalog pricing and dates are stable', () {
    expect(EconomyCatalog.welcomeCoins, 100000);
    expect(EconomyCatalog.testTopUpCoins, 100000);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains('match /walletLedger/{x}{'));
    expect(
      rules,
      contains('resource==null||ou()==au()'),
    );
    expect(rules, contains('match /chats/{z}{'));
    expect(rules, contains("z.split('_')[0]==au()"));
    expect(
      rules,
      contains(
        'existsAfter(/databases/\$(v)/documents/rooms/\$(w)/members/\$(au()))',
      ),
    );
    expect(EconomyCatalog.dailyRewardCoins, 50);
    expect(EconomyCatalog.beansForGift(100000), 12250);
    expect(EconomyCatalog.beansForGift(99), 11);
    expect(EconomyCatalog.giftById('rose')?.price, 277);
    expect(EconomyCatalog.storeItemById('pagoda-girl-frame')?.price, 4999);
    expect(
      EconomyCatalog.storeItemById('pagoda-girl-frame')?.equipField,
      'equippedFrameId',
    );
    expect(
      EconomyCatalog.storeItemById('golden-suv')?.equipField,
      'equippedVehicleId',
    );
    expect(
      EconomyCatalog.pktDateKey(DateTime.utc(2026, 12, 10, 20, 30)),
      '2026-12-11',
    );
    final wallet = WalletModel.fromMap('u1', {
      'nickname': 'Haroon',
      'coins': 1150,
      'beans': 70,
      'totalGiftSent': 100,
      'totalGiftReceived': 100,
    });
    expect(wallet.coins, 1150);
    expect(wallet.beans, 70);
    final expired = InventoryItem(
      itemId: 'pagoda-girl-frame',
      expiresAt: DateTime.now().subtract(const Duration(days: 1)),
      acquiredAt: null,
    );
    expect(expired.isActive, isFalse);
  });

  test('home rooms can be entered and core state guards work', () {
    final state = AppState();
    addTearDown(state.dispose);
    final homeRoom = RoomModel(
      id: 'room1',
      title: 'Chai Room',
      hostId: 0,
      hostUid: 'host1',
      hostName: 'Haroon',
      category: 'Chat',
      online: 1,
    );
    state.liveRooms = [homeRoom];

    state.enterRoom(homeRoom.id);
    expect(state.currentRoom?.id, homeRoom.id);
    expect(state.claimLuckyBag(), isTrue);
    final coinsAfterBag = state.coins;
    expect(state.claimLuckyBag(), isFalse);
    expect(state.coins, coinsAfterBag);
    state.leaveRoom();

    final beans = state.beans;
    state.withdraw(beans + 1, 'JazzCash');
    expect(state.beans, beans);

    final followCount = state.followCount;
    state.toggleFollow(3);
    expect(state.followCount, followCount + 1);
    state.toggleFollow(3);
    expect(state.followCount, followCount);

    expect(state.ownedStoreItems, isEmpty);

    state.setPrivacyToggle('online', false);
    state.setToggle('autoplay', false);
    expect(state.showOnline, isFalse);
    expect(state.autoPlayVideo, isFalse);
  });

  testWidgets('main screens render on a small phone without overflow', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    final screens = <String, Widget>{
      'login': const LoginScreen(),
      'profile setup': const ProfileSetupScreen(),
      'home': const HomeScreen(),
      'search': const SearchScreen(),
      'rankings': const RankingsScreen(),
      'family ranking': const FamilyRankingScreen(),
      'family clan': const FamilyScreen(),
      'team contacts': const TeamContactsScreen(),
      'exit room': const ExitRoomScreen(),
      'community': const CommunityScreen(),
      'messages': const MessagesScreen(),
      'chat': const ChatScreen(
        profile: UserProfile(
          uid: 'user2',
          email: '',
          nickname: 'Ayesha',
          gender: '',
          country: 'PK',
          level: 2,
          bio: '',
          isAnonymous: false,
        ),
      ),
      'notifications': const NotificationsScreen(),
      'me': const MeScreen(),
      'follows': const FollowsScreen(),
      'medals': const MedalGalleryScreen(),
      'my dress': const MyDressScreen(),
      'room theme': const UploadRoomThemeScreen(),
      'user profile': const UserProfileScreen(userId: 1),
      'wallet': const WalletScreen(),
      'recharge': const RechargeScreen(),
      'transactions': const TransactionsScreen(),
      'withdraw': const WithdrawScreen(),
      'tasks': const TasksScreen(),
      'vip': const VipScreen(),
      'level': const LevelScreen(),
      'host center': const HostCenterScreen(),
      'agency': const AgencyScreen(),
      'settings': const SettingsScreen(),
      'blocked': const BlockedScreen(),
      'help': const HelpScreen(),
      'moments': const MomentsScreen(),
      'games': const GameCenterScreen(),
      'store': const StoreScreen(),
      'app shell': const AppShell(),
    };

    for (final entry in screens.entries) {
      await pumpScreen(tester, state, entry.value);
      expect(tester.takeException(), isNull, reason: entry.key);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('splash moves to login', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const SplashScreen());
    // No splash screen: plain background, routes straight to
    // login with no logo/name/waiting timer.
    expect(find.text('Mini Voice Party'), findsNothing);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Welcome to Mini Voice Party'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('email login validates before calling Firebase', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const LoginScreen());
    await tester.enterText(find.byType(TextField).first, 'not-an-email');
    await tester.enterText(find.byType(TextField).last, '123');
    await tester.tap(find.text('Log in').last);
    await tester.pump();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings sheets update privacy and applications', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const SettingsScreen());

    await tester.tap(find.text('Privacy Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Fans list'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(state.fansListVisible, isFalse);
    expect(state.settingsMap()['fansListVisible'], isFalse);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Apply to be agency'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Apply to be agency'));
    await tester.pumpAndSettle();
    expect(find.text('Invitation Code'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'AGENCY123');
    await tester.pump();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '03001234567');
    await tester.enterText(find.byType(TextField).at(2), 'Sweet Agency');
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to submit an application.'), findsOneWidget);
    // Let every queued AppPopup auto-dismiss timer expire
    // (static queue must not leak into the next test).
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('moments require sign in without live Firebase', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const MomentsScreen());
    expect(find.text('Sign in to see moments'), findsOneWidget);
    expect(find.text('New moment'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('messages bell opens notifications', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const MessagesScreen());
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Updates'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('store item is locked without a real wallet purchase', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const StoreScreen());
    await tester.tap(find.text('Frame'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Ice Dragon'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Ice Dragon'));
    await tester.pumpAndSettle();
    expect(find.text('Purchase'), findsOneWidget);
    await tester.tap(find.text('Purchase'));
    await tester.pumpAndSettle();
    expect(state.ownedStoreItems, isEmpty);
    // Drain the purchase-denied AppPopup timer/queue.
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('family ranking honest empty without sign in', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const FamilyRankingScreen());
    expect(find.text('Family Ranking'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('family clan requires sign in without live Firebase', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const FamilyScreen());
    expect(find.text('Sweet Family'), findsOneWidget);
    expect(find.text('Sign in to join Sweet Family.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('team contacts search and support sign in guard work', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const TeamContactsScreen());
    expect(find.text('Mini Voice Party Support'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'safety');
    await tester.pump();
    expect(find.text('Safety Team'), findsOneWidget);
    expect(find.text('Mini Voice Party Support'), findsNothing);
    await tester.tap(find.text('Message'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Please check this room',
    );
    await tester.tap(find.text('Send message'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Sign in to message support.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('exit room page recommends other rooms', (tester) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Chai Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
      RoomModel(
        id: 'room2',
        title: 'Poetry Room',
        hostId: 0,
        hostUid: 'host2',
        hostName: 'Ayesha',
        category: 'Poetry',
        online: 2,
      ),
    ];
    state.enterRoom('room1');
    state.leaveRoom();
    await pumpScreen(tester, state, const ExitRoomScreen());
    expect(find.text('Recommended for you'), findsOneWidget);
    expect(state.recommendedRooms(), isNotEmpty);
    expect(
      state.recommendedRooms().any((room) => room.id == state.lastExitedRoomId),
      isFalse,
    );
    expect(find.text('Rejoin room'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rankings include wealth charm CP and all time', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const RankingsScreen());
    expect(find.text('Wealth'), findsOneWidget);
    expect(find.text('Charm'), findsOneWidget);
    await tester.tap(find.text('CP'));
    await tester.pump();
    expect(state.rankTab, 'CP');
    expect(find.text('All time'), findsOneWidget);
    expect(state.rankPeriod, 'All time');
    expect(tester.takeException(), isNull);
  });

  testWidgets('game center has no fake game rooms', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const GameCenterScreen());
    await tester.tap(find.text('Game room'));
    await tester.pump();
    expect(find.text('No game rooms yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('community requires sign in and coupons do not mint beans', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const CommunityScreen());
    expect(find.text('Find your people'), findsOneWidget);
    expect(
      find.text('Sign in to join communities and see real member counts.'),
      findsOneWidget,
    );
    final beans = state.beans;
    expect(state.claimGoldBeanCoupon('welcome-beans', 100), isFalse);
    expect(state.beans, beans);
    expect(state.claimGoldBeanCoupon('welcome-beans', 100), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rankings do not mint weekly reward coins', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    final coins = state.coins;
    await pumpScreen(tester, state, const RankingsScreen());
    expect(find.text('All time'), findsOneWidget);
    expect(state.claimWeeklyRankingReward(), isFalse);
    expect(state.coins, coins);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room tools open a working dice sheet', (tester) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Chai Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(tester, state, const RoomScreen());
    expect(find.text('Chai Room'), findsWidgets);
    await tester.tap(find.bySemanticsLabel('Tools'));
    await tester.pumpAndSettle();
    // Exact supplied tools sheet: Games / Room / Settings
    // sections, no generic Tools title.
    expect(find.text('Games'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    await tester.tap(find.text('Dice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Roll dice'));
    await tester.pump();
    expect(find.textContaining('You rolled'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });
  test('entrance lines dedupe inside a short window', () {
    final t = DateTime(2026, 12, 15, 14, 0);
    ChatMessage entrance(String uid, int seconds) => ChatMessage(
      senderUid: uid,
      sender: 'Haroon',
      text: 'Haroon entered the room',
      isSystem: true,
      isEntrance: true,
      createdAt: t.add(Duration(seconds: seconds)),
    );
    final deduped = AppState.dedupeEntrances([
      entrance('u1', 0),
      entrance('u1', 5),
      entrance('u1', 40),
      entrance('u2', 45),
      ChatMessage(sender: 'Haroon', text: 'hi', createdAt: t),
      entrance('u1', 300),
    ]);
    expect(deduped.where((m) => m.isEntrance).length, 3);
    expect(deduped.length, 4);
  });

  test('emoji reactions expire and catalog matches rules', () {
    final t = DateTime(2026, 12, 15, 14, 0);
    expect(EmojiReactions.activeEmoji(emoji: '🔥', at: t, now: t), '🔥');
    expect(
      EmojiReactions.activeEmoji(
        emoji: '🔥',
        at: t,
        now: t.add(const Duration(seconds: 5)),
      ),
      '',
    );
    expect(EmojiReactions.isValid('not-emoji'), isFalse);
    expect(EmojiReactions.categories.length, greaterThanOrEqualTo(4));
    final rules = File('firestore.rules').readAsStringSync();
    for (final emoji in EmojiReactions.all) {
      expect(rules, contains("'$emoji'"), reason: emoji);
    }
    expect(rules, contains('function z15(a)'));
    // Join must not write reaction fields: room entry was permission-denied
    // when published rules did not yet know those member keys.
    final service = File('lib/services/room_service.dart').readAsStringSync();
    final join = service.substring(
      service.indexOf('Future<void> _joinRoom'),
      service.indexOf('Future<void> leaveRoom'),
    );
    expect(join, isNot(contains("'reactionEmoji':")));
    expect(join, isNot(contains("'reactionAt':")));
  });

  test('track lookup needs no collection-group index', () {
    final service = File('lib/services/room_service.dart').readAsStringSync();
    // collectionGroup on members failed-precondition on device: Firestore
    // needs a manually created collection-group index for it. Track must
    // stay on plain document gets + the currentRoomId pointer.
    expect(service, isNot(contains('collectionGroup')));
    expect(service, contains("'currentRoomId'"));
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("'currentRoomId'"));
  });

  test('room chat shows only from entry, re-entry starts empty', () {
    final t = DateTime(2026, 12, 15, 14, 0);
    ChatMessage msg(String text, int seconds, {bool system = false}) =>
        ChatMessage(
          senderUid: 'u1',
          sender: 'Haroon',
          text: text,
          isSystem: system,
          createdAt: t.add(Duration(seconds: seconds)),
        );
    final history = [
      msg('old hello', 0),
      msg('Haroon cleared the room chat', 10, system: true),
      msg('after clear', 20),
      msg('still here on rejoin', 30),
    ];
    // Entered at t+15: chat from before entry is not shown, even though
    // other members who stayed can still see it in their own session.
    expect(
      AppState.visibleRoomChat(
        history,
        sessionStart: t.add(const Duration(seconds: 15)),
      ).map((m) => m.text),
      ['after clear', 'still here on rejoin'],
    );
    // Leave and re-enter later: old chat is gone, only new chat shows.
    expect(
      AppState.visibleRoomChat([
        ...history,
        msg('new session hi', 400),
      ], sessionStart: t.add(const Duration(seconds: 390))).map((m) => m.text),
      ['new session hi'],
    );
    // Clear-chat inside the session still hides earlier session chat.
    expect(
      AppState.visibleRoomChat(history, sessionStart: t).map((m) => m.text),
      ['Haroon cleared the room chat', 'after clear', 'still here on rejoin'],
    );
    expect(AppState.visibleRoomChat([msg('a', 0), msg('b', 1)]).length, 2);
  });

  test('room chat new messages show even if phone clock is ahead', () {
    final t = DateTime(2026, 12, 20, 23, 0);
    ChatMessage at(String id, String text, int minutes) => ChatMessage(
      id: id,
      senderUid: 'u1',
      sender: 'Haroon',
      text: text,
      createdAt: t.add(Duration(minutes: minutes)),
    );
    // Phone clock 10 minutes ahead of server: sessionStart is t, but
    // server timestamps land at t-10min. Old baseline chat stays hidden,
    // messages arriving after entry and own sent messages show.
    final visible = AppState.visibleRoomChat(
      [
        at('old', 'old hello', -30),
        at('new', 'salam', -10),
        at('mine', 'mera msg', -10),
      ],
      sessionStart: t,
      baselineIds: {'old'},
      alwaysShowIds: {'mine'},
    );
    expect(visible.map((m) => m.text), ['salam', 'mera msg']);
  });

  test('previous chat never shows, clear chat is host and above only', () {
    final t = DateTime(2026, 12, 21, 15, 0);
    ChatMessage at(String id, String text, int seconds) => ChatMessage(
      id: id,
      senderUid: 'u1',
      sender: 'Haroon',
      text: text,
      createdAt: t.add(Duration(seconds: seconds)),
    );
    // Even a message one second before entering is previous chat.
    final visible = AppState.visibleRoomChat(
      [at('a', 'just before entry', -1), at('b', 'live now', 1)],
      sessionStart: t,
      baselineIds: {'a'},
    );
    expect(visible.map((m) => m.text), ['live now']);
    // Clear chat gating exists in app, UI and rules.
    final state = File('lib/providers/app_state.dart').readAsStringSync();
    final screen = File('lib/views/room/room_screen.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(state, contains('bool get canClearRoomChat => myRoomRank >= 50'));
    expect(screen, contains('if (state.canClearRoomChat)'));
    expect(screen, contains('Clear room chat?'));
    expect(rules, contains('z85(w)>=50'));
    // Baselines come from the server snapshot, not cache, so history
    // arriving late cannot look like new live chat.
    expect(state, contains('snapshot.metadata.isFromCache'));
  });

  test('room cover DP field is in model, service and rules', () {
    final model = File('lib/models/room_model.dart').readAsStringSync();
    final service = File('lib/services/room_service.dart').readAsStringSync();
    final rules = File('firestore.rules').readAsStringSync();
    expect(model, contains('coverUrl'));
    expect(service, contains("'coverUrl'"));
    expect(rules, contains("'coverUrl'"));
    expect(
      rules,
      contains("z116(nd(),'coverUrl')"),
    );
    final room = RoomModel.fromMap('r1', {
      'title': 'Chai Room',
      'hostUid': 'h1',
      'coverUrl': 'https://res.cloudinary.com/lvjjcyef/image/upload/x.jpg',
      'themeImageUrl': 'https://res.cloudinary.com/lvjjcyef/image/upload/y.jpg',
    });
    expect(room.coverUrl, contains('/x.jpg'));
    expect(room.themeImageUrl, contains('/y.jpg'));
    expect(room.copyWith(coverUrl: '').coverUrl, '');
  });

  testWidgets('room chat input dismisses on tap above and back', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Chai Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(tester, state, const RoomScreen());
    await tester.tap(find.bySemanticsLabel('Chat').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TextField), findsOneWidget);
    // Tap above the input bar (seat area) closes the chat bar.
    await tester.tapAt(const Offset(180, 220));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TextField), findsNothing);
    // Reopen, then system back closes input before leaving the room.
    await tester.tap(find.bySemanticsLabel('Chat').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TextField), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Chai Room'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  testWidgets('video order for profile settings home and room tools', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    await pumpScreen(
      tester,
      state,
      const MeScreen(),
      size: const Size(320, 1600),
    );
    final profileOrder = [
      'Host center',
      'Upload room theme',
      'Medal gallery',
      'Store',
      'My dress',
      'Family',
      'Level',
      'Transfer songs',
      'Community',
    ];
    for (var i = 1; i < profileOrder.length; i++) {
      expect(
        tester.getTopLeft(find.text(profileOrder[i])).dy,
        greaterThan(tester.getTopLeft(find.text(profileOrder[i - 1])).dy),
        reason: profileOrder[i],
      );
    }
    expect(
      tester.getTopLeft(find.text('Setting')).dy,
      greaterThan(tester.getTopLeft(find.text('Community')).dy),
    );
    expect(find.text('Animated vehicle'), findsNothing);
    await pumpScreen(
      tester,
      state,
      const SettingsScreen(),
      size: const Size(320, 1200),
    );
    final settingsOrder = [
      'Apply to be agency',
      'Apply to be BD',
      'Language',
      'Privacy Settings',
      'Media & Playback',
      'Admin of room',
      'Block List',
      'Clean Cache',
      'Destroy account',
      'Privacy policy',
      'Upload sounds logs',
      'About us',
      'Log out',
    ];
    for (var i = 1; i < settingsOrder.length; i++) {
      expect(
        tester.getTopLeft(find.text(settingsOrder[i])).dy,
        greaterThan(tester.getTopLeft(find.text(settingsOrder[i - 1])).dy),
        reason: settingsOrder[i],
      );
    }
    await pumpScreen(tester, state, const HomeScreen());
    expect(find.text('Popular'), findsOneWidget);
    expect(find.text('Global Room'), findsOneWidget);
    expect(find.text('Pakistan'), findsOneWidget);
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Chai Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(tester, state, const RoomScreen());
    await tester.tap(find.bySemanticsLabel('Tools'));
    await tester.pumpAndSettle();
    final toolOrder = [
      'Lucky bag',
      '777',
      'Dice',
      'Mora',
      'Gift record',
      'Host data',
      'Share room',
      'Mute',
      'Play music',
      'Gift effect',
      'Entry effect',
    ];
    for (final label in toolOrder) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    // A regular member cannot clear the room chat: the option is
    // hidden in Tools (host and above only).
    expect(find.text('Clear chat'), findsNothing);
    expect(find.text('Share Video'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  test('phase5 admin gating suspension withdrawal and token hash', () {
    expect(AdminUser.roleCanModerate('admin'), isTrue);
    expect(AdminUser.roleCanModerate('moderator'), isTrue);
    expect(AdminUser.roleCanModerate('user'), isFalse);
    expect(AdminUser.roleCanModerate(null), isFalse);
    final now = DateTime(2026, 12, 10);
    expect(
      ModerationStatus(
        uid: 'u1',
        status: 'suspended',
        suspendedUntil: now.add(const Duration(days: 1)),
      ).isSuspendedAt(now),
      isTrue,
    );
    expect(
      ModerationStatus(
        uid: 'u1',
        status: 'suspended',
        suspendedUntil: now.subtract(const Duration(days: 1)),
      ).isSuspendedAt(now),
      isFalse,
    );
    expect(
      const ModerationStatus(uid: 'u1', status: 'suspended').isSuspendedAt(now),
      isTrue,
    );
    expect(
      WithdrawalRequest.validate(
        beansAmount: 1000,
        availableBeans: 2000,
        method: 'Easypaisa',
        accountLastDigits: '1234',
        accountTitle: 'Haroon',
      ),
      isNull,
    );
    expect(
      WithdrawalRequest.validate(
        beansAmount: 999,
        availableBeans: 2000,
        method: 'Easypaisa',
        accountLastDigits: '1234',
        accountTitle: 'Haroon',
      ),
      isNotNull,
    );
    expect(
      WithdrawalRequest.validate(
        beansAmount: 3000,
        availableBeans: 2000,
        method: 'Easypaisa',
        accountLastDigits: '1234',
        accountTitle: 'Haroon',
      ),
      isNotNull,
    );
    expect(
      WithdrawalRequest.validate(
        beansAmount: 1000,
        availableBeans: 2000,
        method: 'Easypaisa',
        accountLastDigits: '03001234567',
        accountTitle: 'Haroon',
      ),
      isNotNull,
    );
    expect(PushService.tokenHash('abc123'), PushService.tokenHash('abc123'));
    expect(
      PushService.tokenHash('abc123'),
      isNot(PushService.tokenHash('xyz789')),
    );
    expect(PushService.tokenHash('abc123'), startsWith('dev_'));
  });

  testWidgets('phase5 admin gate and safety screens render', (tester) async {
    final state = AppState();
    await pumpScreen(tester, state, const AdminPanelScreen());
    expect(
      find.text('Admin Center access is not enabled for this account.'),
      findsOneWidget,
    );
    await pumpScreen(tester, state, const SafetyScreen());
    expect(find.text('Community guidelines'), findsOneWidget);
    await pumpScreen(tester, state, const WithdrawScreen());
    expect(find.text('Withdraw Diamonds'), findsOneWidget);
    expect(find.text('FIRST PACKAGE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('cloudinary avatar config and url validation', () {
    expect(CloudinaryService.cloudName, 'lvjjcyef');
    expect(CloudinaryService.uploadPreset, 'shopnest_unsigned');
    expect(CloudinaryService.folderFor('uid123'), 'zomeo/profiles/uid123');
    expect(
      CloudinaryService.isValidAvatarUrl(
        'https://res.cloudinary.com/lvjjcyef/image/upload/v1/zomeo/profiles/uid123/a.jpg',
      ),
      isTrue,
    );
    expect(
      CloudinaryService.isValidAvatarUrl(
        'https://res.cloudinary.com/jevhaphy/image/upload/v1/zomeo/profiles/uid123/a.jpg',
      ),
      isTrue,
    );
    expect(CloudinaryService.isValidAvatarUrl(''), isFalse);
    expect(
      CloudinaryService.isValidAvatarUrl(
        'http://res.cloudinary.com/lvjjcyef/image/upload/a.jpg',
      ),
      isFalse,
    );
    expect(
      CloudinaryService.isValidAvatarUrl(
        'https://res.cloudinary.com/othercloud/image/upload/a.jpg',
      ),
      isFalse,
    );
    expect(
      CloudinaryService.isValidAvatarUrl('https://example.com/a.jpg'),
      isFalse,
    );
    expect(VoiceService.statusLabel(VoiceStatus.connected), 'Voice connected');
    expect(
      VoiceService.statusLabel(VoiceStatus.muted),
      'Voice connected, muted',
    );
  });

  testWidgets('avatar widget falls back without a valid photo url', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AvatarWidget(
          user: AppUser(
            id: 1,
            name: 'Haroon',
            level: 1,
            country: 'PK',
            bio: '',
            avatarUrl: 'https://example.com/not-allowed.jpg',
          ),
          size: 48,
        ),
      ),
    );
    expect(find.text('HA'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('premium decorations render each category at small size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final sample = AppUser(
      id: 1,
      name: 'Haroon',
      level: 6,
      country: 'PK',
      bio: '',
      equippedFrameId: 'ice-dragon-frame',
    );
    final items = EconomyCatalog.storeItems
        .where((item) => ['Frame', 'Mic Wave'].contains(item.category))
        .toList();
    expect(items.length, 39);
    expect(
      items.map((item) => DecorationStyle.forItem(item).motif).toSet().length,
      greaterThanOrEqualTo(17),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AvatarWidget(user: sample, size: 48, framed: true),
                for (final item in items)
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: Center(
                      child: DecorationPreview(
                        item: item,
                        sampleAvatar: AvatarWidget(user: sample, size: 36),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AnimatedDecorationFrame), findsWidgets);
    expect(find.byType(SeatDecoration), findsNothing);
    expect(find.byType(MicWaveDecoration), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('one equipped item per category replaces, never stacks', () {
    const profile = UserProfile(
      uid: 'u1',
      email: 'a@b.c',
      nickname: 'Haroon',
      gender: 'Male',
      country: 'PK',
      level: 6,
      bio: '',
      isAnonymous: false,
      equippedFrameId: 'ice-dragon-frame',
      equippedSeatFrameId: 'gold-seat',
    );
    final replaced = profile.copyWith(equippedFrameId: 'royal-crown-frame');
    expect(replaced.equippedIdFor('equippedFrameId'), 'royal-crown-frame');
    expect(replaced.equippedIdFor('equippedSeatFrameId'), 'gold-seat');
    final removed = replaced.copyWith(equippedFrameId: '');
    expect(removed.equippedIdFor('equippedFrameId'), '');
  });

  testWidgets('room message box does not overflow with keyboard open', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Chai Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(tester, state, const RoomScreen());
    await tester.tap(find.bySemanticsLabel('Chat').last);
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'hello room');
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  testWidgets('inline chat input sends then closes, full bottom bar', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Chai Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    state.roomChat = [
      ChatMessage(
        sender: 'Farhan',
        text: 'sent Rose x1 to Haroon (10 coins)',
        isGift: true,
      ),
    ];
    await pumpScreen(
      tester,
      state,
      const RoomScreen(),
      size: const Size(360, 800),
    );
    expect(find.text('WIN'), findsOneWidget);
    expect(find.text('Got'), findsOneWidget);
    // Ayome bottom row: mic and emoji show even when unseated.
    expect(find.bySemanticsLabel('Emoji'), findsOneWidget);
    expect(find.bySemanticsLabel('Mute'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Chat').last);
    await tester.pump();
    expect(find.text('Say hi~'), findsOneWidget);
    expect(find.byIcon(Icons.add_photo_alternate_outlined), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.enterText(find.byType(TextField), 'hello overlay');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pump();
    // Send closes input/keyboard, room back to normal.
    expect(find.byType(TextField), findsNothing);
    expect(state.roomChat.last.text, 'hello overlay');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  test('host live time and gift diamond aggregation', () {
    // Policy: host share 50%, coins to diamonds 2:1.
    expect(HostStatsCalc.diamondsForCoins(100), 50);
    expect(HostStatsCalc.diamondsForCoins(10), 5);
    expect(HostStatsCalc.formatHms(3661), '01:01:01');
    expect(HostStatsCalc.formatValidHours(5400), '1.5h');
    final segments = HostStatsCalc.splitByPktDay(
      DateTime.utc(2026, 12, 10, 18, 59, 30),
      DateTime.utc(2026, 12, 10, 19, 0, 30),
    );
    expect(segments.map((e) => e.key), ['2026-12-10', '2026-12-11']);
    expect(segments.map((e) => e.value), [30, 30]);
    final now = DateTime.utc(2026, 12, 10, 12);
    final summary = HostStatsCalc.summarizeGifts([
      GiftReceipt(
        senderUid: 'a',
        totalCoins: 100,
        beansEarned: 50,
        createdAt: DateTime.utc(2026, 12, 10, 10),
      ),
      GiftReceipt(
        senderUid: 'a',
        totalCoins: 50,
        beansEarned: 25,
        createdAt: DateTime.utc(2026, 12, 9, 10),
      ),
      GiftReceipt(
        senderUid: 'b',
        totalCoins: 10,
        beansEarned: 5,
        createdAt: DateTime.utc(2026, 12, 10, 11),
      ),
    ], now);
    expect(summary.todayCoins, 110);
    expect(summary.todayDiamonds, 55);
    expect(summary.todaySpenders, 1 + 1);
    expect(summary.weekDiamonds, 80);
    expect(summary.weekSpenders, 2);
    final days = [
      const HostDayStats(dateKey: '2026-12-10', liveSeconds: 7200),
      const HostDayStats(dateKey: '2026-12-09', liveSeconds: 7199),
      const HostDayStats(dateKey: '2026-12-08', liveSeconds: 3600),
      const HostDayStats(dateKey: '2026-12-08', liveSeconds: 3600),
    ];
    expect(HostStatsCalc.validDaySeconds, 7200);
    expect(HostStatsCalc.validDaysInWeek(days, now), 2);
  });

  testWidgets('edit profile shows photo upload and fields', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const EditProfileScreen());
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Upload profile photo'), findsOneWidget);
    expect(find.byIcon(Icons.camera_alt), findsOneWidget);
    expect(find.text('Nickname'), findsOneWidget);
    expect(find.text('Bio'), findsOneWidget);
    expect(find.text('Save profile'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('responsive audit sizes and room keyboard do not overflow', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.liveRooms = [
      RoomModel(
        id: 'room-long-firestore-id-123456',
        title: 'A very long Ayome style voice room title for overflow',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 12,
      ),
    ];
    state.enterRoom('room-long-firestore-id-123456');
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final screens = <String, Widget>{
      'home': const HomeScreen(),
      'room': const RoomScreen(),
      'me': const MeScreen(),
      'store': const StoreScreen(),
      'host': const HostCenterScreen(),
      'messages': const MessagesScreen(),
      'wallet': const WalletScreen(),
      'games': const GameCenterScreen(),
      'settings': const SettingsScreen(),
      'edit profile': const EditProfileScreen(),
    };
    for (final size in const [Size(320, 640), Size(360, 800), Size(412, 915)]) {
      for (final entry in screens.entries) {
        await pumpScreen(tester, state, entry.value, size: size);
        expect(tester.takeException(), isNull, reason: '${entry.key} at $size');
      }
      await pumpScreen(tester, state, const RoomScreen(), size: size);
      await tester.tap(find.bySemanticsLabel('Chat').last);
      await tester.pump();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'room keyboard $size');
      tester.view.resetViewInsets();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  test('stale room member presence expires after heartbeat stops', () {
    final now = DateTime(2026, 12, 15, 14, 30);
    RoomMember member(DateTime? seen) => RoomMember(
      uid: 'farhan',
      nickname: 'Farhan',
      country: 'PK',
      level: 1,
      role: 'member',
      seatIndex: 6,
      muted: true,
      online: true,
      lastSeenAt: seen,
    );
    expect(
      member(now.subtract(const Duration(seconds: 20))).isStaleAt(now),
      isFalse,
    );
    // 90s heartbeat, stale after 240s (two missed beats).
    expect(
      member(now.subtract(const Duration(seconds: 239))).isStaleAt(now),
      isFalse,
    );
    expect(
      member(now.subtract(const Duration(seconds: 241))).isStaleAt(now),
      isTrue,
    );
    expect(member(null).isStaleAt(now), isTrue);
    final rules = File('firestore.rules').readAsStringSync();
    expect(rules, contains("od().lastSeenAt<rt()-duration.value(210,'s')"));
  });

  testWidgets('empty host room opens directly on seat grid', (tester) async {
    final state = AppState();
    state.authUid = 'host1';
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Friends Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(tester, state, const RoomScreen());
    expect(find.text('No.1'), findsOneWidget);
    expect(find.text('No.15'), findsOneWidget);
    expect(find.text('Take the mic'), findsNothing);
    expect(find.textContaining('Take a seat to start the show'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });
  testWidgets('empty seat tap opens anchored Ayome-style popup', (
    tester,
  ) async {
    final state = AppState();
    state.authUid = 'host1';
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Friends Room',
        hostId: 0,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 1,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(
      tester,
      state,
      const RoomScreen(),
      size: const Size(360, 800),
    );
    await tester.tap(find.text('No.6'));
    await tester.pumpAndSettle();
    expect(find.text('Take the mic'), findsOneWidget);
    expect(find.text('Lock'), findsOneWidget);
    expect(find.text('Lock all mic'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    final seatCenter = tester.getCenter(find.text('No.6'));
    final popupCenter = tester.getCenter(find.text('Take the mic'));
    expect((popupCenter.dx - seatCenter.dx).abs(), lessThan(80));
    await tester.tap(find.text('Lock all mic'));
    await tester.pumpAndSettle();
    expect(state.allEmptySeatsLocked, isTrue);
    expect(state.seatLocked.where((locked) => locked).length, 15);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  testWidgets('non-host empty seat popup hides host-only actions', (
    tester,
  ) async {
    final state = AppState();
    state.authUid = 'guest1';
    state.liveRooms = [
      RoomModel(
        id: 'room1',
        title: 'Friends Room',
        hostId: 1,
        hostUid: 'host1',
        hostName: 'Haroon',
        category: 'Chat',
        online: 2,
      ),
    ];
    state.enterRoom('room1');
    await pumpScreen(
      tester,
      state,
      const RoomScreen(),
      size: const Size(360, 800),
    );
    await tester.tap(find.text('No.6'));
    await tester.pumpAndSettle();
    expect(find.text('Take the mic'), findsOneWidget);
    expect(find.text('Request seat'), findsOneWidget);
    expect(find.text('Lock'), findsNothing);
    expect(find.text('Lock all mic'), findsNothing);
    expect(find.text('Invite'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });

  test('personal room id is deterministic per user', () {
    expect(RoomService.personalRoomId('abc'), 'personal_abc');
    expect(RoomService.isPersonalRoom('personal_abc', 'abc'), isTrue);
    expect(RoomService.isPersonalRoom('personal_xyz', 'abc'), isFalse);
  });

  testWidgets('me header opens profile detail with room button and tabs', (
    tester,
  ) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.setAuthenticatedProfile(
      const UserProfile(
        uid: 'me1',
        email: 'me@test.com',
        nickname: 'Haroon',
        gender: 'male',
        country: 'PK',
        level: 5,
        bio: 'Have you played sports together',
        isAnonymous: false,
        familyId: 'sweet-family',
      ),
    );
    await pumpScreen(
      tester,
      state,
      const MeScreen(),
      size: const Size(360, 900),
    );
    // Exact Me card artwork with dynamic amount/level pills.
    for (final asset in [
      'assets/cards/vip-card.webp',
      'assets/cards/balance-card.webp',
      'assets/cards/svip-card.webp',
      'assets/cards/withdraw-card.webp',
    ]) {
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == asset,
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Not active >'), findsNWidgets(2));
    expect(find.text('0 >'), findsOneWidget);
    expect(find.text('0 beans >'), findsOneWidget);
    expect(find.text('Transfer songs'), findsOneWidget);
    expect(find.text('Setting'), findsOneWidget);
    await tester.tap(find.text('Haroon'));
    // Profile tags/frame glow animate forever, so settle never ends;
    // pump the page transition instead.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(UserProfileScreen), findsOneWidget);
    expect(find.text('Room'), findsOneWidget);
    expect(find.text('Posts(0)'), findsOneWidget);
    expect(find.text('Dress'), findsOneWidget);
    expect(find.text('Medal gallery'), findsOneWidget);
    expect(find.text('Relationship'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('speaking glow needs actual audible level and Diamond is default', () {
    expect(VoiceService.isAudibleLevel(0), isFalse);
    expect(VoiceService.isAudibleLevel(0.005), isFalse);
    expect(VoiceService.isAudibleLevel(0.01), isTrue);
    expect(VoiceService.isAudibleLevel(0.02), isTrue);
    expect(VoiceService.isAudibleLevel(0.2), isTrue);
    // Local loopback meter reports: self level is read from
    // media-source/inbound stats, silence stays zero.
    final silent = [
      StatsReport('a', 'media-source', 0, {'kind': 'audio', 'audioLevel': 0}),
    ];
    final speaking = [
      StatsReport('a', 'media-source', 0, {
        'kind': 'audio',
        'audioLevel': 0.35,
      }),
      StatsReport('b', 'inbound-rtp', 0, {'kind': 'video', 'audioLevel': 0.9}),
    ];
    expect(VoiceService.audioLevelFromReports(silent, {'media-source'}), 0);
    expect(
      VoiceService.audioLevelFromReports(speaking, {'media-source'}),
      0.35,
    );
    expect(VoiceService.audioLevelFromReports(speaking, {'inbound-rtp'}), 0);
    expect(AppCatalog.defaultRoomThemeIndex, 6);
    expect(AppCatalog.roomThemes[6].name, 'Mini Voice Party');
    expect(AppCatalog.roomThemes[4].name, isNot('Golden Palace'));
    expect(
      RoomModel(
        id: 'r',
        title: 'Room',
        hostId: 0,
        category: 'Chat',
        online: 0,
      ).themeIndex,
      6,
    );
  });

  testWidgets('balance gold diamond feedback and svip tiers', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const WalletScreen());
    expect(find.text('Gold balance'), findsOneWidget);
    expect(find.text('Recharge Bonus'), findsOneWidget);
    await tester.tap(find.text('Diamond').first);
    await tester.pump();
    expect(find.text('Diamond balance'), findsOneWidget);
    await pumpScreen(tester, state, const FeedbackScreen());
    expect(find.text('Inbox Feedback'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
    await pumpScreen(tester, state, const VipScreen());
    expect(find.text('MINI VOICE PARTY SVIP'), findsOneWidget);
    expect(find.text('SVIP Privileges'), findsOneWidget);
    // Selected level preview: exact SVIP frame around DP in the
    // stage and Frame privilege, exact SVIP tag under the name
    // and in the Nameplate privilege.
    expect(find.byType(SvipFrameOverlay), findsNWidgets(4));
    expect(find.byType(SvipBadge), findsNWidgets(4));
    for (final label in [
      'Color name',
      'Frame',
      'Entry effect',
      'Exclusive page',
      'Bubble',
      'Mic Wave',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('SVIP3'));
    await tester.pump();
    expect(find.byType(SvipFrameOverlay), findsNWidgets(4));
    expect(
      tester
          .widgetList<SvipFrameOverlay>(find.byType(SvipFrameOverlay))
          .every((w) => w.tier == 3),
      isTrue,
    );
    expect(find.text('JOIN SVIP'), findsOneWidget);
    expect(EconomyCatalog.svipPrices.length, 5);
    expect(EconomyCatalog.vipPrices, [
      100000,
      250000,
      400000,
      550000,
      700000,
      1000000,
      2500000,
      5000000,
    ]);
    expect(EconomyCatalog.svipPrices, [
      8000000,
      13000000,
      20000000,
      30000000,
      50000000,
    ]);
    expect(EconomyCatalog.svipItem(3).price, 20000000);
    state.inventoryItems = [
      InventoryItem(
        itemId: 'svip-3',
        expiresAt: DateTime.now().add(const Duration(days: 20)),
        acquiredAt: DateTime.now(),
      ),
    ];
    expect(state.vip, 3);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
