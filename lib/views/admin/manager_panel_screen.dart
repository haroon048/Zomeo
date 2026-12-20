import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/economy_catalog.dart';
import '../../models/admin_user.dart';
import '../../models/store_item.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/entry_effect.dart';

class ManagerPanelScreen extends StatefulWidget {
  const ManagerPanelScreen({super.key});
  @override
  State<ManagerPanelScreen> createState() => _ManagerPanelScreenState();
}

class _ManagerPanelScreenState extends State<ManagerPanelScreen> {
  final _idCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _agencyCtrl = TextEditingController();
  final _bdCtrl = TextEditingController();
  final _newIdCtrl = TextEditingController();
  final _service = ManagerService();
  UserProfile? _target;
  final Set<String> _tags = {};
  StoreItem? _selectedItem;
  bool _busy = false;
  String _role = 'agency';
  String _roleCountry = 'PK';
  static const _allTags = [
    'Host',
    'Agency',
    'BD',
    'Admin',
    'Super Admin',
    'CS',
    'CS Leader',
  ];

  @override
  void dispose() {
    for (final c in [_idCtrl, _reasonCtrl, _agencyCtrl, _bdCtrl, _newIdCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() fn, String ok) async {
    setState(() => _busy = true);
    try {
      await fn();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok)));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _find(AppState state) => _run(() async {
    final user = await _service.findUser(_idCtrl.text);
    if (user == null) throw Exception('User ID not found.');
    if (!state.adminUser!.canManageCountry(user.country)) {
      throw Exception('This ID is outside your country scope.');
    }
    setState(() {
      _target = user;
      _tags
        ..clear()
        ..addAll(user.tags);
      _agencyCtrl.text = user.agencyId;
      _bdCtrl.text = user.bdId;
      _newIdCtrl.text = user.zomeoId;
      if (AdminUser.countryLabels.containsKey(user.country)) {
        _roleCountry = user.country;
      }
    });
  }, 'User loaded.');

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final manager = state.adminUser;
    if (manager == null || !manager.isManager) {
      return const Scaffold(
        body: Center(
          child: Text('Manager access is not enabled for this account.'),
        ),
      );
    }
    final frames = EconomyCatalog.storeItems
        .where((i) => i.category == 'Frame')
        .toList();
    final entries = EconomyCatalog.storeItems
        .where((i) => i.category == 'Entry')
        .toList();
    return Scaffold(
      backgroundColor: const Color(0xFF171006),
      appBar: AppBar(
        backgroundColor: const Color(0xFF171006),
        foregroundColor: Colors.white,
        title: Text(
          manager.isGlobalManager
              ? 'Global Manager Panel'
              : 'Manager Panel (${manager.country})',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _card('Find User by Email / ID', [
            _field(_idCtrl, 'Email / User Short ID / UID / nickname'),
            const SizedBox(height: 10),
            _goldButton('Search ID', _busy ? null : () => _find(state)),
            if (_target != null) ...[
              const SizedBox(height: 12),
              Text(
                '${_target!.nickname} • ID ${_target!.zomeoId.isEmpty ? _target!.uid : _target!.zomeoId} • ${_target!.country} • Lv${_target!.level}',
                style: AppTheme.body(
                  14,
                  color: const Color(0xFFFFD76A),
                  weight: FontWeight.w800,
                ),
              ),
              Text(
                'Tags: ${_target!.tags.isEmpty ? 'none' : _target!.tags.join(', ')} • Agency: ${_target!.agencyId.isEmpty ? '-' : _target!.agencyId} • BD: ${_target!.bdId.isEmpty ? '-' : _target!.bdId}',
                style: AppTheme.body(12, color: Colors.white70),
              ),
            ],
          ]),
          if (manager.isGlobalManager) _panelAccessCard(manager),
          _card('Tag & Frame Powers (Up to 3 Tags + Frames)', [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in _allTags)
                  ChoiceChip(
                    label: Text(tag),
                    selected: _tags.contains(tag),
                    selectedColor: const Color(0xFFFFC400),
                    onSelected: (v) => setState(() {
                      if (v && _tags.length < 3) _tags.add(tag);
                      if (!v) _tags.remove(tag);
                    }),
                  ),
                ActionChip(
                  label: const Text('Clear Tags'),
                  onPressed: () => setState(_tags.clear),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _field(_agencyCtrl, 'Agency ID'),
            const SizedBox(height: 8),
            _field(_bdCtrl, 'BD ID'),
            const SizedBox(height: 10),
            _goldButton(
              'Apply Tags',
              _target == null || _busy
                  ? null
                  : () => _run(
                      () => _service.setTags(
                        manager: manager,
                        target: _target!,
                        tags: _tags.toList(),
                        agencyId: _agencyCtrl.text,
                        bdId: _bdCtrl.text,
                      ),
                      'Tags applied.',
                    ),
            ),
          ]),
          _card('Send Frame / Entry to ID', [
            const Text(
              'Frames (with pic)',
              style: TextStyle(
                color: Color(0xFFFFD76A),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final item in frames)
                  GestureDetector(
                    onTap: () => setState(() => _selectedItem = item),
                    child: Container(
                      width: 86,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF241806),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _selectedItem?.id == item.id
                              ? const Color(0xFFFFC400)
                              : Colors.white24,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          AnimatedDecorationFrame(
                            frameId: item.id,
                            size: 42,
                            animate: false,
                            child: const CircleAvatar(
                              radius: 21,
                              child: Icon(Icons.person),
                            ),
                          ),
                          Text(
                            item.name,
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Entries',
              style: TextStyle(
                color: Color(0xFFFFD76A),
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in entries)
                  ChoiceChip(
                    avatar: Icon(item.icon, size: 16),
                    label: Text(item.name),
                    selected: _selectedItem?.id == item.id,
                    selectedColor: const Color(0xFFFFC400),
                    onSelected: (_) => setState(() => _selectedItem = item),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _goldButton(
              _selectedItem == null
                  ? 'Select frame/entry'
                  : 'Send ${_selectedItem!.name} to ID',
              _target == null || _selectedItem == null || _busy
                  ? null
                  : () => _runConfirm(
                      'Send ${_selectedItem!.name}?',
                      '${_selectedItem!.name} will be sent to ${_target!.nickname} (ID ${_target!.zomeoId}) inventory.',
                      () => _service.grantItem(
                        manager: manager,
                        target: _target!,
                        item: _selectedItem!,
                      ),
                      '${_selectedItem!.name} sent to user inventory.',
                    ),
            ),
          ]),
          _card('Ban / Unban (3 or 7 Days)', [
            _field(_reasonCtrl, 'Reason'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _redButton(
                    'Ban 3 Days',
                    _target == null || _busy
                        ? null
                        : () => _run(
                            () => _service.ban(
                              manager: manager,
                              target: _target!,
                              days: 3,
                              reason: _reasonCtrl.text,
                            ),
                            'Banned for 3 days.',
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _redButton(
                    'Ban 7 Days',
                    _target == null || _busy
                        ? null
                        : () => _run(
                            () => _service.ban(
                              manager: manager,
                              target: _target!,
                              days: 7,
                              reason: _reasonCtrl.text,
                            ),
                            'Banned for 7 days.',
                          ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _goldButton(
                    'Unban',
                    _target == null || _busy
                        ? null
                        : () => _run(
                            () => _service.unban(
                              manager: manager,
                              target: _target!,
                            ),
                            'User unbanned.',
                          ),
                  ),
                ),
              ],
            ),
          ]),
          if (manager.isGlobalManager)
            _card('Global Manager — A to Z', [
              _field(_newIdCtrl, 'New ID number'),
              const SizedBox(height: 8),
              _goldButton(
                'Change ID Number',
                _target == null || _busy
                    ? null
                    : () => _runConfirm(
                        'Change ID number?',
                        '${_target!.nickname} ID ${_target!.zomeoId} will become ${_newIdCtrl.text.trim()}.',
                        () => _service.changeZomeoId(
                          manager: manager,
                          target: _target!,
                          newId: _newIdCtrl.text,
                        ),
                        'ID number changed.',
                      ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Grant VIP',
                style: TextStyle(
                  color: Color(0xFFFFD76A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (var t = 1; t <= 8; t++)
                    ActionChip(
                      label: Text('VIP$t'),
                      onPressed: _target == null
                          ? null
                          : () => _runConfirm(
                              'Grant VIP$t?',
                              'VIP$t (30 days) will be sent to ${_target!.nickname} (ID ${_target!.zomeoId}).',
                              () => _service.grantTier(
                                manager: manager,
                                target: _target!,
                                svip: false,
                                tier: t,
                              ),
                              'VIP$t granted.',
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Grant SVIP',
                style: TextStyle(
                  color: Color(0xFFFFD76A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (var t = 1; t <= 5; t++)
                    ActionChip(
                      label: Text('SVIP$t'),
                      onPressed: _target == null
                          ? null
                          : () => _runConfirm(
                              'Grant SVIP$t?',
                              'SVIP$t (30 days) will be sent to ${_target!.nickname} (ID ${_target!.zomeoId}).',
                              () => _service.grantTier(
                                manager: manager,
                                target: _target!,
                                svip: true,
                                tier: t,
                              ),
                              'SVIP$t granted.',
                            ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Remove / Transfer Host • Agency • BD',
                style: TextStyle(
                  color: Color(0xFFFFD76A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Remove Host Agency'),
                    onPressed: _target == null
                        ? null
                        : () => _run(
                            () => _service.transfer(
                              manager: manager,
                              target: _target!,
                              field: 'hostAgencyId',
                              value: '',
                            ),
                            'Host agency removed.',
                          ),
                  ),
                  ActionChip(
                    label: const Text('Transfer Host Agency'),
                    onPressed: _target == null
                        ? null
                        : () => _run(
                            () => _service.transfer(
                              manager: manager,
                              target: _target!,
                              field: 'hostAgencyId',
                              value: _agencyCtrl.text,
                            ),
                            'Host agency transferred.',
                          ),
                  ),
                  ActionChip(
                    label: const Text('Remove Agency'),
                    onPressed: _target == null
                        ? null
                        : () => _run(
                            () => _service.transfer(
                              manager: manager,
                              target: _target!,
                              field: 'agencyId',
                              value: '',
                            ),
                            'Agency removed.',
                          ),
                  ),
                  ActionChip(
                    label: const Text('Transfer Agency'),
                    onPressed: _target == null
                        ? null
                        : () => _run(
                            () => _service.transfer(
                              manager: manager,
                              target: _target!,
                              field: 'agencyId',
                              value: _agencyCtrl.text,
                            ),
                            'Agency transferred.',
                          ),
                  ),
                  ActionChip(
                    label: const Text('Remove BD'),
                    onPressed: _target == null
                        ? null
                        : () => _run(
                            () => _service.transfer(
                              manager: manager,
                              target: _target!,
                              field: 'bdId',
                              value: '',
                            ),
                            'BD removed.',
                          ),
                  ),
                  ActionChip(
                    label: const Text('Transfer BD'),
                    onPressed: _target == null
                        ? null
                        : () => _run(
                            () => _service.transfer(
                              manager: manager,
                              target: _target!,
                              field: 'bdId',
                              value: _bdCtrl.text,
                            ),
                            'BD transferred.',
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'All frames + entries above can be sent by global manager to any country ID.',
                style: TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ]),
          const SizedBox(height: 8),
          Text(
            EntryEffectOverlay.duration.inSeconds > 0
                ? 'Entry effects play full-screen first when a user joins a room.'
                : '',
            style: const TextStyle(color: Colors.white38, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Future<void> _runConfirm(
    String title,
    String message,
    Future<void> Function() fn,
    String ok,
  ) async {
    final confirmed = await _confirm(title, message);
    if (!confirmed) return;
    await _run(fn, ok);
    if (_target != null) {
      final refreshed = await _service.findUser(_target!.uid);
      if (mounted && refreshed != null) {
        setState(() => _target = refreshed);
      }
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

  Widget _panelAccessCard(AdminUser manager) {
    final isGlobalRole = AdminUser.isGlobalRole(_role);
    return _card('Panel Access — Roles (Super Admin)', [
      const Text(
        'Firebase mein har dafa manual nahi karna. User ko upar email / ID se search karo, role aur country select karke access do. '
        'Email search ke liye user ka ek dafa app mein login hona zaroori hai. Apni khud ki access yahan se change nahi hoti.',
        style: TextStyle(color: Colors.white70, fontSize: 12),
      ),
      const SizedBox(height: 12),
      const Text(
        'Role select karo',
        style: TextStyle(color: Color(0xFFFFD76A), fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final entry in AdminUser.roleLabels.entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: _role == entry.key,
              selectedColor: const Color(0xFFFFC400),
              onSelected: (_) => setState(() => _role = entry.key),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        isGlobalRole ? 'Country: all countries' : 'Country select karo',
        style: const TextStyle(
          color: Color(0xFFFFD76A),
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final entry in AdminUser.countryLabels.entries)
            ChoiceChip(
              label: Text('${entry.value} (${entry.key})'),
              selected: !isGlobalRole && _roleCountry == entry.key,
              selectedColor: const Color(0xFFFFC400),
              onSelected: isGlobalRole
                  ? null
                  : (_) => setState(() => _roleCountry = entry.key),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _goldButton(
              _target == null ? 'Pehle user search karo' : 'Give Panel Access',
              _target == null || _busy || _target!.uid == manager.uid
                  ? null
                  : () async {
                      final ok = await _confirm(
                        'Give panel access?',
                        '${_target!.nickname} ko ${AdminUser.labelForRole(_role)}'
                            '${isGlobalRole ? '' : ' (${AdminUser.countryLabels[_roleCountry]})'} access milegi.',
                      );
                      if (!ok || !mounted) return;
                      await _run(
                        () => _service.grantRole(
                          manager: manager,
                          target: _target!,
                          role: _role,
                          country: _roleCountry,
                        ),
                        'Panel access de di gayi. User app dobara khole to panel dikhega.',
                      );
                    },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _redButton(
              'Remove Access',
              _target == null || _busy || _target!.uid == manager.uid
                  ? null
                  : () async {
                      final ok = await _confirm(
                        'Remove panel access?',
                        '${_target!.nickname} ki panel access khatam ho jayegi.',
                      );
                      if (!ok || !mounted) return;
                      await _run(
                        () => _service.revokeRole(
                          manager: manager,
                          targetUid: _target!.uid,
                          targetNickname: _target!.nickname,
                        ),
                        'Panel access remove kar di.',
                      );
                    },
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Current panel users',
        style: TextStyle(color: Color(0xFFFFD76A), fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      StreamBuilder<List<AdminUser>>(
        stream: _service.panelUsersStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Panel users load nahi hue. Thodi dair baad dobara try karo.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            );
          }
          final users = snapshot.data ?? const <AdminUser>[];
          if (users.isEmpty) {
            return const Text(
              'Abhi koi panel user nahi.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            );
          }
          return Column(
            children: [
              for (final user in users)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.admin_panel_settings_outlined,
                    color: Color(0xFFFFD76A),
                  ),
                  title: Text(
                    user.nickname.isEmpty ? user.uid : user.nickname,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    '${user.roleLabel}${user.country.isEmpty ? '' : ' • ${user.country}'}'
                    '${user.email.isEmpty ? '' : '\n${user.email}'}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  trailing: user.uid == manager.uid
                      ? const Chip(label: Text('You'))
                      : IconButton(
                          icon: const Icon(
                            Icons.person_remove_outlined,
                            color: Colors.redAccent,
                          ),
                          tooltip: 'Remove access',
                          onPressed: _busy
                              ? null
                              : () async {
                                  final ok = await _confirm(
                                    'Remove panel access?',
                                    '${user.nickname.isEmpty ? user.uid : user.nickname} ki panel access khatam ho jayegi.',
                                  );
                                  if (!ok || !mounted) return;
                                  await _run(
                                    () => _service.revokeRole(
                                      manager: manager,
                                      targetUid: user.uid,
                                      targetNickname: user.nickname,
                                    ),
                                    'Panel access remove kar di.',
                                  );
                                },
                        ),
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
      const Text(
        'Recent access history',
        style: TextStyle(color: Color(0xFFFFD76A), fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      StreamBuilder<List<Map<String, dynamic>>>(
        stream: _service.auditStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'History load nahi hui. Thodi dair baad dobara try karo.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            );
          }
          final logs = snapshot.data ?? const <Map<String, dynamic>>[];
          if (logs.isEmpty) {
            return const Text(
              'Abhi koi history nahi.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final log in logs.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${log['action'] == 'grant_role' ? 'Access di' : 'Access remove'}: '
                    '${log['targetNickname'] ?? log['targetUid'] ?? ''}'
                    '${(log['role'] as String? ?? '').isEmpty ? '' : ' • ${AdminUser.labelForRole(log['role'] as String?)}'}'
                    '${(log['country'] as String? ?? '').isEmpty ? '' : ' • ${log['country']}'}',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ),
            ],
          );
        },
      ),
    ]);
  }

  Widget _card(String title, List<Widget> children) => Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xFF241806),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF5C4300)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: AppTheme.display(16, color: const Color(0xFFFFD76A)),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );

  Widget _field(TextEditingController c, String hint) => TextField(
    controller: c,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white38),
      filled: true,
      fillColor: const Color(0xFF171006),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF5C4300)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF5C4300)),
      ),
    ),
  );

  Widget _goldButton(String label, VoidCallback? onTap) => ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFFFC400),
      foregroundColor: Colors.black,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );

  Widget _redButton(String label, VoidCallback? onTap) => ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFE53935),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );
}
