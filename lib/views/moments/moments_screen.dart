import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';

class MomentsScreen extends StatelessWidget {
  const MomentsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Moments')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: state.moments.length,
        itemBuilder: (context, i) {
          final m = state.moments[i];
          final user = state.userById(m.userId);
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(16), boxShadow: AppTheme.cardShadow),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AvatarWidget(user: user, size: 44),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(user.name, style: AppTheme.body(15, weight: FontWeight.w700)),
                              const SizedBox(width: 6),
                              _pill('Lv ${user.level}', AppTheme.ok),
                              const SizedBox(width: 4),
                              _pill('Gold', AppTheme.gold),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(m.timeAgo, style: AppTheme.body(12, color: AppTheme.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(m.text, style: AppTheme.body(14)),
                if (m.hasImage) ...[
                  const SizedBox(height: 10),
                  Container(
                    height: 180,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: m.imageColors.map((c) => Color(c)).toList(), begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(user.initials, style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.w800)),
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  children: [
                    _action(context, m.liked ? Icons.favorite : Icons.favorite_border, '${m.likes}', m.liked ? AppTheme.err : AppTheme.muted, () => state.toggleMomentLike(i)),
                    const SizedBox(width: 20),
                    _action(context, Icons.chat_bubble_outline, '${m.comments}', AppTheme.muted, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Comments coming soon')))),
                    const Spacer(),
                    IconButton(icon: const Icon(Icons.share_outlined, color: AppTheme.muted), onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Share coming soon')))),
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
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
      child: Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
    );
  }

  Widget _action(BuildContext context, IconData icon, String count, Color color, VoidCallback onTap) {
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
}
