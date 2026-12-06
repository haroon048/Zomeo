import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class GameCenterScreen extends StatelessWidget {
  const GameCenterScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Games')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: AppTheme.card2, shape: BoxShape.circle),
              child: const Icon(Icons.sports_esports, size: 36, color: AppTheme.gold),
            ),
            const SizedBox(height: 16),
            Text('Games', style: AppTheme.display(22)),
            const SizedBox(height: 6),
            Text('Games coming soon.', style: AppTheme.body(14, color: AppTheme.muted)),
          ],
        ),
      ),
    );
  }
}
