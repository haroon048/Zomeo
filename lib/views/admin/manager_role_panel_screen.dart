import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/economy_catalog.dart';
import '../../models/store_item.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../../widgets/vip_decor.dart';

/// Dedicated Super Admin panel. Only an account granted the Super
/// Admin role (with its tag and frame) sees this panel. Inside it
/// there are only: Admin, Agency and BD tag+frame, regular
/// frames, and VIP 1 to VIP 5. No Host, VIP 6 to VIP 8, or SVIP.
class ManagerRolePanelScreen extends StatefulWidget {
  const ManagerRolePanelScreen({super.key});

  @override
  State<ManagerRolePanelScreen> createState() => _ManagerRolePanelScreenState();
}

class _ManagerRolePanelScreenState extends State<ManagerRolePanelScreen> {
  final _idCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _service = ManagerService();
  UserProfile? _target;
  StoreItem? _selectedFrame;
  int _vipTier = 1;
  int _vipDays = 30;
  RewardPackage _rewardPackage = ManagerService.rewardPackages.first;
  bool _busy = false;

  @override
  void dispose() {
    _idCtrl.dispose();
    _reasonCtrl.dispose();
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

  Widget _card(String title, List<Widget> children) =>
      PanelCard(title: title, children: children);

  Widget _goldButton(String label, VoidCallback? onPressed) => ElevatedButton(
    onPressed: onPressed,
    style: ElevatedButton.styleFrom(
      backgroundColor: AppTheme.selection,
      foregroundColor: AppTheme.darkText,
      disabledBackgroundColor: Colors.white24,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );

  Widget _redButton(String label, VoidCallback? onPressed) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFFFF8A80),
      side: const BorderSide(color: Color(0xFFB71C1C)),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );

  String _coinsLabel(int coins) => coins.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );

  Widget _note(String text) => Text(
    text,
    style: AppTheme.body(12, weight: FontWeight.w600, color: AppTheme.muted),
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final manager = state.adminUser;
    if (manager == null ||
        (!manager.isPanelManager && !manager.isGlobalManager)) {
      return Scaffold(
        appBar: const PanelAppBar(
          title: 'Manager Panel',
          subtitle: 'Roles, frames, VIP, reward packages and ID ban',
          icon: Icons.admin_panel_settings_outlined,
        ),
        body: const ProBackground(
          child: PanelAccessMessage(
            title: 'Manager Panel',
            message:
                'Your Manager tag is present, but panel access is '
                'not synced yet. Ask the Global Manager to apply the '
                'Manager access once more, and make sure the '
                'latest Firestore rules are published.',
          ),
        ),
      );
    }
    final frames = EconomyCatalog.storeItemsFor('Frame');
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: const PanelAppBar(
        title: 'Manager Panel',
        subtitle: 'Roles, frames, VIP, reward packages and ID ban',
        icon: Icons.admin_panel_settings_outlined,
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _card('Find User by Email / ID', [
                TextField(
                  controller: _idCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Email / User Short ID / UID / nickname',
                    hintStyle: TextStyle(color: AppTheme.muted),
                  ),
                ),
                const SizedBox(height: 10),
                _goldButton(
                  'Search ID',
                  _busy
                      ? null
                      : () => _run(() async {
                          final user = await _service.findUser(_idCtrl.text);
                          if (user == null) {
                            throw Exception('User ID not found.');
                          }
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
                      color: AppTheme.champagne,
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
                      if (_target!.tags.isEmpty) _note('No role tags yet.'),
                    ],
                  ),
                ],
              ]),
              _card('Super Admin / Admin / BD / Agency — Tag + Frame', [
                _note(
                  'Search for a user first. Giving a role applies its '
                  'tag and frame together. Super Admin gets the Super Admin panel, '
                  'Admin gets the Admin Center, BD gets the BD Center and '
                  'Agency gets the Agency Center.',
                ),
                const SizedBox(height: 12),
                for (final entry in ManagerService.managerBundles.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        AnimatedDecorationFrame(
                          frameId: entry.value.$2,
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
                              RoleTagPill(label: entry.value.$1, height: 24),
                              const SizedBox(height: 4),
                              Text(
                                '${entry.value.$1} tag + ${entry.value.$1} frame',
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
                            'Give',
                            _target == null || _busy
                                ? null
                                : () async {
                                    final ok = await _confirm(
                                      'Give ${entry.value.$1}?',
                                      '${entry.value.$1} tag and frame will '
                                          'be applied to ${_target!.nickname}.',
                                    );
                                    if (!ok || !mounted) return;
                                    await _run(
                                      () => _service.setRoleBundle(
                                        manager: manager,
                                        target: _target!,
                                        role: entry.key,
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
                                    final ok = await _confirm(
                                      'Remove ${entry.value.$1}?',
                                      '${entry.value.$1} tag and frame will '
                                          'be removed from '
                                          '${_target!.nickname}.',
                                    );
                                    if (!ok || !mounted) return;
                                    await _run(
                                      () => _service.setRoleBundle(
                                        manager: manager,
                                        target: _target!,
                                        role: entry.key,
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
              _card('Frames', [
                _note('Select a frame and send it to the searched ID.'),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final item in frames)
                      GestureDetector(
                        onTap: () => setState(() => _selectedFrame = item),
                        child: Container(
                          width: 92,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selectedFrame?.id == item.id
                                  ? AppTheme.selection
                                  : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              AnimatedDecorationFrame(
                                frameId: item.id,
                                size: 44,
                                animate: true,
                                profileMode: true,
                                child: const CircleAvatar(
                                  radius: 21,
                                  child: Icon(Icons.person),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _goldButton(
                        _selectedFrame == null
                            ? 'Select a frame'
                            : 'Send ${_selectedFrame!.name} to ID',
                        _target == null || _selectedFrame == null || _busy
                            ? null
                            : () => _run(
                                () => _service.grantItem(
                                  manager: manager,
                                  target: _target!,
                                  item: _selectedFrame!,
                                  equip: true,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _redButton(
                        'Remove from ID',
                        _target == null || _selectedFrame == null || _busy
                            ? null
                            : () => _run(
                                () => _service.revokeItem(
                                  manager: manager,
                                  target: _target!,
                                  item: _selectedFrame!,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ]),
              _card('VIP 1 to VIP 6', [
                _note(
                  'Only VIP 1 to VIP 6 can be given from this panel. '
                  'SVIP is not available here. '
                  'Select a level, then send it to the searched ID.',
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var tier = 1; tier <= 6; tier++)
                      GestureDetector(
                        onTap: () => setState(() => _vipTier = tier),
                        child: Container(
                          width: 84,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.bg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _vipTier == tier
                                  ? AppTheme.selection
                                  : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              VipFrameOverlay(
                                tier: tier,
                                size: 40,
                                profileMode: true,
                                child: const CircleAvatar(
                                  radius: 18,
                                  child: Icon(Icons.person, size: 18),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Image.asset(
                                VipStyle.tagAsset(tier),
                                width: 58,
                                height: 17,
                                fit: BoxFit.contain,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, _, _) => Text(
                                  'VIP $tier',
                                  style: const TextStyle(
                                    color: AppTheme.champagne,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'VIP $tier',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final days in const [7, 30, 90, 0])
                      ChoiceChip(
                        label: Text(days == 0 ? 'Permanent' : '$days days'),
                        selected: _vipDays == days,
                        selectedColor: AppTheme.selection,
                        onSelected: (_) => setState(() => _vipDays = days),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _goldButton(
                        _target == null
                            ? 'Search for a user ID first'
                            : 'Send VIP $_vipTier to ${_target!.nickname}',
                        _target == null || _busy
                            ? null
                            : () async {
                                final ok = await _confirm(
                                  'Give VIP $_vipTier?',
                                  'VIP $_vipTier frame and tag will be '
                                      'applied to ${_target!.nickname}.',
                                );
                                if (!ok || !mounted) return;
                                await _run(
                                  () => _service.grantTier(
                                    manager: manager,
                                    target: _target!,
                                    svip: false,
                                    tier: _vipTier,
                                    days: _vipDays,
                                  ),
                                );
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _redButton(
                        'Remove VIP $_vipTier',
                        _target == null || _busy
                            ? null
                            : () => _run(
                                () => _service.removeTier(
                                  manager: manager,
                                  target: _target!,
                                  svip: false,
                                  tier: _vipTier,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ]),
              _card('Reward Packages — Coins + VIP', [
                _note(
                  'Select a package and send it to the searched ID. '
                  'Coins, VIP level and duration are applied together '
                  'in one send. VIP stays within VIP 1 to VIP 6.',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final package in ManagerService.rewardPackages)
                      GestureDetector(
                        onTap: () => setState(() => _rewardPackage = package),
                        child: Container(
                          width: 150,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.bg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _rewardPackage.name == package.name
                                  ? AppTheme.selection
                                  : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                package.name,
                                style: const TextStyle(
                                  color: AppTheme.champagne,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  const CoinIcon(size: 18),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${_coinsLabel(package.coins)} coins',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'VIP ${package.vipTier} • '
                                '${package.durationLabel}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _goldButton(
                  _target == null
                      ? 'Search for a user ID first'
                      : 'Send ${_rewardPackage.name} to '
                            '${_target!.nickname}',
                  _target == null || _busy
                      ? null
                      : () async {
                          final ok = await _confirm(
                            'Send ${_rewardPackage.name}?',
                            '${_coinsLabel(_rewardPackage.coins)} coins '
                                'and VIP ${_rewardPackage.vipTier} '
                                '(${_rewardPackage.durationLabel}) will '
                                'be sent to ${_target!.nickname}.',
                          );
                          if (!ok || !mounted) return;
                          await _run(
                            () => _service.sendRewardPackage(
                              manager: manager,
                              target: _target!,
                              package: _rewardPackage,
                            ),
                          );
                        },
                ),
              ]),
              _card('ID Ban / Unban', [
                _note(
                  'Ban the searched ID for 3 days, 7 days or permanently, '
                  'or unban it. The same ban/unban feature is also in the '
                  'Global Manager Panel.',
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _reasonCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Ban reason',
                    hintStyle: TextStyle(color: AppTheme.muted),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _redButton(
                        'Ban 3 Days',
                        _target == null || _busy
                            ? null
                            : () async {
                                final ok = await _confirm(
                                  'Ban ${_target!.nickname} for 3 days?',
                                  'This ID will be suspended for 3 days.',
                                );
                                if (!ok || !mounted) return;
                                await _run(() async {
                                  await _service.ban(
                                    manager: manager,
                                    target: _target!,
                                    days: 3,
                                    reason: _reasonCtrl.text,
                                  );
                                  return '${_target!.nickname} is banned for 3 days.';
                                });
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _redButton(
                        'Ban 7 Days',
                        _target == null || _busy
                            ? null
                            : () async {
                                final ok = await _confirm(
                                  'Ban ${_target!.nickname} for 7 days?',
                                  'This ID will be suspended for 7 days.',
                                );
                                if (!ok || !mounted) return;
                                await _run(() async {
                                  await _service.ban(
                                    manager: manager,
                                    target: _target!,
                                    days: 7,
                                    reason: _reasonCtrl.text,
                                  );
                                  return '${_target!.nickname} is banned for 7 days.';
                                });
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _redButton(
                        'Ban Permanent',
                        _target == null || _busy
                            ? null
                            : () async {
                                final ok = await _confirm(
                                  'Ban ${_target!.nickname} permanently?',
                                  'This ID will be suspended permanently.',
                                );
                                if (!ok || !mounted) return;
                                await _run(() async {
                                  await _service.ban(
                                    manager: manager,
                                    target: _target!,
                                    days: 0,
                                    reason: _reasonCtrl.text,
                                  );
                                  return '${_target!.nickname} is banned permanently.';
                                });
                              },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _goldButton(
                  'Unban ID',
                  _target == null || _busy
                      ? null
                      : () => _run(() async {
                          await _service.unban(
                            manager: manager,
                            target: _target!,
                          );
                          return '${_target!.nickname} is unbanned.';
                        }),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
