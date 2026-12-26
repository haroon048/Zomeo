import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/private_chat.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/pro_widgets.dart';
import 'chat_screen.dart';
import 'notifications_screen.dart';
import 'team_contacts_screen.dart';

/// Ayome-style message list: festive orange header with a golden Team
/// button, the official team pinned on a cream row, then flat chat rows
/// with decorated names, previews and right-aligned time/date.
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  Stream<List<PrivateChat>>? _chatsStream;
  String? _chatsUid;

  Stream<List<PrivateChat>> _streamFor(AppState state, String uid) {
    // Cache the stream: creating a new one on every rebuild makes
    // StreamBuilder resubscribe and flash the loading indicator forever
    // (AppState notifies often, e.g. room heartbeat / wallet updates).
    if (_chatsStream == null || _chatsUid != uid) {
      _chatsUid = uid;
      _chatsStream = state.phase2Service.privateChatsStream(uid);
    }
    return _chatsStream!;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: Column(
          children: [
            _header(context, state),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontal = constraints.maxWidth > 672
                      ? (constraints.maxWidth - 640) / 2
                      : 0.0;
                  return ListView(
                    padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, 96),
                    children: [
                      _officialRow(context, state),
                      if (profile == null)
                        _empty('Sign in to see private chats.')
                      else
                        StreamBuilder<List<PrivateChat>>(
                          stream: _streamFor(state, profile.uid),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return _empty(
                                'Chats could not load. Please check your internet connection and try again.',
                              );
                            }
                            if (!snapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 36),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppTheme.orange,
                                  ),
                                ),
                              );
                            }
                            final chats = snapshot.data!
                                .where(
                                  (chat) => !state.blockedUids.contains(
                                    chat.otherUid,
                                  ),
                                )
                                .toList();
                            if (chats.isEmpty) {
                              return _empty(
                                'No private chats yet. Open a real user profile and tap Message.',
                              );
                            }
                            return Column(
                              children: chats
                                  .map((chat) => _chatRow(context, chat))
                                  .toList(),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppState state) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF7A0E18).withValues(alpha: 0.72),
            const Color(0xFF3D0A10).withValues(alpha: 0.55),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: AppTheme.gold.withValues(alpha: 0.45)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 18),
          child: Row(
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Message',
                    maxLines: 1,
                    style: AppTheme.display(
                      30,
                    ).copyWith(color: AppTheme.champagne),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Golden Team button, Ayome style.
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TeamContactsScreen(),
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE8B923), Color(0xFFC98F0A)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFFE9A8),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people, size: 18, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          'Team',
                          style: AppTheme.body(
                            15,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(
                    tooltip: 'Notifications',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 40,
                      height: 40,
                    ),
                    icon: const Icon(
                      Icons.castle_outlined,
                      size: 26,
                      color: Color(0xFF3A2A1A),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const NotificationsScreen(),
                      ),
                    ),
                  ),
                  if (state.unreadNotifications > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: _countBadge(state.unreadNotifications),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _officialRow(BuildContext context, AppState state) {
    return Material(
      color: const Color(0xFF2B0B10).withValues(alpha: 0.72),
      child: InkWell(
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: const RadialGradient(
                    colors: [Color(0xFF3A2A12), Color(0xFF120B02)],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.gold, width: 2.5),
                ),
                child: Text(
                  'Z',
                  style: AppTheme.display(26).copyWith(color: AppTheme.gold2),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Mini Voice Party Team',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(17, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.gold.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.verified,
                                size: 12,
                                color: Color(0xFFB97A0A),
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Official',
                                style: AppTheme.body(
                                  11,
                                  weight: FontWeight.w700,
                                  color: AppTheme.gold2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.unreadNotifications > 0
                          ? '${state.unreadNotifications} unread notifications'
                          : 'Notifications and account updates',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(14, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              if (state.unreadNotifications > 0)
                _countBadge(state.unreadNotifications),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chatRow(BuildContext context, PrivateChat chat) {
    final user = AppUser(
      id: 0,
      uid: chat.otherUid,
      name: chat.otherName,
      level: 1,
      country: 'PK',
      bio: '',
      avatarUrl: chat.otherAvatarUrl,
    );
    return Material(
      color: const Color(0xFF180307).withValues(alpha: 0.45),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(
              profile: UserProfile(
                uid: chat.otherUid,
                email: '',
                nickname: chat.otherName,
                gender: '',
                country: 'PK',
                level: 1,
                bio: '',
                isAnonymous: false,
                avatarUrl: chat.otherAvatarUrl,
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              LiveProfileAvatar(
                uid: chat.otherUid,
                fallback: user,
                size: 50,
                framed: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat.otherName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(17, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      previewLabel(chat.lastMessage),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        14,
                        color: chat.unreadCount > 0
                            ? AppTheme.text
                            : AppTheme.muted,
                        weight: chat.unreadCount > 0
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    dateLabel(chat.lastMessageAt),
                    maxLines: 1,
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                  if (chat.unreadCount > 0) ...[
                    const SizedBox(height: 6),
                    _countBadge(chat.unreadCount),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ayome-style preview: photos and gifts get bracket labels.
  static String previewLabel(String lastMessage) {
    final text = lastMessage.trim();
    if (text.isEmpty || text == 'Photo' || text == '[Image]') {
      return '[Image]';
    }
    if (text.startsWith('[Gift') || text.toLowerCase().contains('gift')) {
      return '[Gift received]';
    }
    return text;
  }

  /// Today shows H:mm, older shows yyyy-M-d, like Ayome.
  static String dateLabel(DateTime? time) {
    if (time == null) return '';
    final now = DateTime.now();
    if (time.year == now.year &&
        time.month == now.month &&
        time.day == now.day) {
      return '${time.hour}:${time.minute.toString().padLeft(2, '0')}';
    }
    return '${time.year}-${time.month}-${time.day}';
  }

  Widget _countBadge(int count) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.err,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        textAlign: TextAlign.center,
        maxLines: 1,
        style: AppTheme.body(
          10.5,
          weight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _empty(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        children: [
          const Icon(
            Icons.chat_bubble_outline,
            size: 52,
            color: Color(0xFFD8D2C4),
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTheme.body(14, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }
}
