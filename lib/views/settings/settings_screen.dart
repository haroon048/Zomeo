import 'dart:async';
import '../../core/app_version.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/app_localization.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/pro_widgets.dart';
import '../auth/login_screen.dart';
import 'blocked_screen.dart';
import 'help_screen.dart';
import 'safety_screen.dart';
import 'voice_test_screen.dart';
import '../../widgets/app_popup.dart';

const _teal = AppTheme.selection;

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
    // Exact Ayome video order.
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('Setting'.tr, style: AppTheme.display(17)),
        centerTitle: true,
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            _plainGroup([
              _plainRow(
                'Apply to be agency',
                trailing: _agencyStatus.isEmpty
                    ? null
                    : _statusText(_agencyStatus),
                onTap: () => _invitationPage(context, state, agency: true),
              ),
              _plainRow(
                'Apply to be BD',
                trailing: _bdStatus.isEmpty ? null : _statusText(_bdStatus),
                divider: false,
                onTap: () => _invitationPage(context, state, agency: false),
              ),
            ]),
            _plainGroup([
              _plainRow(
                'Language',
                trailing: Text(
                  AppStrings.nativeName(state.language),
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
                onTap: () => _languageSheet(context, state),
              ),
              _plainRow(
                'Privacy Settings',
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const _PrivacyPage())),
              ),
              _plainRow(
                'Media & Playback',
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const _MediaPage())),
              ),
              _plainRow(
                'Admin of room',
                onTap: () => _roomAdminSheet(context, state),
              ),
              _plainRow(
                'Block List',
                divider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BlockedScreen()),
                ),
              ),
            ]),
            _plainGroup([
              _plainRow(
                'Clean Cache',
                trailing: Text(
                  _cacheCleaned ? 'Cleaned' : 'Images',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
                onTap: () {
                  if (_cacheCleaned) {
                    _message('Image cache is already clean');
                    return;
                  }
                  // Real clean: drop decoded/cached network images.
                  PaintingBinding.instance.imageCache.clear();
                  PaintingBinding.instance.imageCache.clearLiveImages();
                  setState(() => _cacheCleaned = true);
                  _message('Image cache cleaned');
                },
              ),
              _plainRow(
                'Destroy account',
                onTap: () => _confirm(
                  context,
                  'Destroy account?',
                  'This deletes your login and profile. Some records may remain for safety and accounting. It cannot be undone.',
                  'Destroy',
                  () async {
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
                      AppPopup.success(
                        context,
                        'Your account has been deleted.',
                      );
                    } catch (error) {
                      AppPopup.show(context, AuthService.messageFor(error));
                    }
                  },
                ),
              ),
              _plainRow(
                'Privacy policy',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const SafetyScreen(initialSection: 'privacy'),
                  ),
                ),
              ),
              _plainRow(
                'Upload sounds logs',
                onTap: () => _uploadLogs(context),
              ),
              _plainRow(
                'About us',
                divider: false,
                onTap: () => _about(context),
              ),
            ]),
            _plainGroup([
              _plainRow(
                'Voice test',
                divider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const VoiceTestScreen(),
                  ),
                ),
              ),
            ]),
            _voiceDiagnosticCard(context, state),
            _plainGroup([
              _plainRow(
                'Community guidelines',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        const SafetyScreen(initialSection: 'guidelines'),
                  ),
                ),
              ),
              _plainRow(
                'Terms of use',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const SafetyScreen(initialSection: 'terms'),
                  ),
                ),
              ),
              _plainRow(
                'Help and support',
                divider: false,
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const HelpScreen())),
              ),
            ]),
            const SizedBox(height: 26),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _logoutDialog(context, state),
                  icon: const Icon(Icons.logout_rounded, size: 19),
                  label: Text(
                    'Log out',
                    style: AppTheme.body(
                      15,
                      weight: FontWeight.w800,
                      color: AppTheme.err,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.err,
                    backgroundColor: AppTheme.card,
                    side: const BorderSide(color: Color(0xFF7A4A1E)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _voiceDiagnosticCard(BuildContext context, AppState state) {
    final diagnostic = state.voiceDiagnostic.trim();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      color: AppTheme.card,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mic_rounded, size: 19, color: AppTheme.violet),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Voice diagnostic'.tr,
                  style: AppTheme.body(14, weight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: diagnostic.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(
                          ClipboardData(text: diagnostic),
                        );
                        if (!context.mounted) return;
                        AppPopup.success(context, 'Voice diagnostic copied.');
                      },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text('Copy'.tr),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(
            diagnostic.isEmpty
                ? 'Join a room and take a mic seat to see the voice diagnostic here.'
                      .tr
                : diagnostic,
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
        ],
      ),
    );
  }

  Widget _plainGroup(List<Widget> rows) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      color: AppTheme.card,
      child: Column(children: rows),
    );
  }

  Widget _plainRow(
    String title, {
    Widget? trailing,
    bool divider = true,
    required VoidCallback onTap,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(14, weight: FontWeight.w600),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 110),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: trailing,
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: AppTheme.muted,
                ),
              ],
            ),
          ),
        ),
        if (divider)
          const Padding(
            padding: EdgeInsets.only(left: 16),
            child: Divider(height: 1, color: AppTheme.line),
          ),
      ],
    );
  }

  void _invitationPage(
    BuildContext context,
    AppState state, {
    required bool agency,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _InvitationCodePage(
          agency: agency,
          onNext: (code) {
            Navigator.of(context).pop();
            _applySheet(context, state, agency: agency, invitationCode: code);
          },
        ),
      ),
    );
  }

  void _languageSheet(BuildContext context, AppState state) {
    const options = [
      ('Arabic', 'العربية'),
      ('Turkish', 'Türkçe'),
      ('English', 'English'),
      ('Urdu', 'اردو'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                      child: Text(
                        'Are you sure you want to do this?'.tr,
                        textAlign: TextAlign.center,
                        style: AppTheme.body(
                          12,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                    for (final (value, label) in options)
                      InkWell(
                        onTap: () {
                          Navigator.of(sheetContext).pop();
                          state.setLanguage(value);
                          _message('Language changed'.tr);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: const BoxDecoration(
                            border: Border(
                              top: BorderSide(color: AppTheme.line),
                            ),
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: AppTheme.body(
                              15,
                              weight: FontWeight.w700,
                              color: state.language == value
                                  ? _teal
                                  : AppTheme.text,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Material(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => Navigator.of(sheetContext).pop(),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      'Cancel'.tr,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(15, weight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusText(String text) {
    return ProPill(
      label: text,
      icon: Icons.check_circle_outline,
      gradient: const LinearGradient(
        colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
      ),
      textColor: Colors.white,
    );
  }

  void _message(String text) {
    AppPopup.show(context, text.tr);
  }

  Future<void> _sheet(BuildContext context, Widget child) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 4,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Widget _sheetTitle(
    String title,
    String subtitle, {
    IconData icon = Icons.settings_outlined,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProIconBadge(icon: icon, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.tr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.display(20),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle.tr,
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w600,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  void _applySheet(
    BuildContext context,
    AppState state, {
    required bool agency,
    String invitationCode = '',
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
                    ? 'Tell us about your agency. The Mini Voice Party team will review your application.'
                    : 'Apply to grow and support hosts as a business developer.',
                icon: Icons.business_center_outlined,
              ),
              TextFormField(
                initialValue: name,
                decoration: InputDecoration(
                  labelText: 'Full name'.tr,
                  errorText: nameError,
                ),
                textInputAction: TextInputAction.next,
                onChanged: (value) => name = value,
              ),
              const SizedBox(height: 12),
              TextField(
                decoration: InputDecoration(
                  labelText: 'Phone / WhatsApp number'.tr,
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
                    labelText: 'Agency name'.tr,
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
                  label: 'Submit application'.tr,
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
                          invitationCode: invitationCode,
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
                            'Application submitted. The Mini Voice Party team will review it.',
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

  void _roomAdminSheet(BuildContext context, AppState state) {
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final room = state.currentRoom;
          final isHost =
              room != null &&
              room.isReal &&
              room.hostUid == state.authUid &&
              state.inRoom;
          final admins = state.roomMembers
              .where((member) => member.role.toLowerCase() == 'admin')
              .toList();
          final candidates = state.roomMembers
              .where(
                (member) =>
                    member.online &&
                    member.uid != state.authUid &&
                    member.uid != room?.hostUid &&
                    member.role.toLowerCase() != 'admin',
              )
              .take(10)
              .toList();
          Future<void> changeAdmin(String uid, String name, bool make) async {
            try {
              await state.setRoomAdmin(uid, make);
              if (!sheetContext.mounted) return;
              setSheetState(() {});
              _message(
                make
                    ? '$name is now a room admin'
                    : '$name is no longer a room admin',
              );
            } catch (_) {
              if (sheetContext.mounted) {
                _message(
                  'Room admin could not be updated. Please check your internet connection and try again.',
                );
              }
            }
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sheetTitle(
                'Admin of room',
                'Room admins can help manage seats, chat and room order in your room.',
                icon: Icons.shield_outlined,
              ),
              if (!isHost)
                Text(
                  room == null || !state.inRoom
                      ? 'Open your own room first. Room admins are added from the people inside your room.'
                      : 'Only the room host can add or remove room admins.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                )
              else ...[
                Text(
                  'Current admins',
                  style: AppTheme.body(14, weight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (admins.isEmpty)
                  Text(
                    'No room admins yet.',
                    style: AppTheme.body(13, color: AppTheme.muted),
                  )
                else
                  for (final admin in admins)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: const ProIconBadge(
                        icon: Icons.shield_outlined,
                        size: 40,
                      ),
                      title: Text(
                        admin.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(15, weight: FontWeight.w700),
                      ),
                      trailing: IconButton(
                        tooltip: 'Remove ${admin.nickname}',
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: AppTheme.err,
                        ),
                        onPressed: () =>
                            changeAdmin(admin.uid, admin.nickname, false),
                      ),
                    ),
                const SizedBox(height: 12),
                Text(
                  'Add admin',
                  style: AppTheme.body(14, weight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (candidates.isEmpty)
                  Text(
                    'No other people are in your room right now.',
                    style: AppTheme.body(13, color: AppTheme.muted),
                  )
                else
                  for (final user in candidates)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: const ProIconBadge(
                        icon: Icons.person_outline,
                        size: 40,
                      ),
                      title: Text(
                        user.nickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(15, weight: FontWeight.w700),
                      ),
                      // Live Sending level from the wallet, never
                      // the static profile/member level.
                      subtitle: LiveLevelText(
                        uid: user.uid,
                        style: AppTheme.body(
                          12,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                      trailing: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 84),
                        child: GoldButton(
                          label: 'Add'.tr,
                          small: true,
                          onPressed: () =>
                              changeAdmin(user.uid, user.nickname, true),
                        ),
                      ),
                    ),
              ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _uploadLogs(BuildContext context) async {
    final state = context.read<AppState>();
    final profile = state.myProfile;
    if (profile == null) {
      _message('Sign in first so the team can check your sound issue.');
      return;
    }
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.card,
        content: Row(
          children: [
            const CircularProgressIndicator(color: AppTheme.violet),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Sending sound report...'.tr,
                style: const TextStyle(
                  fontFamily: AppTheme.bodyFont,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    try {
      // No raw log file exists on device; send the current voice status
      // as a support report the team can actually see in the panel.
      await state.phase2Service.sendSupportMessage(
        sender: profile,
        team: 'Sound logs',
        category: 'Support',
        message:
            'Sound log report. Voice status: ${state.voiceStatus.name}. '
            'In room: ${state.inRoom}. '
            'Diagnostic: ${state.voiceDiagnostic}',
      );
      if (!context.mounted) return;
      Navigator.of(context).pop();
      _message('Sound report sent to the Mini Voice Party team');
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context).pop();
      _message('Sound report could not send. Check internet and try again.');
    }
  }

  void _about(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: Text('About Mini Voice Party'.tr, style: AppTheme.display(19)),
        content: Text(
          '${'About Mini Voice Party'.tr}\n\n${AppVersion.label}',
          style: AppTheme.body(14, color: AppTheme.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              'Close'.tr,
              style: AppTheme.body(
                14,
                weight: FontWeight.w800,
                color: AppTheme.violet,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _logoutDialog(BuildContext context, AppState state) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(24, 26, 24, 8),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: const BoxDecoration(
                color: Color(0xFFFFF0F0),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.logout_rounded,
                size: 30,
                color: AppTheme.err,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Log out of Mini Voice Party?'.tr,
              style: AppTheme.display(19),
            ),
            const SizedBox(height: 8),
            Text(
              'You will need to log in again to join rooms and use your account.'
                  .tr,
              textAlign: TextAlign.center,
              style: AppTheme.body(13.5, color: AppTheme.muted),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text('Cancel'.tr),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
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
                      AppPopup.show(context, AuthService.messageFor(error));
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.err,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Log out'.tr,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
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
        title: Text(title.tr, style: AppTheme.display(17)),
        content: Text(body.tr, style: AppTheme.body(14, color: AppTheme.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text('Cancel'.tr, style: TextStyle(color: AppTheme.muted)),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              onYes();
            },
            child: Text(yes.tr, style: const TextStyle(color: AppTheme.err)),
          ),
        ],
      ),
    );
  }
}

class _InvitationCodePage extends StatefulWidget {
  const _InvitationCodePage({required this.agency, required this.onNext});
  final bool agency;
  final ValueChanged<String> onNext;

  @override
  State<_InvitationCodePage> createState() => _InvitationCodePageState();
}

class _InvitationCodePageState extends State<_InvitationCodePage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ready = _controller.text.trim().isNotEmpty;
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          (widget.agency ? 'Apply to be Agency' : 'Apply to be BD').tr,
          style: AppTheme.display(16),
        ),
        centerTitle: true,
      ),
      body: ProBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invitation Code'.tr,
                style: AppTheme.body(14, weight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Please input code'.tr,
                  filled: true,
                  fillColor: AppTheme.card2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Opacity(
                opacity: ready ? 1 : 0.55,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: ready
                      ? () => widget.onNext(_controller.text.trim())
                      : null,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFB4001E), Color(0xFFE8B923)],
                      ),
                    ),
                    child: Text(
                      'Next'.tr,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(
                        15,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'No code? Ask your agency or BD contact for an invitation code. Your application is reviewed by the Mini Voice Party team.'
                    .tr,
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

PreferredSizeWidget _subAppBar(
  BuildContext context,
  String title, {
  Widget? action,
}) {
  return AppBar(
    backgroundColor: AppTheme.card,
    elevation: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back, color: AppTheme.text),
      onPressed: () => Navigator.of(context).pop(),
    ),
    title: Text(title.tr, style: AppTheme.display(16)),
    centerTitle: true,
    actions: [if (action != null) action],
  );
}

Widget _sectionLabel(String text) {
  return Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
    child: Text(
      text.tr,
      style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted),
    ),
  );
}

Widget _privacyToggle({
  required String title,
  required String subtitle,
  required bool value,
  bool svip = false,
  bool divider = true,
  required ValueChanged<bool> onChanged,
}) {
  return Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title.tr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(14, weight: FontWeight.w800),
                        ),
                      ),
                      if (svip) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF7A1A),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'SVIP',
                            style: AppTheme.body(
                              9,
                              weight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle.tr,
                    style: AppTheme.body(11, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Switch(
              value: value,
              activeThumbColor: Colors.white,
              activeTrackColor: _teal,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
      if (divider)
        const Padding(
          padding: EdgeInsets.only(left: 16),
          child: Divider(height: 1, color: AppTheme.line),
        ),
    ],
  );
}

class _PrivacyPage extends StatelessWidget {
  const _PrivacyPage();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    void svipToggle(String key, bool value) {
      if (value && state.vip <= 0) {
        AppPopup.show(
          context,
          'This is an SVIP feature. Join SVIP from Store.'.tr,
        );
        return;
      }
      state.setPrivacyToggle(key, value);
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: _subAppBar(context, 'Privacy Settings'),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            _sectionLabel('Fans/Follow/Room'),
            Container(
              color: AppTheme.card,
              child: Column(
                children: [
                  _privacyToggle(
                    title: 'Fans list',
                    subtitle: 'Other users can view your Fans list',
                    value: state.fansListVisible,
                    onChanged: (v) => state.setPrivacyToggle('fansList', v),
                  ),
                  _privacyToggle(
                    title: 'Follow list',
                    subtitle: 'Other users can view your Follow list',
                    value: state.followListVisible,
                    onChanged: (v) => state.setPrivacyToggle('followList', v),
                  ),
                  _privacyToggle(
                    title: 'Hide My Room',
                    subtitle:
                        'Your fans will not see your room in the room list',
                    value: state.hideMyRoom,
                    divider: false,
                    onChanged: (v) => state.setPrivacyToggle('hideMyRoom', v),
                  ),
                ],
              ),
            ),
            _sectionLabel('Private chat'),
            Container(
              color: AppTheme.card,
              child: _privacyToggle(
                title: 'New followers news',
                subtitle:
                    'New follower will appear in your private chat interface',
                value: state.newFollowersNews,
                divider: false,
                onChanged: (v) => state.setPrivacyToggle('newFollowersNews', v),
              ),
            ),
            _sectionLabel('Invisible Mode'),
            Container(
              color: AppTheme.card,
              child: Column(
                children: [
                  _privacyToggle(
                    title: 'Invisible Visit',
                    subtitle:
                        'No entry effect or entry message when you enter a room. You still appear in the online list.',
                    value: state.invisibleVisit,
                    svip: true,
                    onChanged: (v) => svipToggle('invisibleVisit', v),
                  ),
                  _privacyToggle(
                    title: 'Mysterious Visitor',
                    subtitle:
                        'Your visit will not appear in their Visitors list.',
                    value: state.mysteriousVisitor,
                    svip: true,
                    divider: false,
                    onChanged: (v) => svipToggle('mysteriousVisitor', v),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaPage extends StatefulWidget {
  const _MediaPage();

  @override
  State<_MediaPage> createState() => _MediaPageState();
}

class _MediaPageState extends State<_MediaPage> {
  bool? _carAnimation;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    _carAnimation ??= state.carAnimationAutoPlay;
    Widget row(String title, bool value, ValueChanged<bool> onChanged) {
      return InkWell(
        onTap: () => _choose(context, title, value, onChanged),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(14, weight: FontWeight.w600),
                ),
              ),
              Text(
                (value ? 'On' : 'Off').tr,
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppTheme.muted),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: _subAppBar(
        context,
        'Media & Playback',
        action: TextButton(
          onPressed: () {
            state.setToggle('carAnimation', _carAnimation!);
            Navigator.of(context).pop();
            AppPopup.show(context, 'Media settings saved'.tr);
          },
          child: Text(
            'Confirm'.tr,
            style: AppTheme.body(
              14,
              weight: FontWeight.w800,
              color: AppTheme.muted,
            ),
          ),
        ),
      ),
      body: ProBackground(
        child: ListView(
          children: [
            _sectionLabel('Room Entry Auto-Play'),
            Container(
              color: AppTheme.card,
              child: Column(
                children: [
                  row(
                    'Animation of cars Auto-Play',
                    _carAnimation!,
                    (v) => setState(() => _carAnimation = v),
                  ),
                ],
              ),
            ),
            _sectionLabel('Playback'),
            Container(
              color: AppTheme.card,
              child: Column(
                children: [
                  _privacyToggle(
                    title: 'Notifications',
                    subtitle:
                        'Receive push alerts for rooms, messages and gifts.',
                    value: state.notificationsOn,
                    onChanged: (v) => state.setToggle('notif', v),
                  ),
                  _privacyToggle(
                    title: 'Sound effects',
                    subtitle: 'Play the sound of entry effects in rooms.',
                    value: state.soundOn,
                    onChanged: (v) => state.setToggle('sfx', v),
                  ),
                  _privacyToggle(
                    title: 'Animations',
                    subtitle: 'Show entrance, gift and room animations.',
                    value: state.animationsOn,
                    divider: false,
                    onChanged: (v) => state.setToggle('anim', v),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _choose(
    BuildContext context,
    String title,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Text(title.tr, style: AppTheme.display(16)),
            ),
            for (final option in [true, false])
              ListTile(
                title: Text((option ? 'On' : 'Off').tr),
                trailing: value == option
                    ? const Icon(Icons.check, color: _teal)
                    : null,
                onTap: () {
                  onChanged(option);
                  Navigator.of(sheetContext).pop();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
