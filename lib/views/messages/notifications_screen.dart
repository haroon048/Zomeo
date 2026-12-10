import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Updates'),
      ),
      body: profile == null
          ? _empty('Sign in to see notifications.')
          : StreamBuilder<List<AppNotification>>(
              stream: state.phase2Service.notificationsStream(profile.uid),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _empty(
                    'Notifications could not load. Check internet and Firestore rules.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.gold),
                  );
                }
                final items = snapshot.data!;
                if (items.isEmpty) {
                  return _empty(
                    'No notifications yet. Follows, likes, comments and messages will appear here.',
                  );
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (items.any((item) => !item.read))
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () async {
                            try {
                              await state.phase2Service
                                  .markAllNotificationsRead(profile.uid, items);
                            } catch (_) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Notifications could not update.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                          child: const Text('Mark all read'),
                        ),
                      ),
                    ...items.map(
                      (item) => Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: item.read ? AppTheme.card : AppTheme.card2,
                          border: Border.all(
                            color: item.read ? AppTheme.line : AppTheme.gold,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            leading: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: AppTheme.gold.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                _iconFor(item.type),
                                color: AppTheme.gold,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: AppTheme.body(
                                14,
                                weight: item.read
                                    ? FontWeight.w600
                                    : FontWeight.w800,
                              ),
                            ),
                            subtitle: Text(
                              item.body,
                              style: AppTheme.body(12, color: AppTheme.muted),
                            ),
                            trailing: item.read
                                ? null
                                : Container(
                                    width: 9,
                                    height: 9,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.err,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                            onTap: item.read
                                ? null
                                : () =>
                                      state.phase2Service.markNotificationRead(
                                        profile.uid,
                                        item.id,
                                      ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'follow':
        return Icons.person_add;
      case 'moment_like':
        return Icons.favorite;
      case 'moment_comment':
        return Icons.chat_bubble;
      case 'private_message':
        return Icons.message;
      case 'family_join':
      case 'family_summon':
        return Icons.shield;
      default:
        return Icons.notifications;
    }
  }

  Widget _empty(String text) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.notifications_none,
              size: 52,
              color: AppTheme.gold,
            ),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}
