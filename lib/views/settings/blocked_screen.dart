import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/blocked_user.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/app_popup.dart';

class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Blocked users'),
      ),
      body: ProBackground(
        child: profile == null
            ? _empty('Sign in to see blocked users.')
            : StreamBuilder<List<BlockedUser>>(
                stream: state.phase2Service.blockedUsersStream(profile.uid),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _empty(
                      'Blocked list could not load. Please check your internet connection and try again.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: AppTheme.gold),
                    );
                  }
                  final users = snapshot.data!;
                  if (users.isEmpty) return _empty('No blocked users');
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: users.map((blocked) {
                      final user = AppUser(
                        id: 0,
                        uid: blocked.uid,
                        name: blocked.nickname,
                        level: blocked.level,
                        country: blocked.country,
                        bio: '',
                      );
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.card,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: AppTheme.cardShadow,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            leading: LiveProfileAvatar(
                              uid: blocked.uid,
                              fallback: user,
                              size: 40,
                              framed: true,
                            ),
                            title: Text(
                              blocked.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(14, weight: FontWeight.w700),
                            ),
                            subtitle: LiveWalletLevels(
                              uid: blocked.uid,
                              builder: (context, senderLevel, _, _) => Text(
                                '${blocked.country}  •  Lv ${senderLevel ?? '--'}',
                                style: AppTheme.body(12, color: AppTheme.muted),
                              ),
                            ),
                            trailing: GoldButton(
                              label: 'Unblock',
                              small: true,
                              ghost: true,
                              onPressed: () async {
                                try {
                                  await state.phase2Service.unblockUser(
                                    profile.uid,
                                    blocked.uid,
                                  );
                                  if (context.mounted) {
                                    AppPopup.show(context, 'Unblocked');
                                  }
                                } catch (_) {
                                  if (context.mounted) {
                                    AppPopup.show(context, 'Unblock failed.');
                                  }
                                }
                              },
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
      ),
    );
  }

  Widget _empty(String title) {
    return Padding(
      padding: const EdgeInsets.all(36),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.shield, size: 56, color: AppTheme.gold),
          const SizedBox(height: 12),
          Text(title, style: AppTheme.display(16), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(
            'People you block cannot message you.',
            style: AppTheme.body(13, color: AppTheme.muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
