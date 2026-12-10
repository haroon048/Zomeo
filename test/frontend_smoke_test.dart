import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/data/mock_data.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/theme/app_theme.dart';
import 'package:zomeo/views/agency/agency_screen.dart';
import 'package:zomeo/views/auth/login_screen.dart';
import 'package:zomeo/views/auth/profile_setup_screen.dart';
import 'package:zomeo/views/games/game_center_screen.dart';
import 'package:zomeo/views/home/home_screen.dart';
import 'package:zomeo/views/host/host_center_screen.dart';
import 'package:zomeo/views/level/level_screen.dart';
import 'package:zomeo/views/messages/chat_screen.dart';
import 'package:zomeo/views/messages/messages_screen.dart';
import 'package:zomeo/views/messages/notifications_screen.dart';
import 'package:zomeo/views/moments/moments_screen.dart';
import 'package:zomeo/views/profile/follows_screen.dart';
import 'package:zomeo/views/profile/me_screen.dart';
import 'package:zomeo/views/profile/medal_gallery_screen.dart';
import 'package:zomeo/views/profile/my_dress_screen.dart';
import 'package:zomeo/views/profile/upload_room_theme_screen.dart';
import 'package:zomeo/views/profile/user_profile_screen.dart';
import 'package:zomeo/views/rankings/family_ranking_screen.dart';
import 'package:zomeo/views/rankings/rankings_screen.dart';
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
      child: MaterialApp(theme: AppTheme.theme, home: child),
    ),
  );
  await tester.pump();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  test('home rooms can be entered and core state guards work', () {
    final state = AppState();
    addTearDown(state.dispose);
    final homeRoom = MockData.homeRooms().first;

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

    expect(state.buyStoreItem('Cherry Frame', 750, true), isTrue);
    expect(state.ownedStoreItems, contains('Cherry Frame'));

    state.setPrivacyToggle('online', false);
    state.setToggle('autoplay', false);
    state.addRoomAdmin('Maya');
    expect(state.showOnline, isFalse);
    expect(state.autoPlayVideo, isFalse);
    expect(state.roomAdmins, contains('Maya'));
    state.removeRoomAdmin('Maya');
    expect(state.roomAdmins, isNot(contains('Maya')));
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
      'messages': const MessagesScreen(),
      'chat': const ChatScreen(userId: 1),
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
    expect(find.text('ZOMEO'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Zomeo'), findsOneWidget);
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
    expect(find.text('Show online status'), findsOneWidget);
    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(state.showOnline, isFalse);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Apply to be agency'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), '03001234567');
    await tester.enterText(find.byType(TextField).at(2), 'Sweet Agency');
    await tester.tap(find.text('Submit application'));
    await tester.pumpAndSettle();
    expect(find.text('Applied'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('moments can be created and commented on', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    final before = state.moments.length;
    await pumpScreen(tester, state, const MomentsScreen());

    await tester.tap(find.text('New moment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Testing Zomeo moments');
    await tester.tap(find.text('Post moment'));
    await tester.pumpAndSettle();
    expect(state.moments.length, before + 1);
    expect(find.text('Testing Zomeo moments'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chat_bubble_outline).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nice moment');
    await tester.tap(find.text('Send'));
    await tester.pump();
    expect(find.text('Nice moment'), findsOneWidget);
    expect(state.moments.first.comments, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('messages bell opens notifications', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const MessagesScreen());
    await tester.tap(find.byIcon(Icons.notifications_none));
    await tester.pumpAndSettle();
    expect(find.text('Updates'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('store purchase appears in exhibits', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const StoreScreen());
    await tester.tap(find.text('Frame'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Cherry Frame'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Cherry Frame'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rent for 1 day'));
    await tester.pumpAndSettle();
    expect(state.ownedStoreItems, contains('Cherry Frame'));
    await tester.tap(find.text('Exhibits'));
    await tester.pumpAndSettle();
    expect(find.text('Cherry Frame'), findsOneWidget);
    expect(find.text('Owned'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('family search finds a family', (tester) async {
    final state = AppState();
    addTearDown(state.dispose);
    await pumpScreen(tester, state, const FamilyRankingScreen());
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Sweet');
    await tester.pump();
    expect(find.text('Sweet Family'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('room tools open a working dice sheet', (tester) async {
    final state = AppState();
    addTearDown(() {
      state.leaveRoom();
      state.dispose();
    });
    state.enterRoom(MockData.homeRooms().first.id);
    await pumpScreen(tester, state, const RoomScreen());
    expect(find.text(MockData.homeRooms().first.title), findsWidgets);
    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();
    expect(find.text('Tools'), findsOneWidget);
    await tester.tap(find.text('Dice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Roll dice'));
    await tester.pump();
    expect(find.textContaining('You rolled'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.leaveRoom();
  });
}
