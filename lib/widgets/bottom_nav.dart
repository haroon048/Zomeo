import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;
  final int unread;
  const BottomNav({super.key, required this.index, required this.onTap, required this.onCreate, this.unread = 0});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(0, 'Home', Icons.home),
          _navItem(1, 'Game', Icons.sports_esports),
          GestureDetector(
            onTap: onCreate,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                gradient: AppTheme.goldGradient,
                shape: BoxShape.circle,
                boxShadow: [BoxShadow(color: AppTheme.gold.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: const Icon(Icons.monetization_on, color: AppTheme.darkText, size: 28),
            ),
          ),
          _navItem(2, 'Message', Icons.chat_bubble),
          _navItem(3, 'Me', Icons.person),
        ],
      ),
    );
  }

  Widget _navItem(int i, String label, IconData icon) {
    final selected = index == i;
    return GestureDetector(
      onTap: () => onTap(i),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: selected ? AppTheme.gold : AppTheme.muted, size: 22),
              const SizedBox(height: 2),
              Text(label, style: AppTheme.body(10, weight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? AppTheme.gold : AppTheme.muted)),
            ],
          ),
          if (i == 2 && unread > 0)
            Positioned(
              top: -4,
              right: -8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(color: AppTheme.err, borderRadius: BorderRadius.circular(8)),
                child: Text('$unread', style: AppTheme.body(9, weight: FontWeight.w700, color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }
}
