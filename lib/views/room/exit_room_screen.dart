import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/room_card.dart';
import 'room_screen.dart';

class ExitRoomScreen extends StatelessWidget {
  const ExitRoomScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final exited = state.lastExitedRoomId == null
        ? null
        : state.roomById(state.lastExitedRoomId!);
    final rooms = state.recommendedRooms();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Room recommendations', style: AppTheme.display(20)),
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 4, 0, 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: AppTheme.bannerGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exited == null
                          ? 'You left the room'
                          : 'You left ${exited.title}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(20).copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'More live rooms picked from category, heat and hosts you follow.',
                      style: AppTheme.body(
                        13,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        if (exited != null) ...[
                          Expanded(
                            child: GoldButton(
                              label: 'Rejoin room',
                              onPressed: () {
                                state.enterRoom(exited.id);
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const RoomScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: GoldButton(
                            label: 'Back to home',
                            ghost: true,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('Recommended for you', style: AppTheme.display(17)),
            ),
            const SizedBox(height: 8),
            if (rooms.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Center(child: Text('No recommended rooms yet')),
              )
            else
              ...rooms.map((room) => RoomCard(room: room)),
          ],
        ),
      ),
    );
  }
}
