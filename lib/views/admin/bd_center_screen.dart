import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/admin_user.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import 'role_bundle_creator.dart';

/// BD Center. Only an ID with the BD role/tag (or the Global
/// Manager) sees it. From here an Agency can be created: that ID
/// gets the Agency tag, frame and Agency Center together.
class BdCenterScreen extends StatelessWidget {
  const BdCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.canSeeBdCenter) {
      return Scaffold(
        appBar: const PanelAppBar(
          title: 'BD Center',
          subtitle: 'Create Agency Center',
          icon: Icons.handshake_outlined,
        ),
        body: const ProBackground(
          child: PanelAccessMessage(
            title: 'BD Center',
            message: 'BD Center access is not enabled for this account.',
          ),
        ),
      );
    }
    final manager =
        state.adminUser ??
        AdminUser(
          uid: state.authUid ?? state.myProfile?.uid ?? '',
          role: 'bd',
          country: state.myProfile?.country ?? '',
          nickname: state.myProfile?.nickname ?? '',
        );
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: const PanelAppBar(
        title: 'BD Center',
        subtitle: 'Create Agency Center',
        icon: Icons.handshake_outlined,
      ),
      body: ProBackground(
        child: RoleBundleCreator(
          manager: manager,
          roles: const ['agency'],
          heading: 'Create Agency Center',
        ),
      ),
    );
  }
}
