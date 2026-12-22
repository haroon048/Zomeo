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
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 2),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3D0A10), Color(0xFF180307)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: AppTheme.gold.withValues(alpha: 0.65),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              _item(0, 'Home', Icons.home),
              _item(1, 'Live', Icons.videocam_outlined, action: true),
              _item(2, 'Ranking', Icons.emoji_events, center: true),
              _item(3, 'Chat', Icons.chat_bubble_outline),
              _item(4, 'Profile', Icons.person_outline),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(
    int i,
    String label,
    IconData icon, {
    bool action = false,
    bool center = false,
  }) {
    final selected = !action && index == i;
    final color = selected || center
        ? AppTheme.gold2
        : AppTheme.champagne.withValues(alpha: 0.75);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => action ? onCreate() : onTap(i),
          onLongPress: i == 0 ? onCreate : null,
          borderRadius: BorderRadius.circular(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    width: center ? 52 : 46,
                    height: 46,
                    transform: Matrix4.translationValues(
                      0,
                      selected ? -6 : 0,
                      0,
                    ),
                    decoration: selected || center
                        ? BoxDecoration(
                            gradient: center
                                ? AppTheme.goldGradient
                                : AppTheme.festiveGradient,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppTheme.gold2.withValues(alpha: 0.9),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (center
                                            ? AppTheme.gold2
                                            : AppTheme.festiveRed)
                                        .withValues(alpha: 0.45),
                                blurRadius: 14,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          )
                        : null,
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: center ? 29 : 25,
                      color: center
                          ? AppTheme.darkText
                          : selected
                          ? Colors.white
                          : color,
                    ),
                  ),
                  if (i == 3 && unread > 0)
                    Positioned(
                      top: -6,
                      right: 0,
                      child: Container(
                        constraints: const BoxConstraints(
                          minWidth: 18,
                          minHeight: 18,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.festiveRed,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppTheme.gold2, width: 1.2),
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
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: AppTheme.body(
                  10.5,
                  weight: selected || center
                      ? FontWeight.w800
                      : FontWeight.w700,
                  color: selected || center ? AppTheme.gold2 : color,
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 18 : 0,
                height: 3,
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(
                  gradient: AppTheme.festiveGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
