import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_user.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/social_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../messages/chat_screen.dart';
import '../room/room_screen.dart';
import '../family/family_screen.dart';

class UserProfileScreen extends StatelessWidget {
  final int userId;
  final UserProfile? profile;
  const UserProfileScreen({super.key, required this.userId, this.profile});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = profile == null
        ? state.userById(userId)
        : AppUser(
            id: userId,
            uid: profile!.uid,
            name: profile!.nickname,
            level: profile!.level,
            country: profile!.country,
            bio: profile!.bio,
            avatarUrl: profile!.avatarUrl,
            avatarPreset: profile!.avatarPreset,
          );
    final following = profile == null
        ? state.following.contains(userId)
        : state.followingUids.contains(profile!.uid);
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
                            onPressed: () => _menu(context, state, user),
                          ),
                        ],
                      ),
                      AvatarWidget(user: user, size: 92, ring: true),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.display(
                                24,
                              ).copyWith(color: Colors.white),
                            ),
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
                        profile == null
                            ? user.country
                            : '${user.country} - Lv ${user.level}',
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
                  if (profile == null)
                    Row(
                      children: [
                        Expanded(child: _stat('0', 'Followers')),
                        Expanded(child: _stat('0', 'Following')),
                        Expanded(child: _stat('0', 'Gifts')),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: StreamBuilder<int>(
                            stream: SocialService().followersCountStream(
                              profile!.uid,
                            ),
                            builder: (_, snapshot) =>
                                _stat('${snapshot.data ?? 0}', 'Followers'),
                          ),
                        ),
                        Expanded(
                          child: StreamBuilder<int>(
                            stream: SocialService().followingCountStream(
                              profile!.uid,
                            ),
                            builder: (_, snapshot) =>
                                _stat('${snapshot.data ?? 0}', 'Following'),
                          ),
                        ),
                        Expanded(child: _stat('${user.level}', 'Level')),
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
                                profile?.familyId == 'sweet-family'
                                    ? 'Sweet Family member'
                                    : 'Sweet Family',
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
                          'Open the family page to join, check in and see real members.',
                          style: AppTheme.body(
                            12,
                            color: Colors.white.withValues(alpha: 0.9),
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
                          onPressed:
                              profile != null && profile!.uid == state.authUid
                              ? null
                              : () async {
                                  try {
                                    if (profile == null) {
                                      state.toggleFollow(userId);
                                    } else {
                                      await state.toggleFollowUid(profile!.uid);
                                    }
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            following
                                                ? 'Unfollowed'
                                                : 'Following ${user.name}',
                                          ),
                                        ),
                                      );
                                    }
                                  } catch (_) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Follow update failed.',
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GoldButton(
                          label: 'Message',
                          ghost: true,
                          onPressed:
                              profile == null || profile!.uid == state.authUid
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        ChatScreen(profile: profile!),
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
                      label: 'Track — go to their room',
                      ghost: true,
                      onPressed:
                          profile == null || profile!.uid == state.authUid
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              final navigator = Navigator.of(context);
                              try {
                                final room = await state.roomService
                                    .findUserRoom(profile!.uid);
                                if (!context.mounted) return;
                                if (room == null) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '${user.name} abhi kisi room mein nahi hai.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                if (room.locked &&
                                    room.hostUid != state.authUid) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Ye room locked hai, host ki invite chahiye.',
                                      ),
                                    ),
                                  );
                                  return;
                                }
                                state.enterRoomModel(room);
                                if (state.currentRoom?.id == room.id) {
                                  navigator.push(
                                    MaterialPageRoute(
                                      builder: (_) => const RoomScreen(),
                                    ),
                                  );
                                } else {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        state.backendError ??
                                            'Room open nahi ho saka.',
                                      ),
                                    ),
                                  );
                                }
                              } catch (_) {
                                if (context.mounted) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text('Track nahi ho saka.'),
                                    ),
                                  );
                                }
                              }
                            },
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
    return Container(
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
    );
  }

  void _menu(BuildContext context, AppState state, AppUser user) {
    final me = state.myProfile;
    final target = profile;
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
              onTap: () async {
                Navigator.of(context).pop();
                if (me == null || target == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Open a real user profile to report.'),
                    ),
                  );
                  return;
                }
                try {
                  await state.phase2Service.report(
                    reporter: me,
                    targetType: 'user',
                    targetUid: target.uid,
                    targetId: target.uid,
                    reason: 'Inappropriate behavior',
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Report sent. Thanks for keeping Zomeo safe.',
                        ),
                      ),
                    );
                  }
                } catch (error) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          friendlyErrorText('Report could not send', error),
                        ),
                      ),
                    );
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.shield, color: AppTheme.err),
              title: const Text('Block', style: TextStyle(color: AppTheme.err)),
              onTap: () async {
                Navigator.of(context).pop();
                if (me == null || target == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Open a real user profile to block.'),
                    ),
                  );
                  return;
                }
                try {
                  await state.phase2Service.blockUser(me, target);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('${user.name} blocked')),
                    );
                    Navigator.of(context).pop();
                  }
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Block failed.')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
