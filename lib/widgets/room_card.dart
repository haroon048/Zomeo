import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../models/room_model.dart';
import '../providers/app_state.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import '../views/room/room_screen.dart';
import 'pro_widgets.dart';

class RoomCard extends StatelessWidget {
  final RoomModel room;

  const RoomCard({super.key, required this.room});

  Future<void> _togglePin(BuildContext context) async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final pinned = await state.togglePinRoom(room.id);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            pinned
                ? 'Room pinned. It will stay on top of your home list.'
                : 'Room unpinned.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Could not save the pin. Check your internet connection and try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pinned = state.isRoomPinned(room.id);
    final host = room.isReal
        ? AppUser(
            id: int.tryParse(room.hostZomeoId) ?? 0,
            uid: room.hostUid,
            name: room.hostName,
            level: room.hostLevel,
            country: room.hostCountry,
            bio: '',
          )
        : state.userById(room.hostId);
    final gradient =
        AppTheme.roomGradients[host.id % AppTheme.roomGradients.length];
    final hostLine = room.announcement.trim().isNotEmpty
        ? room.announcement.trim()
        : room.hostLine.isNotEmpty
        ? room.hostLine
        : 'Welcome everyone';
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
    final isHot = room.online >= 700;
    final radius = BorderRadius.circular(AppTheme.radiusLg);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: () {
            if (room.locked && room.hostUid != state.authUid) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Locked room: host invite is required.'),
                ),
              );
              return;
            }
            state.enterRoom(room.id);
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
          },
          onLongPress: () => _togglePin(context),
          borderRadius: radius,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFFBF2), Color(0xFFFFF1DC)],
              ),
              border: Border.all(
                color: AppTheme.gold2,
                width: pinned || isHot ? 2 : 1.3,
              ),
              borderRadius: radius,
              boxShadow: AppTheme.cardShadow,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxWidth < 330;
                final avatarSize = compact ? 60.0 : 68.0;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: avatarSize,
                          height: avatarSize,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: gradient,
                            ),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppTheme.gold2,
                              width: 2.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: gradient.last.withValues(alpha: 0.28),
                                blurRadius: 12,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child:
                              CloudinaryService.isValidAvatarUrl(room.coverUrl)
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: Image.network(
                                    room.coverUrl.replaceFirst(
                                      '/upload/',
                                      '/upload/w_200,h_200,c_fill,f_auto,q_auto/',
                                    ),
                                    cacheWidth: (avatarSize * 2).round(),
                                    cacheHeight: (avatarSize * 2).round(),
                                    width: avatarSize,
                                    height: avatarSize,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => Text(
                                      host.initials,
                                      maxLines: 1,
                                      style: AppTheme.display(
                                        compact ? 21 : 24,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                )
                              : Text(
                                  host.initials,
                                  maxLines: 1,
                                  style: AppTheme.display(
                                    compact ? 21 : 24,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                        Positioned(
                          right: -3,
                          bottom: -3,
                          child: Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: room.locked
                                  ? AppTheme.card
                                  : AppTheme.mint,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.5,
                              ),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: room.locked
                                ? const Icon(
                                    Icons.lock,
                                    size: 11,
                                    color: AppTheme.darkGold,
                                  )
                                : const Icon(
                                    Icons.mic,
                                    size: 11,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(width: compact ? 10 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  room.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.display(
                                    16,
                                    color: AppTheme.ink,
                                  ),
                                ),
                              ),
                              if (pinned) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.goldGradient,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.push_pin,
                                        size: 10,
                                        color: AppTheme.darkText,
                                      ),
                                      const SizedBox(width: 2),
                                      Text(
                                        'Pinned',
                                        style: AppTheme.body(
                                          10,
                                          weight: FontWeight.w800,
                                          color: AppTheme.darkText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                flags[host.country] ?? '🌍',
                                style: const TextStyle(fontSize: 13),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF20D8A5),
                                      Color(0xFF22A06B),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.star,
                                      size: 11,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${host.level}',
                                      style: AppTheme.body(
                                        11,
                                        weight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                'Room:${room.displayRoomId}',
                                style: AppTheme.body(
                                  12,
                                  weight: FontWeight.w700,
                                  color: AppTheme.ok,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.people,
                                    size: 13,
                                    color: AppTheme.muted,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${room.online}',
                                    style: AppTheme.body(
                                      12,
                                      weight: FontWeight.w700,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            hostLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              12.5,
                              weight: FontWeight.w600,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 96),
                          child: ProPill(
                            label: state.formatNumber(room.online),
                            icon: Icons.local_fire_department,
                            gradient: AppTheme.festiveGradient,
                            textColor: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Material(
                          color: pinned
                              ? AppTheme.gold2.withValues(alpha: 0.22)
                              : Colors.white.withValues(alpha: 0.7),
                          shape: CircleBorder(
                            side: BorderSide(
                              color: pinned
                                  ? AppTheme.gold2
                                  : AppTheme.gold2.withValues(alpha: 0.45),
                              width: pinned ? 1.6 : 1,
                            ),
                          ),
                          child: InkWell(
                            onTap: () => _togglePin(context),
                            customBorder: const CircleBorder(),
                            child: Tooltip(
                              message: pinned ? 'Unpin room' : 'Pin room',
                              child: SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  pinned
                                      ? Icons.push_pin
                                      : Icons.push_pin_outlined,
                                  size: 18,
                                  color: pinned
                                      ? AppTheme.darkGold
                                      : AppTheme.muted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
