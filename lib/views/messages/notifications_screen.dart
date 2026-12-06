import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final items = ['Weekly gift race starts today. Send a gift to enter.', 'Your check-in streak is at ${state.checkInDays} days.', 'Welcome to Zomeo. Say hi in a room.'];
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Updates')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: items.map((t) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
            child: Material(color: Colors.transparent, child: ListTile(
              leading: Container(width: 36, height: 36, decoration: BoxDecoration(color: AppTheme.gold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.notifications, color: AppTheme.gold)),
              title: Text(t, style: AppTheme.body(14)),
            )),
          );
        }).toList(),
      ),
    );
  }
}
