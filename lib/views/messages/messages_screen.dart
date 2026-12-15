import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/private_chat.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/pro_widgets.dart';
import 'chat_screen.dart';
import 'notifications_screen.dart';
import 'team_contacts_screen.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      body: ProBackground(
        child: SafeArea(
          child: Column(
            children: [
              ProGradientHeader(
                title: 'Message',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _headerAction(
                      tooltip: 'Team contacts',
                      icon: Icons.contacts_outlined,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TeamContactsScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _headerAction(
                      tooltip: 'Notifications',
                      icon: Icons.notifications_none,
                      badgeCount: state.unreadNotifications,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final horizontal = constraints.maxWidth > 672
                        ? (constraints.maxWidth - 640) / 2
                        : AppTheme.pagePadding;
                    return ListView(
                      padding: EdgeInsets.fromLTRB(
                        horizontal,
                        14,
                        horizontal,
                        24,
                      ),
                      children: [
                        _tile(
                          leading: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: AppTheme.goldGradient,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.8),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.gold.withValues(alpha: 0.32),
                                  blurRadius: 12,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Text(
                              'Z',
                              style: AppTheme.display(
                                22,
                              ).copyWith(color: AppTheme.darkText),
                            ),
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Zomeo Team',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    15,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const ProPill(label: 'Official'),
                            ],
                          ),
                          subtitle: state.unreadNotifications > 0
                              ? '${state.unreadNotifications} unread notifications'
                              : 'Notifications and account updates',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const NotificationsScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _tile(
                          leading: const ProIconBadge(
                            icon: Icons.support_agent,
                            size: 48,
                          ),
                          title: Text(
                            'Team contacts',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(15, weight: FontWeight.w700),
                          ),
                          subtitle: 'Support, host, agency and safety teams',
                          trailing: const Icon(
                            Icons.chevron_right,
                            color: AppTheme.muted,
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TeamContactsScreen(),
                            ),
                          ),
                        ),
                        const ProSectionHeader(
                          title: 'Chats',
                          icon: Icons.chat_bubble_outline,
                        ),
                        if (profile == null)
                          _empty('Sign in to see private chats.')
                        else
                          StreamBuilder<List<PrivateChat>>(
                            stream: state.phase2Service.privateChatsStream(
                              profile.uid,
                            ),
                            builder: (context, snapshot) {
                              if (snapshot.hasError) {
                                return _empty(
                                  'Chats could not load. Check internet and Firestore rules.',
                                );
                              }
                              if (!snapshot.hasData) {
                                return const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 28),
                                  child: ProLoading(),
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
                                    .map((chat) => _chatTile(context, chat))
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
      ),
    );
  }

  Widget _headerAction({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
    int badgeCount = 0,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: IconButton(
            tooltip: tooltip,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 42, height: 42),
            icon: Icon(icon, color: Colors.white, size: 22),
            onPressed: onPressed,
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            right: -5,
            top: -5,
            child: IgnorePointer(child: _countBadge(badgeCount)),
          ),
      ],
    );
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
        '$count',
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
    return ProEmptyState(
      icon: Icons.chat_bubble_outline,
      title: text,
      compact: true,
    );
  }

  Widget _tile({
    required Widget leading,
    required Widget title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return ProCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                title,
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
  }

  Widget _chatTile(BuildContext context, PrivateChat chat) {
    final user = AppUser(
      id: 0,
      uid: chat.otherUid,
      name: chat.otherName,
      level: 1,
      country: 'PK',
      bio: '',
      avatarUrl: chat.otherAvatarUrl,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ProCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        child: Row(
          children: [
            AvatarWidget(user: user, size: 46, ring: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    chat.otherName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(15, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    chat.lastMessage,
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
            const SizedBox(width: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 76),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _dateLabel(chat.lastMessageAt),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      11,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                  if (chat.unreadCount > 0) ...[
                    const SizedBox(height: 5),
                    _countBadge(chat.unreadCount),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _dateLabel(DateTime? time) {
    if (time == null) return '';
    final now = DateTime.now();
    if (time.year == now.year &&
        time.month == now.month &&
        time.day == now.day) {
      final hour = time.hour.toString().padLeft(2, '0');
      final minute = time.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    return '${time.day}/${time.month}/${time.year}';
  }
}
