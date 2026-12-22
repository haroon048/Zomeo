import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

/// Shown to normal users while the Global Manager Panel has
/// maintenance mode ON. A global manager never sees this screen, so
/// maintenance can always be switched off again from the panel.
class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: ProBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: const Icon(
                      Icons.build_circle_outlined,
                      size: 46,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Under Maintenance',
                    textAlign: TextAlign.center,
                    style: AppTheme.display(26),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.appConfig.maintenanceText,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(15, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 26),
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppTheme.gold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'This screen will close automatically when '
                    'maintenance ends.',
                    textAlign: TextAlign.center,
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
