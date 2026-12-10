import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../auth/login_screen.dart';
import 'blocked_screen.dart';
import 'help_screen.dart';
import 'safety_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _cacheCleaned = false;
  String _agencyStatus = '';
  String _bdStatus = '';
  bool _applicationsLoaded = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!_applicationsLoaded && state.myProfile != null) {
      _applicationsLoaded = true;
      state.phase5Service
          .myApplicationsStream(state.myProfile!.uid)
          .first
          .then((items) {
            if (!mounted) return;
            setState(() {
              for (final item in items) {
                final label = item.status == 'pending'
                    ? 'Applied'
                    : item.status;
                if (item.type == 'agency') _agencyStatus = label;
                if (item.type == 'bd') _bdStatus = label;
              }
            });
          })
          .catchError((_) {});
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          _row(
            context,
            'Language',
            trailing: Text(
              state.language,
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
            onTap: () => _languageSheet(context, state),
          ),
          _row(
            context,
            'Privacy Settings',
            onTap: () => _privacySheet(context, state),
          ),
          _row(
            context,
            'Media & Playback',
            onTap: () => _mediaSheet(context, state),
          ),
          _row(
            context,
            'Admin of room',
            onTap: () => _roomAdminSheet(context, state),
          ),
          _row(
            context,
            'Block List',
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const BlockedScreen())),
          ),
          _row(context, 'About', onTap: () => _about(context)),
          _row(
            context,
            'Upload sounds logs',
            onTap: () => _uploadLogs(context),
          ),
          _row(
            context,
            'Apply to be agency',
            trailing: _agencyStatus.isEmpty ? null : _statusText(_agencyStatus),
            onTap: () => _applySheet(context, state, agency: true),
          ),
          _row(
            context,
            'Apply to be BD',
            trailing: _bdStatus.isEmpty ? null : _statusText(_bdStatus),
            onTap: () => _applySheet(context, state, agency: false),
          ),
          _row(
            context,
            'Clean cache',
            trailing: Text(
              _cacheCleaned ? '0.00 M' : '57.60 M',
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
            onTap: () {
              if (_cacheCleaned) {
                _message('Cache is already clean');
                return;
              }
              setState(() => _cacheCleaned = true);
              _message('Cache cleaned');
            },
          ),
          const SizedBox(height: 10),
          Container(
            color: Colors.white,
            child: TextButton(
              onPressed: () => _confirm(
                context,
                'Log out?',
                'You can log back in with your email.',
                'Log out',
                () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final navigator = Navigator.of(context);
                  try {
                    await state.leaveRoom();
                    await state.pushService.stop();
                    await AuthService().signOut();
                    state.logout();
                    navigator.pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  } catch (error) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(AuthService.messageFor(error))),
                    );
                  }
                },
              ),
              child: Text(
                'Logout',
                style: AppTheme.body(
                  15,
                  weight: FontWeight.w600,
                  color: AppTheme.err,
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _row(
            context,
            'Community guidelines',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    const SafetyScreen(initialSection: 'guidelines'),
              ),
            ),
          ),
          _row(
            context,
            'Privacy policy',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SafetyScreen(initialSection: 'privacy'),
              ),
            ),
          ),
          _row(
            context,
            'Terms of use',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SafetyScreen(initialSection: 'terms'),
              ),
            ),
          ),
          _row(
            context,
            'Destroy account',
            onTap: () => _confirm(
              context,
              'Destroy account?',
              'This deletes your login and profile. Some records may remain for safety and accounting. It cannot be undone.',
              'Destroy',
              () async {
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);
                try {
                  await state.leaveRoom();
                  await state.pushService.stop();
                  await AuthService().deleteAccount();
                  state.logout();
                  navigator.pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (_) => false,
                  );
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Account destroyed')),
                  );
                } catch (error) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(AuthService.messageFor(error))),
                  );
                }
              },
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const HelpScreen())),
              child: const Text(
                'Help and support',
                style: TextStyle(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _statusText(String text) {
    return Text(
      text,
      style: AppTheme.body(13, weight: FontWeight.w700, color: AppTheme.ok),
    );
  }

  void _message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Widget _row(
    BuildContext context,
    String title, {
    Widget? trailing,
    required VoidCallback onTap,
    bool red = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTheme.body(
                  15,
                  weight: FontWeight.w600,
                  color: red ? AppTheme.err : AppTheme.text,
                ),
              ),
            ),
            if (trailing != null) ...[trailing, const SizedBox(width: 8)],
            const Icon(Icons.chevron_right, size: 18, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }

  Future<void> _sheet(BuildContext context, Widget child) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Widget _sheetTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTheme.display(20)),
        const SizedBox(height: 4),
        Text(subtitle, style: AppTheme.body(13, color: AppTheme.muted)),
        const SizedBox(height: 16),
      ],
    );
  }

  void _applySheet(
    BuildContext context,
    AppState state, {
    required bool agency,
  }) {
    var name = state.me.name;
    var phone = '';
    var agencyName = '';
    String? nameError;
    String? phoneError;
    String? agencyError;
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                agency ? 'Apply to be agency' : 'Apply to be BD',
                agency
                    ? 'Tell us about your agency. The Zomeo team will review your application.'
                    : 'Apply to grow and support hosts as a business developer.',
              ),
              TextFormField(
                initialValue: name,
                decoration: InputDecoration(
                  labelText: 'Full name',
                  errorText: nameError,
                ),
                textInputAction: TextInputAction.next,
                onChanged: (value) => name = value,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Phone / WhatsApp number',
                  hintText: '03xx xxxxxxx',
                  errorText: phoneError,
                ),
                keyboardType: TextInputType.phone,
                textInputAction: agency
                    ? TextInputAction.next
                    : TextInputAction.done,
                onChanged: (value) => phone = value,
              ),
              if (agency) ...[
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    labelText: 'Agency name',
                    errorText: agencyError,
                  ),
                  textInputAction: TextInputAction.done,
                  onChanged: (value) => agencyName = value,
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Submit application',
                  onPressed: () {
                    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
                    setSheetState(() {
                      nameError = name.trim().length < 3
                          ? 'Enter your full name.'
                          : null;
                      phoneError = digits.length < 10
                          ? 'Enter a valid phone number.'
                          : null;
                      agencyError = agency && agencyName.trim().length < 3
                          ? 'Enter your agency name.'
                          : null;
                    });
                    if (nameError != null ||
                        phoneError != null ||
                        agencyError != null)
                      return;
                    final profile = state.myProfile;
                    if (profile == null) {
                      _message('Sign in to submit an application.');
                      return;
                    }
                    state.phase5Service
                        .submitApplication(
                          profile: profile,
                          type: agency ? 'agency' : 'bd',
                          name: name,
                          phone: phone,
                          agencyName: agencyName,
                        )
                        .then((_) {
                          if (!mounted) return;
                          setState(() {
                            if (agency) {
                              _agencyStatus = 'Applied';
                            } else {
                              _bdStatus = 'Applied';
                            }
                          });
                          _message(
                            'Application submitted. The Zomeo team will review it.',
                          );
                        })
                        .catchError((_) {
                          if (mounted) {
                            _message(
                              'Application could not submit. Check internet and try again.',
                            );
                          }
                        });
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _languageSheet(BuildContext context, AppState state) {
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle('Language', 'Choose your preferred app language.'),
              RadioGroup<String>(
                groupValue: state.language,
                onChanged: (value) {
                  if (value == null) return;
                  state.setLanguage(value);
                  setSheetState(() {});
                  Navigator.of(sheetContext).pop();
                  _message('Language set to $value');
                },
                child: Column(
                  children: [
                    for (final language in ['English', 'Urdu'])
                      RadioListTile<String>(
                        value: language,
                        activeColor: AppTheme.gold,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          language,
                          style: AppTheme.body(15, weight: FontWeight.w600),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _toggleRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      activeThumbColor: AppTheme.gold,
      title: Text(title, style: AppTheme.body(15, weight: FontWeight.w600)),
      subtitle: Text(subtitle, style: AppTheme.body(12, color: AppTheme.muted)),
      value: value,
      onChanged: onChanged,
    );
  }

  void _privacySheet(BuildContext context, AppState state) {
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'Privacy Settings',
                'Control what other people can see and do.',
              ),
              _toggleRow(
                title: 'Show online status',
                subtitle: 'Let people see when you are active.',
                value: state.showOnline,
                onChanged: (value) {
                  state.setPrivacyToggle('online', value);
                  setSheetState(() {});
                },
              ),
              _toggleRow(
                title: 'Allow messages',
                subtitle: 'Let people start a chat with you.',
                value: state.allowMessages,
                onChanged: (value) {
                  state.setPrivacyToggle('messages', value);
                  setSheetState(() {});
                },
              ),
              _toggleRow(
                title: 'Show profile visitors',
                subtitle: 'Show visitor activity on your profile.',
                value: state.showVisitors,
                onChanged: (value) {
                  state.setPrivacyToggle('visitors', value);
                  setSheetState(() {});
                },
              ),
            ],
          );
        },
      ),
    );
  }

  void _mediaSheet(BuildContext context, AppState state) {
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          void update(String key, bool value) {
            state.setToggle(key, value);
            setSheetState(() {});
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'Media & Playback',
                'Choose how media and effects behave.',
              ),
              _toggleRow(
                title: 'Notifications',
                subtitle: 'Receive room, message and gift alerts.',
                value: state.notificationsOn,
                onChanged: (value) => update('notif', value),
              ),
              _toggleRow(
                title: 'Sound effects',
                subtitle: 'Play sounds for gifts and room actions.',
                value: state.soundOn,
                onChanged: (value) => update('sfx', value),
              ),
              _toggleRow(
                title: 'Animations',
                subtitle: 'Show entrance, gift and room animations.',
                value: state.animationsOn,
                onChanged: (value) => update('anim', value),
              ),
              _toggleRow(
                title: 'Auto-play video rooms',
                subtitle: 'Start video previews automatically.',
                value: state.autoPlayVideo,
                onChanged: (value) => update('autoplay', value),
              ),
            ],
          );
        },
      ),
    );
  }

  void _roomAdminSheet(BuildContext context, AppState state) {
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final candidates = state.roomMembers
              .where((member) => !state.roomAdmins.contains(member.nickname))
              .take(6)
              .toList();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'Admin of room',
                'Room admins can help manage seats, chat and room order.',
              ),
              Text(
                'Current admins',
                style: AppTheme.body(14, weight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (state.roomAdmins.isEmpty)
                Text(
                  'No room admins yet.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                )
              else
                for (final admin in List<String>.from(state.roomAdmins))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.champagne,
                      child: Icon(
                        Icons.shield_outlined,
                        color: AppTheme.darkGold,
                      ),
                    ),
                    title: Text(
                      admin,
                      style: AppTheme.body(15, weight: FontWeight.w600),
                    ),
                    trailing: IconButton(
                      tooltip: 'Remove $admin',
                      icon: const Icon(
                        Icons.remove_circle_outline,
                        color: AppTheme.err,
                      ),
                      onPressed: () {
                        state.removeRoomAdmin(admin);
                        setSheetState(() {});
                      },
                    ),
                  ),
              const SizedBox(height: 12),
              Text(
                'Add admin',
                style: AppTheme.body(14, weight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              for (final user in candidates)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppTheme.card2,
                    child: Icon(Icons.person_outline, color: AppTheme.muted),
                  ),
                  title: Text(
                    user.nickname,
                    style: AppTheme.body(15, weight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Level ${user.level}',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  trailing: GoldButton(
                    label: 'Add',
                    small: true,
                    onPressed: () {
                      state.addRoomAdmin(user.nickname);
                      setSheetState(() {});
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _uploadLogs(BuildContext context) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        backgroundColor: AppTheme.card,
        content: Row(
          children: [
            CircularProgressIndicator(color: AppTheme.gold),
            SizedBox(width: 16),
            Expanded(child: Text('Uploading sound logs...')),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!context.mounted) return;
    Navigator.of(context).pop();
    _message('Sound logs uploaded');
  }

  void _about(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: Text('About Zomeo', style: AppTheme.display(19)),
        content: Text(
          'Zomeo is a live group voice-chat platform for rooms, gifts, games, hosts and families.\n\nVersion 1.0.0',
          style: AppTheme.body(14, color: AppTheme.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close', style: TextStyle(color: AppTheme.gold)),
          ),
        ],
      ),
    );
  }

  void _confirm(
    BuildContext context,
    String title,
    String body,
    String yes,
    VoidCallback onYes,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: Text(title, style: AppTheme.display(17)),
        content: Text(body, style: AppTheme.body(14, color: AppTheme.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.muted),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onYes();
            },
            child: Text(yes, style: const TextStyle(color: AppTheme.err)),
          ),
        ],
      ),
    );
  }
}
