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
        child: SizedBox(
          height: 62,
          child: Stack(
            children: [
              Positioned(
                left: -30,
                top: -34,
                child: Container(
                  width: 150,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(80),
                  ),
                ),
              ),
              Positioned(
                right: -20,
                bottom: -42,
                child: Container(
                  width: 180,
                  height: 76,
                  decoration: BoxDecoration(
                    color: AppTheme.deepRed.withValues(alpha: 0.28),
                    borderRadius: BorderRadius.circular(90),
                  ),
                ),
              ),
              Row(
                children: [
                  _navItem(0, 'Home', Icons.home_work_outlined),
                  _navItem(1, 'Game', Icons.sports_esports),
                  _navItem(2, 'Message', Icons.mail),
                  _navItem(3, 'Me', Icons.person),
                ],
              ),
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
          child: Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: selected ? 46 : 42,
                  height: selected ? 46 : 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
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
                    size: selected ? 29 : 27,
                  ),
                ),
                if (i == 2 && unread > 0)
                  Positioned(
                    top: -3,
                    right: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF2E88),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white),
                      ),
                      child: Text(
                        '$unread',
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
          ),
        ),
      ),
    );
  }
}
