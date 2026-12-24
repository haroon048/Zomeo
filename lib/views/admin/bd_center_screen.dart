import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/admin_user.dart';
import '../../providers/app_state.dart';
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
        appBar: AppBar(title: const Text('BD Center')),
        body: const ProBackground(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'BD Center access is not enabled for this account.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white),
              ),
            ),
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
      backgroundColor: const Color(0xFF171006),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171006),
        foregroundColor: Colors.white,
        title: const Text('BD Center'),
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
