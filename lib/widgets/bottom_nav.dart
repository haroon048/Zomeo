import 'package:flutter/material.dart';
import '../core/app_localization.dart';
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
        padding: const EdgeInsets.fromLTRB(10, 22, 10, 2),
        child: Container(
          height: 86,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF7A0D1D), Color(0xFF4A0510), Color(0xFF2B0208)],
              stops: [0, 0.55, 1],
            ),
            borderRadius: BorderRadius.circular(43),
            border: Border.all(color: const Color(0xFFF2C14E), width: 1.6),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold2.withValues(alpha: 0.45),
                blurRadius: 18,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              _item(0, 'Home', 'assets/icons/nav-home.webp'),
              _item(1, 'Game', 'assets/icons/nav-game.webp'),
              _item(2, 'Create', 'assets/icons/nav-create.webp', action: true),
              _item(3, 'Message', 'assets/icons/nav-message.webp'),
              _item(4, 'Me', 'assets/icons/nav-me.webp'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int i, String label, String asset, {bool action = false}) {
    final selected = !action && index == i;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label.tr,
        child: InkWell(
          onTap: () => action ? onCreate() : onTap(i),
          borderRadius: BorderRadius.circular(43),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 50,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    if (action)
                      Transform.translate(
                        offset: const Offset(0, -20),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppTheme.gold2.withValues(alpha: 0.55),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: Image.asset(
                            asset,
                            width: 64,
                            height: 68,
                            fit: BoxFit.contain,
                            filterQuality: FilterQuality.high,
                          ),
                        ),
                      )
                    else
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 52,
                        height: 52,
                        decoration: selected
                            ? BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    AppTheme.gold2.withValues(alpha: 0.55),
                                    AppTheme.gold2.withValues(alpha: 0),
                                  ],
                                ),
                              )
                            : null,
                        alignment: Alignment.center,
                        child: AnimatedScale(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutBack,
                          scale: selected ? 1.1 : 1,
                          child: Opacity(
                            opacity: selected ? 1 : 0.85,
                            child: Image.asset(
                              asset,
                              width: 38,
                              height: 38,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                          ),
                        ),
                      ),
                    if (i == 3 && unread > 0)
                      Positioned(
                        top: 0,
                        right: 2,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppTheme.festiveRed,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            unread > 99 ? '99+' : '$unread',
                            maxLines: 1,
                            style: AppTheme.body(
                              9,
                              weight: FontWeight.w800,
                              color: AppTheme.festiveRed,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label.tr,
                  maxLines: 1,
                  softWrap: false,
                  style: AppTheme.display(
                    11,
                    weight: FontWeight.w800,
                    color: selected || action
                        ? const Color(0xFFFFD98A)
                        : AppTheme.muted,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: selected ? 18 : 0,
                height: 3,
                margin: const EdgeInsets.only(top: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFD98A),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: AppTheme.gold2.withValues(alpha: 0.8),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
