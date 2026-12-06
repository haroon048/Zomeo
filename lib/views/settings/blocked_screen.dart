import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';

class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final ids = state.blocked.toList();
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Blocked users')),
      body: ids.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(36),
              child: Column(
                children: [
                  const Icon(Icons.shield, size: 56, color: AppTheme.gold),
                  const SizedBox(height: 12),
                  Text('No blocked users', style: AppTheme.display(16)),
                  Text('People you block cannot message you or see your rooms.', style: AppTheme.body(13, color: AppTheme.muted), textAlign: TextAlign.center),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: ids.map((id) {
                final u = state.userById(id);
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                  child: Material(color: Colors.transparent, child: ListTile(
                    leading: AvatarWidget(user: u, size: 40),
                    title: Text(u.name, style: AppTheme.body(14, weight: FontWeight.w700)),
                    trailing: GoldButton(
                      label: 'Unblock',
                      small: true,
                      ghost: true,
                      onPressed: () {
                        state.unblockUser(id);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unblocked')));
                      },
                    ),
                  )),
                );
              }).toList(),
            ),
    );
  }
}
