import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import 'chat_screen.dart';
import 'notifications_screen.dart';
import 'team_contacts_screen.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final ids = state.lastMessages.keys
        .where((k) => !state.blocked.contains(k))
        .toList();
    const dates = {
      1: '2026-11-14',
      2: '2026-11-13',
      3: '2026-10-10',
      5: '2026-10-10',
    };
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
                IconButton(
                  tooltip: 'Notifications',
                  icon: const Icon(Icons.notifications_none),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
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
                  title: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        Text(
                          'Zomeo Team',
                          maxLines: 1,
                          style: AppTheme.body(15, weight: FontWeight.w700),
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
                  ),
                  subtitle: Text(
                    'The avatar you uploaded has passed.',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  trailing: Text(
                    '2026-11-14',
                    style: AppTheme.body(11, color: AppTheme.muted),
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: const Icon(
                    Icons.support_agent,
                    color: AppTheme.gold,
                  ),
                  title: Text(
                    'Team contacts',
                    style: AppTheme.body(15, weight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Support, host, agency and safety teams',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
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
              ),
            ),
            const SizedBox(height: 16),
            Text('Chats', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            ...ids.map((id) {
              final u = state.userById(id);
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
                    leading: AvatarWidget(user: u, size: 44),
                    title: Text(
                      u.name,
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      state.lastMessages[id] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                    trailing: Text(
                      dates[id] ?? '',
                      style: AppTheme.body(11, color: AppTheme.muted),
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChatScreen(userId: id)),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Friend requests', style: AppTheme.display(16)),
                if (state.requests.isNotEmpty) ...[
                  const SizedBox(width: 8),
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
                      '${state.requests.length}',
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
            const SizedBox(height: 8),
            if (state.requests.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.chat_bubble,
                      size: 40,
                      color: AppTheme.gold,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No message requests',
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    Text(
                      'New requests from people you do not follow appear here.',
                      style: AppTheme.body(12, color: AppTheme.muted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...state.requests.map((id) {
                final u = state.userById(id);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Row(
                    children: [
                      AvatarWidget(user: u, size: 44),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(14, weight: FontWeight.w700),
                            ),
                            Text(
                              'wants to message you',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(12, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: Size.zero,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 8,
                                  ),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () {
                                  state.declineRequest(id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Request declined'),
                                    ),
                                  );
                                },
                                child: const Text(
                                  'Decline',
                                  style: TextStyle(color: AppTheme.muted),
                                ),
                              ),
                              GoldButton(
                                label: 'Accept',
                                small: true,
                                onPressed: () {
                                  state.acceptRequest(id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Request accepted'),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
