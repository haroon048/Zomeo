import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_notification.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Updates'),
      ),
      body: ProBackground(
        child: profile == null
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
                    return const ProLoading();
                  }
                  final items = snapshot.data!;
                  if (items.isEmpty) {
                    return _empty(
                      'No notifications yet. Follows, likes, comments and messages will appear here.',
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final horizontal = constraints.maxWidth > 672
                          ? (constraints.maxWidth - 640) / 2
                          : AppTheme.pagePadding;
                      return ListView(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          8,
                          horizontal,
                          24,
                        ),
                        children: [
                          if (items.any((item) => !item.read))
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: () async {
                                  try {
                                    await state.phase2Service
                                        .markAllNotificationsRead(
                                          profile.uid,
                                          items,
                                        );
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Notifications could not update.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                icon: const Icon(Icons.done_all, size: 18),
                                label: const Text('Mark all read'),
                              ),
                            ),
                          ...items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: ProCard(
                                color: item.read
                                    ? AppTheme.card
                                    : const Color(0xFFF3EEFF),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 13,
                                ),
                                onTap: item.read
                                    ? null
                                    : () => state.phase2Service
                                          .markNotificationRead(
                                            profile.uid,
                                            item.id,
                                          ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ProIconBadge(
                                      icon: _iconFor(item.type),
                                      size: 44,
                                      gradient: item.read
                                          ? AppTheme.goldGradient
                                          : AppTheme.brandGradient,
                                      iconColor: item.read
                                          ? AppTheme.darkText
                                          : Colors.white,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.body(
                                              14.5,
                                              weight: item.read
                                                  ? FontWeight.w700
                                                  : FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            item.body,
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTheme.body(
                                              12.5,
                                              weight: FontWeight.w600,
                                              color: AppTheme.muted,
                                            ).copyWith(height: 1.3),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (!item.read) ...[
                                      const SizedBox(width: 10),
                                      Container(
                                        width: 10,
                                        height: 10,
                                        margin: const EdgeInsets.only(top: 5),
                                        decoration: BoxDecoration(
                                          color: AppTheme.err,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppTheme.err.withValues(
                                                alpha: 0.35,
                                              ),
                                              blurRadius: 6,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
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
    // Scroll-safe so the card can never overflow on short screens at
    // large text scales.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: ProEmptyState(icon: Icons.notifications_none, title: text),
        ),
      ),
    );
  }
}
