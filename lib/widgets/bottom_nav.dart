import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Dark red/gold bottom bar: Home, Game, Create,
/// Message, Me.
/// Create (index 2) is an action that opens the create-room sheet, never a
/// page, so it is never shown selected.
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
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
        child: Container(
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3D1016), Color(0xFF1E0509)],
            ),
            borderRadius: BorderRadius.circular(36),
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
              _item(0, 'Home', Icons.home_rounded),
              _item(1, 'Game', Icons.sports_esports_rounded),
              _item(2, 'Create', Icons.add_rounded, action: true),
              _item(3, 'Message', Icons.mail_rounded),
              _item(4, 'Me', Icons.person_rounded),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, String label, IconData icon, {bool action = false}) {
    final selected = !action && index == i;
    final raised = selected || action;
    final color = selected ? AppTheme.gold2 : AppTheme.muted;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => action ? onCreate() : onTap(i),
          borderRadius: BorderRadius.circular(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 46,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutBack,
                      width: raised ? 46 : 38,
                      height: raised ? 46 : 38,
                      transform: Matrix4.translationValues(
                        0,
                        raised ? -10 : 0,
                        0,
                      ),
                      decoration: raised
                          ? BoxDecoration(
                              gradient: AppTheme.goldGradient,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.gold2.withValues(alpha: 0.9),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.gold2.withValues(alpha: 0.55),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            )
                          : null,
                      alignment: Alignment.center,
                      child: Icon(
                        icon,
                        size: action ? 30 : selected ? 26 : 24,
                        color: raised ? AppTheme.darkText : color,
                      ),
                    ),
                    if (i == 3 && unread > 0)
                      Positioned(
                        top: -6,
                        right: -2,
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
                            border: Border.all(
                              color: AppTheme.gold2,
                              width: 1.2,
                            ),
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
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTheme.body(
                    10,
                    weight: selected ? FontWeight.w800 : FontWeight.w700,
                    color: raised ? AppTheme.gold2 : AppTheme.muted,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 16 : 0,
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
