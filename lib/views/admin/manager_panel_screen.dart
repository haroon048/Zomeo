import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/economy_catalog.dart';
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
          _card('Find User by ID', [
            _field(_idCtrl, 'User Short ID / UID / nickname'),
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
                  : () => _run(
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
                    : () => _run(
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
                          : () => _run(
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
                          : () => _run(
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
