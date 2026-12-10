import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/room_model.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../views/room/room_screen.dart';

class RoomCard extends StatelessWidget {
  final RoomModel room;
  final bool showVideoBadge;
  const RoomCard({super.key, required this.room, this.showVideoBadge = false});
  @override
  Widget build(BuildContext context) {
    final state = context.read<AppState>();
    final host = state.userById(room.hostId);
    final gradient =
        AppTheme.roomGradients[host.id % AppTheme.roomGradients.length];
    final hostLine = room.hostLine.isNotEmpty
        ? room.hostLine
        : '${host.name} - ${room.category}';
    const flags = {
      'PK': '🇵🇰',
      'AE': '🇦🇪',
      'SA': '🇸🇦',
      'AF': '🇦🇫',
      'IN': '🇮🇳',
      'EG': '🇪🇬',
      'BD': '🇧🇩',
      'JO': '🇯🇴',
      'UK': '🇬🇧',
      'US': '🇺🇸',
    };
    return InkWell(
      onTap: () {
        if (room.locked && !state.unlockedRooms.contains(room.id)) {
          _showPasswordDialog(context, room);
          return;
        }
        state.enterRoom(room.id);
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
        decoration: BoxDecoration(
          color: AppTheme.card,
          border: Border.all(
            color: room.online >= 700 ? AppTheme.gold2 : AppTheme.line,
            width: room.online >= 700 ? 1.4 : 1,
          ),
          borderRadius: BorderRadius.circular(13),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: gradient,
                    ),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppTheme.gold2.withValues(alpha: 0.65),
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    host.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 24,
                    ),
                  ),
                ),
                if (room.locked)
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: AppTheme.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Icon(
                        Icons.lock,
                        size: 12,
                        color: AppTheme.gold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    room.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(15, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Text(
                          flags[host.country] ?? '🌍',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.ok,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                size: 10,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${host.level}',
                                style: AppTheme.body(
                                  10,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Room:${room.id}',
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w600,
                            color: AppTheme.ok,
                          ),
                        ),
                        if (showVideoBadge) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF4A90E2), Color(0xFF7B5CFF)],
                              ),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.videocam,
                                  size: 11,
                                  color: Colors.white,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'Video',
                                  style: AppTheme.body(
                                    10,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    hostLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (showVideoBadge)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7B5CFF), Color(0xFF4A90E2)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam,
                          size: 12,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Video',
                          style: AppTheme.body(
                            10,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const SizedBox(height: 20),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE7E9EE),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.local_fire_department,
                        size: 14,
                        color: Color(0xFFFF6B35),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        state.formatNumber(room.online),
                        style: AppTheme.body(
                          11,
                          weight: FontWeight.w700,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _showPasswordDialog(BuildContext context, RoomModel room) async {
  final ctrl = TextEditingController();
  String? error;
  await showDialog(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (builderContext, setDialogState) {
          return AlertDialog(
            backgroundColor: AppTheme.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: Text('This room is locked', style: AppTheme.display(18)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter the 4-digit password. Demo password: 1234.',
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  decoration: InputDecoration(
                    errorText: error,
                    hintText: '1234',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(builderContext).pop(),
                child: Text(
                  'Cancel',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  if (ctrl.text == '1234') {
                    final state = builderContext.read<AppState>();
                    state.unlockedRooms.add(room.id);
                    Navigator.of(builderContext).pop();
                    state.enterRoom(room.id);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const RoomScreen()),
                    );
                  } else {
                    setDialogState(() => error = 'Wrong password. Try 1234.');
                  }
                },
                child: Text(
                  'Enter room',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w700,
                    color: AppTheme.gold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
  ctrl.dispose();
}
