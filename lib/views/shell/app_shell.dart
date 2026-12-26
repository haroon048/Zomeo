import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/app_localization.dart';
import '../../providers/app_state.dart';
import '../../services/app_update_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/bottom_nav.dart';
import '../games/game_center_screen.dart';
import '../home/home_screen.dart';
import '../messages/messages_screen.dart';
import '../messages/notifications_screen.dart';
import '../profile/me_screen.dart';
import '../room/create_room_screen.dart';
import '../room/room_screen.dart';
import 'maintenance_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final Set<int> _visitedTabs = {0};
  StreamSubscription<void>? _pushSub;
  Timer? _updateTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Let Home settle first, then let App Distribution show its
      // update alert if a newer tester build exists.
      _updateTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) AppUpdateService.checkForUpdate();
      });
      final state = context.read<AppState>();
      _pushSub = state.pushService.notificationTaps.listen((_) {
        if (!mounted) return;
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
      });
    });
  }

  @override
  void dispose() {
    _updateTimer?.cancel();
    _pushSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    // Maintenance mode (Global Manager Panel): normal users wait on
    // the maintenance screen, a global manager keeps full access.
    if (state.maintenanceBlocked) {
      return const MaintenanceScreen();
    }
    // Build a tab only when it is first opened. Building all
    // tabs at once made the app hang on
    // open; visited tabs stay alive in the IndexedStack.
    Widget page(int i) {
      if (!_visitedTabs.contains(i)) return const SizedBox.shrink();
      return switch (i) {
        0 => const HomeScreen(),
        1 => const GameCenterScreen(),
        // Create is an action (create room), never a page.
        2 => const SizedBox.shrink(),
        3 => const MessagesScreen(),
        _ => const MeScreen(),
      };
    }

    final pages = [page(0), page(1), page(2), page(3), page(4)];
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: Stack(
        children: [
          // IndexedStack keeps each tab's scroll/state alive on switch.
          IndexedStack(index: _index, children: pages),
          if (state.roomMinimised && state.currentRoom != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 14,
              child: InkWell(
                onTap: () {
                  state.resumeRoom();
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    border: Border.all(color: AppTheme.gold2, width: 1.2),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.mic,
                          color: AppTheme.darkText,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.currentRoom!.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(14, weight: FontWeight.w700),
                            ),
                            Text(
                              'Tap to return to the room'.tr,
                              style: AppTheme.body(12, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_up, color: AppTheme.gold),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNav(
        index: _index,
        unread: state.unreadNotifications,
        onTap: (i) => setState(() {
          _index = i;
          _visitedTabs.add(i);
        }),
        onCreate: () => showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const CreateRoomSheet(),
        ),
      ),
    );
  }
}
