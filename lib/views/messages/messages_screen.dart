import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/private_chat.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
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
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          children: [
            Row(
              children: [
                Expanded(child: Text('Message', style: AppTheme.display(24))),
                IconButton(
                  tooltip: 'Team contacts',
                  icon: const Icon(Icons.contacts_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TeamContactsScreen(),
                    ),
                  ),
                ),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: 'Notifications',
                      icon: const Icon(Icons.notifications_none),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                    ),
                    if (state.unreadNotifications > 0)
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.err,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${state.unreadNotifications}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            _tile(
              leading: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  shape: BoxShape.circle,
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
                      style: AppTheme.body(15, weight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'Official',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkText,
                      ),
                    ),
                  ),
                ],
              ),
              subtitle: state.unreadNotifications > 0
                  ? '${state.unreadNotifications} unread notifications'
                  : 'Notifications and account updates',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              ),
            ),
            const SizedBox(height: 12),
            _tile(
              leading: const Icon(Icons.support_agent, color: AppTheme.gold),
              title: Text(
                'Team contacts',
                style: AppTheme.body(15, weight: FontWeight.w700),
              ),
              subtitle: 'Support, host, agency and safety teams',
              trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TeamContactsScreen()),
              ),
            ),
            const SizedBox(height: 16),
            Text('Chats', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            if (profile == null)
              _empty('Sign in to see private chats.')
            else
              StreamBuilder<List<PrivateChat>>(
                stream: state.phase2Service.privateChatsStream(profile.uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _empty(
                      'Chats could not load. Check internet and Firestore rules.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: CircularProgressIndicator(color: AppTheme.gold),
                      ),
                    );
                  }
                  final chats = snapshot.data!
                      .where(
                        (chat) => !state.blockedUids.contains(chat.otherUid),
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
        ),
      ),
    );
  }

  Widget _empty(String text) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          const Icon(Icons.chat_bubble, size: 40, color: AppTheme.gold),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTheme.body(13, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }

  Widget _tile({
    required Widget leading,
    required Widget title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: leading,
          title: title,
          subtitle: Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          trailing: trailing,
          onTap: onTap,
        ),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(14),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: AvatarWidget(user: user, size: 44),
          title: Text(
            chat.otherName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(14, weight: FontWeight.w700),
          ),
          subtitle: Text(
            chat.lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _dateLabel(chat.lastMessageAt),
                style: AppTheme.body(11, color: AppTheme.muted),
              ),
              if (chat.unreadCount > 0) ...[
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.err,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${chat.unreadCount}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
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
