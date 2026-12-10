import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../messages/chat_screen.dart';
import '../family/family_screen.dart';
import '../room/gift_sheet.dart';

class UserProfileScreen extends StatelessWidget {
  final int userId;
  const UserProfileScreen({super.key, required this.userId});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.userById(userId);
    final following = state.following.contains(userId);
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 48, 16, 24),
              decoration: const BoxDecoration(
                gradient: AppTheme.headerGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -20,
                    right: 20,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.arrow_back,
                              color: Colors.white,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(
                              Icons.more_vert,
                              color: Colors.white,
                            ),
                            onPressed: () => _menu(context, state, userId),
                          ),
                        ],
                      ),
                      AvatarWidget(user: user, size: 92, ring: true),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            user.name,
                            style: AppTheme.display(
                              24,
                            ).copyWith(color: Colors.white),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppTheme.goldGradient,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Lv ${user.level}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.darkText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID ${70000 + user.id * 137} - ${user.country}',
                        style: AppTheme.body(
                          12,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        user.bio,
                        style: AppTheme.body(
                          13,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      _stat(
                        state.formatNumber(1200 + user.id * 311),
                        'Followers',
                      ),
                      _stat('${80 + user.id * 7}', 'Following'),
                      _stat(
                        state.formatNumber(3000 + user.level * 140),
                        'Gifts',
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF4A2F00),
                          Color(0xFFB8860B),
                          Color(0xFF7A1E46),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.shield, color: AppTheme.gold2),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sweet Family  •  Clan Lv 8',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  14,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const FamilyScreen(),
                                ),
                              ),
                              child: const Text(
                                'View clan',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'CP / relation badge appears here after both users accept.',
                          style: AppTheme.body(
                            12,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: GoldButton(
                            label: state.cpInvites.contains(userId)
                                ? 'CP invite sent'
                                : 'Invite for CP',
                            ghost: true,
                            onPressed: () {
                              state.toggleCpInvite(userId);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    state.cpInvites.contains(userId)
                                        ? 'CP invite saved locally'
                                        : 'CP invite removed',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: GoldButton(
                          label: following ? 'Following' : 'Follow',
                          ghost: following,
                          onPressed: () {
                            state.toggleFollow(userId);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  following
                                      ? 'Unfollowed'
                                      : 'Following ${user.name}',
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GoldButton(
                          label: 'Message',
                          ghost: true,
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(userId: userId),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: GoldButton(
                      label: 'Send a gift',
                      ghost: true,
                      onPressed: () => showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (_) => GiftSheet(targetId: userId),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.card,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          children: [
            Text(value, style: AppTheme.display(17)),
            Text(label, style: AppTheme.body(12, color: AppTheme.muted)),
          ],
        ),
      ),
    );
  }

  void _menu(BuildContext context, AppState state, int id) {
    final user = state.userById(id);
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.flag, color: AppTheme.err),
              title: const Text(
                'Report',
                style: TextStyle(color: AppTheme.err),
              ),
              onTap: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Report sent. Thanks for keeping Zomeo safe.',
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield, color: AppTheme.err),
              title: const Text('Block', style: TextStyle(color: AppTheme.err)),
              onTap: () {
                Navigator.of(context).pop();
                state.blockUser(id);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('${user.name} blocked')));
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
