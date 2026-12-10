import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../community/community_screen.dart';
import '../profile/user_profile_screen.dart';

class MomentsScreen extends StatelessWidget {
  const MomentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moments'),
        actions: [
          IconButton(
            tooltip: 'Community',
            icon: const Icon(Icons.diversity_3),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CommunityScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.gold,
        foregroundColor: AppTheme.darkText,
        onPressed: () => _createMoment(context, state),
        icon: const Icon(Icons.add),
        label: const Text(
          'New moment',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: state.moments.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: 52,
                      color: AppTheme.gold,
                    ),
                    const SizedBox(height: 12),
                    Text('No moments yet', style: AppTheme.display(18)),
                    const SizedBox(height: 4),
                    Text(
                      'Share your first moment with the Zomeo community.',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: state.moments.length,
              itemBuilder: (context, i) {
                final moment = state.moments[i];
                final user = state.userById(moment.userId);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: moment.userId == 0
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => UserProfileScreen(
                                        userId: moment.userId,
                                      ),
                                    ),
                                  ),
                            borderRadius: BorderRadius.circular(999),
                            child: AvatarWidget(user: user, size: 44),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        user.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTheme.body(
                                          15,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _pill('Lv ${user.level}', AppTheme.ok),
                                    const SizedBox(width: 4),
                                    _pill('Gold', AppTheme.gold),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  moment.timeAgo,
                                  style: AppTheme.body(
                                    12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(moment.text, style: AppTheme.body(14)),
                      if (moment.hasImage) ...[
                        const SizedBox(height: 10),
                        Container(
                          height: 180,
                          width: double.infinity,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: moment.imageColors
                                  .map((c) => Color(c))
                                  .toList(),
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            user.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 48,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          _action(
                            moment.liked
                                ? Icons.favorite
                                : Icons.favorite_border,
                            '${moment.likes}',
                            moment.liked ? AppTheme.err : AppTheme.muted,
                            () => state.toggleMomentLike(i),
                          ),
                          const SizedBox(width: 20),
                          _action(
                            Icons.chat_bubble_outline,
                            '${moment.comments}',
                            AppTheme.muted,
                            () => _comments(context, state, i),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'Share moment',
                            icon: const Icon(
                              Icons.share_outlined,
                              color: AppTheme.muted,
                            ),
                            onPressed: () => _share(context, i),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _action(IconData icon, String count, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 4),
            Text(count, style: AppTheme.body(13, color: AppTheme.muted)),
          ],
        ),
      ),
    );
  }

  Future<void> _sheet(BuildContext context, Widget child) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  void _createMoment(BuildContext context, AppState state) {
    var text = '';
    String? error;
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New moment', style: AppTheme.display(20)),
              const SizedBox(height: 4),
              Text(
                'Share an update with your followers.',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(height: 16),
              TextField(
                minLines: 3,
                maxLines: 6,
                maxLength: 280,
                decoration: InputDecoration(
                  hintText: 'What is happening?',
                  errorText: error,
                ),
                onChanged: (value) => text = value,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Post moment',
                  onPressed: () {
                    if (text.trim().isEmpty) {
                      setSheetState(() => error = 'Write something first.');
                      return;
                    }
                    state.addMoment(text.trim());
                    Navigator.of(sheetContext).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Moment posted')),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _comments(BuildContext context, AppState state, int index) {
    final comments = <Map<String, String>>[
      {
        'name': state.users[(index + 2) % state.users.length].name,
        'text': 'Boht khoobsurat moment hai.',
      },
      {
        'name': state.users[(index + 5) % state.users.length].name,
        'text': 'Love this energy!',
      },
      {
        'name': state.users[(index + 8) % state.users.length].name,
        'text': 'See you in the room tonight.',
      },
    ];
    final controller = TextEditingController();
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Comments', style: AppTheme.display(20)),
              const SizedBox(height: 14),
              for (final comment in comments)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const CircleAvatar(
                        radius: 18,
                        backgroundColor: AppTheme.champagne,
                        child: Icon(
                          Icons.person,
                          size: 18,
                          color: AppTheme.darkGold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              comment['name']!,
                              style: AppTheme.body(14, weight: FontWeight.w700),
                            ),
                            Text(
                              comment['text']!,
                              style: AppTheme.body(13, color: AppTheme.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Add a comment',
                      ),
                      textInputAction: TextInputAction.send,
                      controller: controller,
                      onSubmitted: (_) {
                        if (controller.text.trim().isEmpty) return;
                        comments.add({
                          'name': state.me.name,
                          'text': controller.text.trim(),
                        });
                        state.addMomentComment(index);
                        controller.clear();
                        setSheetState(() {});
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  GoldButton(
                    label: 'Send',
                    small: true,
                    onPressed: () {
                      if (controller.text.trim().isEmpty) return;
                      comments.add({
                        'name': state.me.name,
                        'text': controller.text.trim(),
                      });
                      state.addMomentComment(index);
                      controller.clear();
                      setSheetState(() {});
                    },
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ).whenComplete(controller.dispose);
  }

  void _share(BuildContext context, int index) {
    final link = 'https://zomeo.app/moments/$index';
    _sheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Share moment', style: AppTheme.display(20)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card2,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              link,
              style: AppTheme.body(14, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GoldButton(
              label: 'Copy link',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (!context.mounted) return;
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Moment link copied')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
