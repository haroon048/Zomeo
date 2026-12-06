import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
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
    final ids = state.followsTab == 'Following' ? state.following.toList() : [1, 3, 7, 9, 11];
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Connections')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: ['Following', 'Fans'].map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 18),
                  child: InkWell(
                    onTap: () => state.setFollowsTab(t == 'Fans' ? 'Followers' : t),
                    child: Column(
                      children: [
                        Text(t, style: AppTheme.body(14, weight: FontWeight.w700, color: tab == t ? AppTheme.gold : AppTheme.muted)),
                        Container(height: 2, width: 40, margin: const EdgeInsets.only(top: 4), color: tab == t ? AppTheme.gold : Colors.transparent),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ids.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(36),
                    child: Column(
                      children: [
                        const Icon(Icons.people, size: 56, color: AppTheme.gold),
                        const SizedBox(height: 12),
                        Text('Not following anyone', style: AppTheme.display(16)),
                        Text('Find hosts in rooms and follow them.', style: AppTheme.body(13, color: AppTheme.muted)),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: ids.map((id) {
                      final u = state.userById(id);
                      final isFollowing = state.following.contains(id);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                        child: Material(color: Colors.transparent, child: ListTile(
                          leading: AvatarWidget(user: u, size: 44),
                          title: Text(u.name, style: AppTheme.body(14, weight: FontWeight.w700)),
                          subtitle: Text(u.bio, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.body(12, color: AppTheme.muted)),
                          trailing: GoldButton(label: isFollowing ? 'Following' : 'Follow', small: true, ghost: isFollowing, onPressed: () => state.toggleFollow(id)),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserProfileScreen(userId: id))),
                        )),
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
    );
  }
}
