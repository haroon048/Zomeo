import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/social_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import 'user_profile_screen.dart';

class FollowsScreen extends StatelessWidget {
  const FollowsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tab = state.followsTab == 'Followers' ? 'Fans' : 'Following';
    final uids = state.followsTab == 'Following'
        ? state.followingUids.toList()
        : state.followerUids.toList();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Connections'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['Following', 'Fans'].map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 18),
                  child: InkWell(
                    onTap: () =>
                        state.setFollowsTab(t == 'Fans' ? 'Followers' : t),
                    child: Column(
                      children: [
                        Text(
                          t,
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w700,
                            color: tab == t ? AppTheme.gold : AppTheme.muted,
                          ),
                        ),
                        Container(
                          height: 2,
                          width: 40,
                          margin: const EdgeInsets.only(top: 4),
                          color: tab == t ? AppTheme.gold : Colors.transparent,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: uids.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(36),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.people,
                          size: 56,
                          color: AppTheme.gold,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          tab == 'Fans'
                              ? 'No fans yet'
                              : 'Not following anyone',
                          style: AppTheme.display(16),
                        ),
                        Text(
                          'Find hosts in rooms and follow them.',
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  )
                : FutureBuilder<List<UserProfile>>(
                    future: SocialService().profilesByIds(uids),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text('Connections could not load.'),
                        );
                      }
                      final profiles = snapshot.data ?? [];
                      return ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: profiles.map((profile) {
                          final user = AppUser(
                            id: profile.uid.hashCode.abs() % 100000,
                            uid: profile.uid,
                            name: profile.nickname,
                            level: profile.level,
                            country: profile.country,
                            bio: profile.bio,
                            avatarUrl: profile.avatarUrl,
                            avatarPreset: profile.avatarPreset,
                          );
                          final isFollowing = state.followingUids.contains(
                            profile.uid,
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
                                  profile.nickname,
                                  style: AppTheme.body(
                                    14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  profile.bio,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                                trailing: GoldButton(
                                  label: isFollowing ? 'Following' : 'Follow',
                                  small: true,
                                  ghost: isFollowing,
                                  onPressed: () async {
                                    try {
                                      await state.toggleFollowUid(profile.uid);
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
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => UserProfileScreen(
                                      userId: user.id,
                                      profile: profile,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
