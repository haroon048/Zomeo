import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../models/room_model.dart';
import '../providers/app_state.dart';
import '../services/cloudinary_service.dart';
import '../theme/app_theme.dart';
import '../views/room/room_screen.dart';
import 'live_identity.dart';
import 'pro_widgets.dart';
import 'app_popup.dart';

/// First two globally pinned rooms, side by side at exactly the
/// same width and height like the sample: TOP 1 left, TOP 2 right.
/// A single pinned room keeps the same half-width card, centred, so
/// it never stretches into one big lonely card.
class TopPinnedRoomRow extends StatelessWidget {
  final List<RoomModel> rooms;

  const TopPinnedRoomRow({super.key, required this.rooms});

  static const double gap = 8;
  // Compact sample proportions on a real phone: at 360 wide each
  // card is about 170 x 238, so both TOP cards sit side by side
  // and finish together instead of one long tall card.
  static const double frameAspectRatio = 400 / 560;

  @override
  Widget build(BuildContext context) {
    final top = rooms.take(2).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - gap) / 2;
        Widget card(int index) => AspectRatio(
          aspectRatio: frameAspectRatio,
          child: RoomCard(room: top[index], grid: true, topRank: index + 1),
        );
        if (top.length == 1) {
          return Align(
            alignment: Alignment.center,
            child: SizedBox(width: cardWidth, child: card(0)),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: card(0)),
            const SizedBox(width: gap),
            Expanded(child: card(1)),
          ],
        );
      },
    );
  }
}

class RoomCard extends StatelessWidget {
  final RoomModel room;
  final bool grid;

  /// 1 or 2 for the first two globally pinned rooms on Home, which
  /// wear the TOP 1 / TOP 2 moving frame. 0 is a normal card. The
  /// rank follows the live pin order, never a fixed room.
  final int topRank;

  const RoomCard({
    super.key,
    required this.room,
    this.grid = false,
    this.topRank = 0,
  });

  static String topFrameAsset(int rank) =>
      'assets/cards/top$rank-pinned-frame-moving.webp';

  Future<void> _togglePin(BuildContext context) async {
    final state = context.read<AppState>();
    final globalPin = state.isGlobalManager;
    try {
      final pinned = await state.togglePinRoom(room.id);
      AppPopup.show(
        context,
        globalPin
            ? (pinned
                  ? 'Room pinned for everyone. It will stay on top of every home list.'
                  : 'Room unpinned for everyone.')
            : (pinned
                  ? 'Room pinned. It will stay on top of your home list.'
                  : 'Room unpinned.'),
      );
    } catch (_) {
      AppPopup.show(
        context,
        'Could not save the pin. Check your internet connection and try again.',
      );
    }
  }

  void _join(BuildContext context, AppState state) {
    if (room.locked && room.hostUid != state.authUid) {
      AppPopup.show(context, 'Locked room: host invite is required.');
      return;
    }
    state.enterRoom(room.id);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
  }

  AppUser _host(AppState state) => room.isReal
      ? AppUser(
          id: int.tryParse(room.hostZomeoId) ?? 0,
          uid: room.hostUid,
          name: room.hostName,
          level: room.hostLevel,
          country: room.hostCountry,
          bio: '',
        )
      : state.userById(room.hostId);

  Widget _cover(AppUser host, {required double height}) {
    final gradient =
        AppTheme.roomGradients[host.id % AppTheme.roomGradients.length];
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
      ),
      child: CloudinaryService.isValidAvatarUrl(room.coverUrl)
          ? Image.network(
              room.coverUrl.replaceFirst(
                '/upload/',
                '/upload/w_600,h_420,c_fill,f_auto,q_auto/',
              ),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _coverFallback(host),
            )
          : _coverFallback(host),
    );
  }

  Widget _coverFallback(AppUser host) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.mic, size: 30, color: AppTheme.gold2),
          const SizedBox(height: 4),
          Text(
            host.initials,
            maxLines: 1,
            style: AppTheme.display(16, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _livePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        gradient: AppTheme.festiveGradient,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        room.locked ? 'LOCKED' : 'LIVE',
        style: AppTheme.body(10, weight: FontWeight.w800, color: Colors.white),
      ),
    );
  }

  Widget _modePill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.gold2.withValues(alpha: 0.85)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            room.isBirthday ? Icons.cake : Icons.forum,
            size: 12,
            color: AppTheme.gold2,
          ),
          const SizedBox(width: 4),
          Text(
            room.isBirthday ? 'Birthday' : 'Chat',
            style: AppTheme.body(
              10.5,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _pinButton(
    BuildContext context,
    bool pinned, {
    double size = 32,
    bool globalPin = false,
  }) {
    return Material(
      color: pinned
          ? AppTheme.gold2.withValues(alpha: 0.9)
          : Colors.black.withValues(alpha: 0.45),
      shape: CircleBorder(
        side: BorderSide(color: AppTheme.gold.withValues(alpha: 0.75)),
      ),
      child: InkWell(
        onTap: () => _togglePin(context),
        customBorder: const CircleBorder(),
        child: Tooltip(
          message: globalPin
              ? (pinned ? 'Unpin room for everyone' : 'Pin room for everyone')
              : (pinned ? 'Unpin room' : 'Pin room'),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              pinned ? Icons.push_pin : Icons.push_pin_outlined,
              size: size * 0.53,
              color: pinned ? AppTheme.darkText : AppTheme.gold2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _pinnedBadge({bool compact = false}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 7,
        vertical: compact ? 2.5 : 2,
      ),
      decoration: BoxDecoration(
        gradient: AppTheme.goldGradient,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.push_pin,
            size: compact ? 9 : 10,
            color: AppTheme.darkText,
          ),
          const SizedBox(width: 2),
          Text(
            'Pinned',
            style: AppTheme.body(
              compact ? 9.5 : 10,
              weight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _joinButton(
    BuildContext context,
    AppState state, {
    bool compact = false,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: () => _join(context, state),
        borderRadius: BorderRadius.circular(999),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 13,
            vertical: compact ? 5 : 6,
          ),
          decoration: BoxDecoration(
            gradient: AppTheme.festiveGradient,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.gold2.withValues(alpha: 0.8)),
          ),
          child: Text(
            'Join',
            style: AppTheme.body(
              compact ? 12 : 13,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pinned = state.isRoomPinned(room.id);
    final host = _host(state);
    if (topRank == 1 || topRank == 2) {
      return _topCard(context, state, host);
    }
    if (grid) return _gridCard(context, state, host, pinned);
    return _listCard(context, state, host, pinned);
  }

  /// Tall card for the first two globally pinned rooms, wearing the
  /// supplied TOP 1 / TOP 2 moving frame exactly as sent. The frame
  /// centre is transparent, so the real room cover, name, coins and
  /// members show through; nothing from the sample design is fixed.
  /// Every inset scales with the card width, so TOP 1 and TOP 2 look
  /// identical side by side and stay readable on a small screen.
  Widget _topCard(BuildContext context, AppState state, AppUser host) {
    final radius = BorderRadius.circular(20);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: () => _join(context, state),
        onLongPress: () => _togglePin(context),
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppTheme.card.withValues(alpha: 0.94),
            borderRadius: radius,
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                final scale = (width / 158).clamp(0.78, 1.12);
                final side = 14 * scale;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: height * 0.54,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _cover(host, height: double.infinity),
                              Positioned(
                                left: side,
                                top: height * 0.17,
                                child: _pinnedBadge(compact: true),
                              ),
                              Positioned(
                                right: side * 0.72,
                                top: height * 0.16,
                                child: _pinButton(
                                  context,
                                  state.isGlobalManager
                                      ? state.isRoomGloballyPinned(room.id)
                                      : state.isRoomPinnedByMe(room.id),
                                  size: 27 * scale,
                                  globalPin: state.isGlobalManager,
                                ),
                              ),
                              Positioned(
                                left: side,
                                bottom: height * 0.045,
                                child: _livePill(),
                              ),
                              Positioned(
                                right: side * 0.72,
                                bottom: height * 0.045,
                                child: _modePill(),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.fromLTRB(
                              16 * scale,
                              height * 0.032,
                              14 * scale,
                              12 * scale,
                            ),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xFF3A0D14), Color(0xFF1D0509)],
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  room.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.display(
                                    14.5 * scale,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: height * 0.032),
                                Row(
                                  children: [
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.card_giftcard,
                                              size: 13 * scale,
                                              color: AppTheme.gold2,
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              state.formatNumber(room.coins),
                                              maxLines: 1,
                                              style: AppTheme.body(
                                                11.5 * scale,
                                                weight: FontWeight.w700,
                                                color: AppTheme.champagne,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Icon(
                                              Icons.people,
                                              size: 13 * scale,
                                              color: AppTheme.champagne,
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              state.formatNumber(room.online),
                                              maxLines: 1,
                                              style: AppTheme.body(
                                                11.5 * scale,
                                                weight: FontWeight.w700,
                                                color: AppTheme.champagne,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    _joinButton(context, state, compact: true),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Image.asset(
                          topFrameAsset(topRank),
                          fit: BoxFit.fill,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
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

  Widget _gridCard(
    BuildContext context,
    AppState state,
    AppUser host,
    bool pinned,
  ) {
    final radius = BorderRadius.circular(18);
    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      child: InkWell(
        onTap: () => _join(context, state),
        onLongPress: () => _togglePin(context),
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppTheme.card.withValues(alpha: 0.92),
            borderRadius: radius,
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: pinned ? 0.95 : 0.55),
              width: pinned ? 1.8 : 1.2,
            ),
            boxShadow: AppTheme.cardShadow,
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    _cover(host, height: 64),
                    Positioned(left: 8, bottom: 8, child: _livePill()),
                    Positioned(right: 8, bottom: 8, child: _modePill()),
                    if (pinned)
                      Positioned(left: 8, top: 8, child: _pinnedBadge()),
                    Positioned(
                      right: 8,
                      top: 8,
                      child: _pinButton(
                        context,
                        state.isGlobalManager
                            ? state.isRoomGloballyPinned(room.id)
                            : state.isRoomPinnedByMe(room.id),
                        size: 30,
                        globalPin: state.isGlobalManager,
                      ),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.display(14.5, color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      // Host identity, same LV + heart as profile.
                      // Fixed one-row height: milestone/role tags
                      // used to wrap into extra rows inside the
                      // fixed-height grid card and overflow it.
                      // FittedBox keeps every tag on one row and
                      // scales the row down instead of wrapping.
                      SizedBox(
                        height: 24,
                        child: room.hostUid.isEmpty
                            ? null
                            : Align(
                                alignment: Alignment.centerLeft,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: LiveProfileTags(
                                    uid: room.hostUid,
                                    compact: true,
                                    alignment: WrapAlignment.start,
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.card_giftcard,
                            size: 13,
                            color: AppTheme.gold2,
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              state.formatNumber(room.coins),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w700,
                                color: AppTheme.champagne,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.people,
                            size: 13,
                            color: AppTheme.champagne,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              state.formatNumber(room.online),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w700,
                                color: AppTheme.champagne,
                              ),
                            ),
                          ),
                          _joinButton(context, state, compact: true),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _listCard(
    BuildContext context,
    AppState state,
    AppUser host,
    bool pinned,
  ) {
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
      'GB': '🇬🇧',
      'US': '🇺🇸',
      'TR': '🇹🇷',
    };
    final hostLine = room.announcement.trim().isNotEmpty
        ? room.announcement.trim()
        : room.hostLine.isNotEmpty
        ? room.hostLine
        : 'Welcome everyone';
    final radius = BorderRadius.circular(AppTheme.radiusLg);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 5, 16, 5),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: () => _join(context, state),
          onLongPress: () => _togglePin(context),
          borderRadius: radius,
          child: Ink(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.card.withValues(alpha: 0.94),
              border: Border.all(
                color: AppTheme.gold.withValues(alpha: pinned ? 0.95 : 0.55),
                width: pinned ? 1.8 : 1.2,
              ),
              borderRadius: radius,
              boxShadow: AppTheme.cardShadow,
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(width: 68, child: _cover(host, height: 68)),
                ),
                const SizedBox(width: 12),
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
                              style: AppTheme.display(16, color: Colors.white),
                            ),
                          ),
                          if (pinned) ...[
                            const SizedBox(width: 6),
                            _pinnedBadge(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            flags[host.country] ?? '🌍',
                            style: const TextStyle(fontSize: 13),
                          ),
                          _livePill(),
                          _modePill(),
                          Text(
                            'Room:${room.displayRoomId}',
                            style: AppTheme.body(
                              12,
                              weight: FontWeight.w700,
                              color: AppTheme.gold2,
                            ),
                          ),
                          if (room.hostUid.isNotEmpty)
                            LiveProfileTags(
                              uid: room.hostUid,
                              tags: const ['Host'],
                              compact: true,
                              alignment: WrapAlignment.start,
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
                    ProPill(
                      label: state.formatNumber(room.online),
                      icon: Icons.local_fire_department,
                      gradient: AppTheme.festiveGradient,
                      textColor: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    _joinButton(context, state),
                    const SizedBox(height: 6),
                    _pinButton(
                      context,
                      state.isGlobalManager
                          ? state.isRoomGloballyPinned(room.id)
                          : state.isRoomPinnedByMe(room.id),
                      globalPin: state.isGlobalManager,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
