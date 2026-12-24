import 'package:flutter/material.dart';

import '../../models/admin_user.dart';
import '../../models/user_profile.dart';
import '../../services/error_text.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/profile_badges.dart';

/// Search an ID and create/remove hierarchy centers for it.
/// Admin Center passes ['bd', 'agency']; BD Center passes
/// ['agency']. Giving a role applies tag + frame + center access
/// together through [ManagerService.setRoleBundle].
class RoleBundleCreator extends StatefulWidget {
  final AdminUser manager;
  final List<String> roles;
  final String heading;
  const RoleBundleCreator({
    super.key,
    required this.manager,
    required this.roles,
    required this.heading,
  });

  @override
  State<RoleBundleCreator> createState() => _RoleBundleCreatorState();
}

class _RoleBundleCreatorState extends State<RoleBundleCreator> {
  final _idCtrl = TextEditingController();
  final _service = ManagerService();
  UserProfile? _target;
  bool _busy = false;

  @override
  void dispose() {
    _idCtrl.dispose();
    super.dispose();
  }

  Future<void> _run(Future<String> Function() fn) async {
    setState(() => _busy = true);
    try {
      final message = await fn();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
      if (_target != null) {
        final refreshed = await _service.findUser(_target!.uid);
        if (mounted && refreshed != null) {
          setState(() => _target = refreshed);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyErrorText('Action could not complete', e)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  String _centerName(String role) => switch (role) {
    'admin' => 'Admin Center',
    'bd' => 'BD Center',
    'agency' => 'Agency Center',
    _ => 'Host tag',
  };

  Widget _card(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF2A0A10).withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFF8A6D1F)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFFFFD76A),
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );

  Widget _goldButton(String label, VoidCallback? onPressed) => ElevatedButton(
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: AppTheme.selection,
      foregroundColor: const Color(0xFF2A0A10),
      disabledBackgroundColor: Colors.white24,
      padding: const EdgeInsets.symmetric(vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
  );

  Widget _redButton(String label, VoidCallback? onPressed) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFFFF8A80),
      side: const BorderSide(color: Color(0xFFB71C1C)),
      padding: const EdgeInsets.symmetric(vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _card(widget.heading, [
          const Text(
            'Search an ID first. Creating a center applies its tag, '
            'frame and center access together on that ID.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _idCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Email / User Short ID / UID / nickname',
              hintStyle: TextStyle(color: Colors.white38),
            ),
          ),
          const SizedBox(height: 10),
          _goldButton(
            'Search ID',
            _busy
                ? null
                : () => _run(() async {
                    final user = await _service.findUser(_idCtrl.text);
                    if (user == null) throw Exception('User ID not found.');
                    setState(() => _target = user);
                    return 'User loaded.';
                  }),
          ),
          if (_target != null) ...[
            const SizedBox(height: 12),
            Text(
              '${_target!.nickname} • ID '
              '${_target!.zomeoId.isEmpty ? _target!.uid : _target!.zomeoId}'
              ' • ${_target!.country}',
              style: AppTheme.body(
                14,
                color: const Color(0xFFFFD76A),
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final tag in _target!.tags)
                  RoleTagPill(label: tag, height: 22),
                if (_target!.tags.isEmpty)
                  const Text(
                    'No role tags yet.',
                    style: TextStyle(color: Colors.white60, fontSize: 12),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          for (final role in widget.roles)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  AnimatedDecorationFrame(
                    frameId: ManagerService.hierarchyBundles[role]!.$2,
                    size: 40,
                    animate: true,
                    profileMode: true,
                    child: const CircleAvatar(
                      radius: 22,
                      child: Icon(Icons.person, size: 22),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RoleTagPill(
                          label: ManagerService.hierarchyBundles[role]!.$1,
                          height: 24,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Create ${_centerName(role)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 78,
                    child: _goldButton(
                      'Create',
                      _target == null || _busy
                          ? null
                          : () async {
                              final label =
                                  ManagerService.hierarchyBundles[role]!.$1;
                              final ok = await _confirm(
                                'Create ${_centerName(role)}?',
                                '$label tag, frame and ${_centerName(role)} '
                                    'will be applied to ${_target!.nickname}.',
                              );
                              if (!ok || !mounted) return;
                              await _run(
                                () => _service.setRoleBundle(
                                  manager: widget.manager,
                                  target: _target!,
                                  role: role,
                                  grant: true,
                                ),
                              );
                            },
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 78,
                    child: _redButton(
                      'Remove',
                      _target == null || _busy
                          ? null
                          : () async {
                              final label =
                                  ManagerService.hierarchyBundles[role]!.$1;
                              final ok = await _confirm(
                                'Remove ${_centerName(role)}?',
                                '$label tag, frame and ${_centerName(role)} '
                                    'will be removed from '
                                    '${_target!.nickname}.',
                              );
                              if (!ok || !mounted) return;
                              await _run(
                                () => _service.setRoleBundle(
                                  manager: widget.manager,
                                  target: _target!,
                                  role: role,
                                  grant: false,
                                ),
                              );
                            },
                    ),
                  ),
                ],
              ),
            ),
        ]),
        _card('Centers created by you', [
          StreamBuilder<List<AdminUser>>(
            stream: _service.createdCentersStream(widget.manager),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text(
                  'Created centers could not load. Publish the latest '
                  'Firestore rules, then reopen this center.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppTheme.gold),
                );
              }
              final items = snapshot.data!;
              if (items.isEmpty) {
                return const Text(
                  'No centers created yet.',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: RoleTagPill(
                        label:
                            ManagerService.hierarchyBundles[item.role]?.$1 ??
                            item.role,
                        height: 24,
                      ),
                      title: Text(
                        item.nickname.isEmpty ? item.uid : item.nickname,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      subtitle: Text(
                        '${_centerName(item.role)} • ${item.country}',
                        style: const TextStyle(color: Colors.white60),
                      ),
                    ),
                ],
              );
            },
          ),
        ]),
      ],
    );
  }
}
