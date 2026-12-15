import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class BottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onCreate;
  final int unread;
  const BottomNav({
    super.key,
    required this.index,
    required this.onTap,
    required this.onCreate,
    this.unread = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.festiveNavGradient,
        border: Border(top: BorderSide(color: Color(0xFFFFD54F), width: 2)),
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 4),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _navItem(0, 'Home', Icons.home_work_outlined),
              _navItem(1, 'Game', Icons.sports_esports),
              _navItem(2, 'Message', Icons.mail),
              _navItem(3, 'Me', Icons.person),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, String label, IconData icon) {
    final selected = index == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => onTap(i),
          onLongPress: i == 0 ? onCreate : null,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Fixed-size slot: selecting a tab never shifts the
                    // neighbouring items or the label below.
                    Container(
                      width: 54,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: selected
                            ? AppTheme.deepRed.withValues(alpha: 0.38)
                            : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? const Color(0xFFFFD54F)
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        icon,
                        color: selected
                            ? const Color(0xFFFFE082)
                            : const Color(0xFFFFD54F),
                        size: 26,
                      ),
                    ),
                    if (i == 2 && unread > 0)
                      Positioned(
                        top: -5,
                        right: -2,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF2E88),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white),
                          ),
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            maxLines: 1,
                            style: AppTheme.body(
                              9,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                SizedBox(
                  height: 15,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        11,
                        weight: selected ? FontWeight.w800 : FontWeight.w700,
                        color: selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
