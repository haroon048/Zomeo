import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/economy_catalog.dart';
import '../../models/admin_user.dart';
import '../../models/app_config.dart';
import '../../models/report_item.dart';
import '../../models/room_member.dart';
import '../../models/room_model.dart';
import '../../models/store_item.dart';
import '../../models/user_profile.dart';
import '../../models/wallet_model.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../services/ban_appeal_service.dart';
import '../../services/commission_service.dart';
import '../../services/manager_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/downline_card.dart';
import '../../widgets/panel_records_card.dart';
import '../../widgets/settlement_card.dart';
import '../../widgets/vip_decor.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/entry_effect.dart';
import '../../widgets/profile_badges.dart';
import '../commission/commission_screen.dart';
import 'panel_content_cards.dart';
import '../../widgets/app_popup.dart';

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
  final _coinsCtrl = TextEditingController();
  final _rechargeCtrl = TextEditingController();
  final _resellerLoadCtrl = TextEditingController();
  final _roomTitleCtrl = TextEditingController();
  final _roomAnnouncementCtrl = TextEditingController();
  final _roomBgCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _levelThresholdCtrl = TextEditingController();
  final _giftIdCtrl = TextEditingController();
  final _giftNameCtrl = TextEditingController();
  final _giftPriceCtrl = TextEditingController();
  final _giftCategoryCtrl = TextEditingController(text: 'Popular');
  final _packIdCtrl = TextEditingController();
  final _packCoinsCtrl = TextEditingController();
  final _packPriceCtrl = TextEditingController();
  final _badWordsCtrl = TextEditingController(
    text: AppConfig.defaultBadWords.join(', '),
  );
  final _bannerTitleCtrl = TextEditingController();
  final _bannerTextCtrl = TextEditingController();
  final _noticeCtrl = TextEditingController();
  final _maintenanceCtrl = TextEditingController();
  final _service = ManagerService();
  late Future<ManagerDashboard> _dashboard;
  Future<EarningReport>? _earning;
  StreamSubscription<Map<String, dynamic>>? _configSub;
  Map<String, dynamic> _extras = const {};
  RoomModel? _selectedRoom;
  int _vipDays = 30;
  bool _equipOnGrant = true;
  StoreItem? _tierFrameItem;
  StoreItem? _tierEntryItem;
  bool _priceSvip = false;
  int _priceTier = 1;
  bool _levelReceiving = false;
  int _levelTier = 2;
  int? _assignSendingLevel;
  int? _rechargeDollars;
  RewardPackage _rewardPackage = ManagerService.rewardPackages.first;
  int? _assignReceivingLevel;
  bool _entryEnabled = true;
  bool _levelEntryEnabled = true;
  bool _bannerEnabled = true;
  AppConfig _config = const AppConfig();
  bool _giftEnabled = true;
  bool _maintenance = false;
  bool _configError = false;
  int _reportDays = 1;
  bool _grantSvip = false;
  int _grantTier = 1;
  UserProfile? _target;
  final Set<String> _tags = {};
  StoreItem? _selectedItem;
  bool _busy = false;
  String? _sellerLoadKey;
  String? _sellerLoadIntent;
  String? _sellerRechargeKey;
  String? _sellerRechargeIntent;
  String? _rewardKey;
  String? _rewardIntent;
  String? _resellerLoadKey;
  String? _resellerLoadIntent;
  String _role = 'agency';
  String _roleCountry = 'PK';
  static const _allTags = [
    'Owner',
    'Global Manager',
    'Super Admin',
    'Admin',
    'Manager',
    'Official Live Voice',
    'Coin Seller',
    'Coin Reseller',
    'Assistant',
    'CS Leader',
    'CS',
    'CS Host',
    'Agency',
    'BD',
    'Host',
    'Co-Host',
  ];

  @override
  void initState() {
    super.initState();
    _dashboard = _service.dashboard();
    _priceCtrl.text = '${EconomyCatalog.vipPrices.first}';
    _syncLevelThresholdField();
    _configSub = _service.configStream().listen(
      (config) {
        if (!mounted || config.isEmpty) return;
        setState(() {
          _config = AppConfig.fromMap(config);
          _entryEnabled = _config.entryEffectsEnabled;
          _levelEntryEnabled = _config.entryEnabled(
            svip: _priceSvip,
            tier: _priceTier.clamp(1, _priceSvip ? 5 : 8),
          );
          _bannerEnabled = _config.bannerEnabled;
          _maintenance = config['maintenanceMode'] == true;
          _syncPriceField();
          _syncLevelThresholdField();
          _badWordsCtrl.text = config['badWords'] is List
              ? (config['badWords'] as List).join(', ')
              : AppConfig.defaultBadWords.join(', ');
          _bannerTitleCtrl.text =
              config['bannerTitle'] as String? ?? _bannerTitleCtrl.text;
          _bannerTextCtrl.text =
              config['bannerText'] as String? ?? _bannerTextCtrl.text;
          _noticeCtrl.text = config['notice'] as String? ?? _noticeCtrl.text;
          _maintenanceCtrl.text =
              config['maintenanceMessage'] as String? ?? _maintenanceCtrl.text;
        });
      },
      onError: (_) {
        if (mounted) setState(() => _configError = true);
      },
    );
  }

  @override
  void dispose() {
    _configSub?.cancel();
    for (final c in [
      _idCtrl,
      _reasonCtrl,
      _agencyCtrl,
      _bdCtrl,
      _newIdCtrl,
      _coinsCtrl,
      _rechargeCtrl,
      _resellerLoadCtrl,
      _roomTitleCtrl,
      _roomAnnouncementCtrl,
      _roomBgCtrl,
      _priceCtrl,
      _levelThresholdCtrl,
      _giftIdCtrl,
      _giftNameCtrl,
      _giftPriceCtrl,
      _giftCategoryCtrl,
      _packIdCtrl,
      _packCoinsCtrl,
      _packPriceCtrl,
      _badWordsCtrl,
      _bannerTitleCtrl,
      _bannerTextCtrl,
      _noticeCtrl,
      _maintenanceCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int _panelPrice(bool svip, int tier) => _config.priceFor(
    svip: svip,
    tier: tier,
    fallback: svip
        ? EconomyCatalog.svipPrices[tier.clamp(1, 5) - 1]
        : EconomyCatalog.vipPrices[tier.clamp(1, 8) - 1],
  );

  void _syncPriceField() {
    final tier = _priceTier.clamp(1, _priceSvip ? 5 : 8);
    _priceCtrl.text = '${_panelPrice(_priceSvip, tier)}';
    _levelEntryEnabled = _config.entryEnabled(svip: _priceSvip, tier: tier);
  }

  void _syncLevelThresholdField() {
    _levelThresholdCtrl.text =
        '${_config.levelThreshold(receiving: _levelReceiving, level: _levelTier)}';
  }

  Future<void> _run(Future<void> Function() fn, String ok) async {
    setState(() => _busy = true);
    try {
      await fn();
      if (mounted) AppPopup.show(context, ok);
    } catch (e) {
      if (mounted) {
        AppPopup.show(
          context,
          friendlyErrorText('Action could not complete', e),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runMessage(Future<String> Function() fn) async {
    setState(() => _busy = true);
    try {
      final message = await fn();
      if (mounted) {
        AppPopup.show(context, message);
      }
      await _refreshTarget();
    } catch (e) {
      if (mounted) {
        AppPopup.show(
          context,
          friendlyErrorText('Action could not complete', e),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refreshTarget() async {
    if (_target == null) return;
    final refreshed = await _service.findUser(_target!.uid);
    final extras = await _service.userExtras(_target!.uid);
    if (mounted) {
      setState(() {
        if (refreshed != null) {
          _target = refreshed;
          // Tick state always mirrors what is actually saved.
          _tags
            ..clear()
            ..addAll(refreshed.tags);
          _agencyCtrl.text = refreshed.agencyId;
          _bdCtrl.text = refreshed.bdId;
        }
        _extras = extras;
      });
    }
  }

  Future<void> _find(AppState state) => _run(() async {
    final user = await _service.findUser(_idCtrl.text);
    if (user == null) throw Exception('User ID not found.');
    final actor = state.effectiveAdminUser;
    if (actor == null || !actor.canManageCountry(user.country)) {
      throw Exception('This ID is outside your country scope.');
    }
    setState(() {
      _target = user;
      _assignSendingLevel = null;
      _assignReceivingLevel = null;
      _rechargeDollars = null;
      _rechargeCtrl.clear();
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
    _extras = await _service.userExtras(user.uid);
    if (mounted) setState(() {});
  }, 'User loaded.');

  Widget _tagTile(String tag) {
    final selected = _tags.contains(tag);
    return GestureDetector(
      onTap: () => setState(() {
        if (selected) {
          _tags.remove(tag);
        } else {
          _tags.add(tag);
          // Manager and Global Manager are separate tags:
          // ticking one unticks the other.
          if (tag == 'Manager') _tags.remove('Global Manager');
          if (tag == 'Global Manager') _tags.remove('Manager');
        }
      }),
      child: Container(
        width: 108,
        height: 86,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: selected
              ? AppTheme.selection.withValues(alpha: 0.18)
              : AppTheme.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppTheme.selection : Colors.white24,
            width: 2,
          ),
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 44,
                  child: Center(
                    child: RoleTagPill(
                      label: tag,
                      height: tag == 'Coin Seller' ? 23 : 26,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tag,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selected ? AppTheme.selection : Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (selected)
              const Positioned(
                top: 0,
                right: 0,
                child: Icon(
                  Icons.check_circle,
                  size: 16,
                  color: AppTheme.selection,
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final manager = state.effectiveAdminUser;
    if (manager == null || !state.canSeeManagerPanel) {
      return const Scaffold(
        body: ProBackground(
          child: Center(
            child: Text('Manager access is not enabled for this account.'),
          ),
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
      backgroundColor: AppTheme.bg,
      appBar: PanelAppBar(
        title: manager.isGlobalManager
            ? 'Global Manager Panel'
            : 'Manager Panel (${manager.country})',
        subtitle: 'Users, rooms, prices and settings',
        icon: Icons.admin_panel_settings_outlined,
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _dashboardCard(manager),
              _card('Find User by Email / ID', [
                _field(_idCtrl, 'Email / User Short ID / UID / nickname'),
                const SizedBox(height: 10),
                _goldButton('Search ID', _busy ? null : () => _find(state)),
                if (_target != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    '${_target!.nickname} • ID ${_target!.zomeoId.isEmpty ? _target!.uid : _target!.zomeoId} • ${_target!.country}',
                    style: AppTheme.body(
                      14,
                      color: AppTheme.champagne,
                      weight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Tags: ${_target!.tags.isEmpty ? 'none' : _target!.tags.join(', ')} • Agency: ${_target!.agencyId.isEmpty ? '-' : _target!.agencyId} • BD: ${_target!.bdId.isEmpty ? '-' : _target!.bdId}',
                    style: AppTheme.body(12, color: Colors.white70),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _profileLine(),
                    style: AppTheme.body(12, color: Colors.white70),
                  ),
                ],
              ]),
              _userActionsCard(manager),
              if (manager.isGlobalManager) _assignLevelCard(manager, state),
              if (manager.isGlobalManager) _rechargeCard(manager),
              if (manager.isGlobalManager) _rewardPackagesCard(manager),
              if (manager.isGlobalManager) _coinResellerCard(manager),
              if (manager.isGlobalManager)
                const PanelRecordsCard(role: 'globalmanager'),
              if (manager.isGlobalManager)
                CommissionSettingsCard(service: CommissionService()),
              if (manager.isGlobalManager)
                const SettlementCard(canRun: true),
              if (manager.isGlobalManager) const DownlineCard(),
              if (manager.isGlobalManager) const GiftCreationCard(),
              if (manager.isGlobalManager) const HomeBannerCard(),
              if (manager.isGlobalManager) _hierarchyRepairCard(manager),
              if (manager.isGlobalManager) _panelAccessCard(manager),
              _card('Tag & Frame Powers (All Tags + Frames)', [
                // Exact supplied tag artwork tiles (Assistant, Coin
                // Seller, Official Live Voice and every role tag),
                // same professional set as the frame grid below:
                // tap to tick, gold border + check when selected.
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final tag in _allTags) _tagTile(tag),
                    GestureDetector(
                      onTap: () => setState(_tags.clear),
                      child: Container(
                        width: 108,
                        height: 86,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white24, width: 2),
                        ),
                        child: const Text(
                          'Clear Tags',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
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
                      : () => _run(() async {
                          await _service.setTags(
                            manager: manager,
                            target: _target!,
                            tags: _tags.toList(),
                            agencyId: _agencyCtrl.text,
                            bdId: _bdCtrl.text,
                          );
                          await _refreshTarget();
                        }, 'Tags applied.'),
                ),
              ]),
              _card('Frame / Tag Control — Send Frame / Entry to ID', [
                _tierControl(manager, frames, entries),
                const SizedBox(height: 16),
                const Text(
                  'Moving Frames — Owner / Official / Global Manager',
                  style: TextStyle(
                    color: AppTheme.champagne,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                _note(
                  'These supplied moving frames play on the profile '
                  'and mic seat. Select one and send it to the ID '
                  'above; Owner and Global Manager can only be sent '
                  'by a Global Manager.',
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final item in frames.where(
                      (i) => AnimatedDecorationFrame.isMovingFrame(i.id),
                    ))
                      GestureDetector(
                        onTap: () => setState(() => _selectedItem = item),
                        child: Container(
                          width: 104,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selectedItem?.id == item.id
                                  ? AppTheme.selection
                                  : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              AnimatedDecorationFrame(
                                frameId: item.id,
                                size: 54,
                                animate: true,
                                child: const CircleAvatar(
                                  radius: 27,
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
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Frames (with pic)',
                  style: TextStyle(
                    color: AppTheme.champagne,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final item in frames.where(
                      (i) => !AnimatedDecorationFrame.isMovingFrame(i.id),
                    ))
                      GestureDetector(
                        onTap: () => setState(() => _selectedItem = item),
                        child: Container(
                          width: 86,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppTheme.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _selectedItem?.id == item.id
                                  ? AppTheme.selection
                                  : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              AnimatedDecorationFrame(
                                frameId: item.id,
                                size: 42,
                                animate: true,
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
                    color: AppTheme.champagne,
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
                        selectedColor: AppTheme.selection,
                        onSelected: (_) => setState(() => _selectedItem = item),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Equip immediately after sending',
                    style: TextStyle(color: Colors.white),
                  ),
                  value: _equipOnGrant,
                  activeThumbColor: AppTheme.selection,
                  onChanged: (v) => setState(() => _equipOnGrant = v),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _goldButton(
                        _selectedItem == null
                            ? 'Select frame/entry'
                            : 'Send ${_selectedItem!.name} to ID',
                        _target == null || _selectedItem == null || _busy
                            ? null
                            : () async {
                                final ok = await _confirm(
                                  'Send ${_selectedItem!.name}?',
                                  '${_selectedItem!.name} will be sent to ${_target!.nickname} '
                                      '(ID ${_target!.zomeoId})'
                                      '${_equipOnGrant ? ' and equipped' : ''}.',
                                );
                                if (!ok || !mounted) return;
                                await _runMessage(
                                  () => _service.grantItem(
                                    manager: manager,
                                    target: _target!,
                                    item: _selectedItem!,
                                    equip: _equipOnGrant,
                                  ),
                                );
                              },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _redButton(
                        'Remove from ID',
                        _target == null || _selectedItem == null || _busy
                            ? null
                            : () async {
                                final ok = await _confirm(
                                  'Remove ${_selectedItem!.name}?',
                                  '${_selectedItem!.name} will be removed from ${_target!.nickname}.',
                                );
                                if (!ok || !mounted) return;
                                await _runMessage(
                                  () => _service.revokeItem(
                                    manager: manager,
                                    target: _target!,
                                    item: _selectedItem!,
                                  ),
                                );
                              },
                      ),
                    ),
                  ],
                ),
              ]),
              _card('ID Ban / Unban', [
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
                      child: _redButton(
                        'Ban Permanent',
                        _target == null || _busy
                            ? null
                            : () => _run(
                                () => _service.ban(
                                  manager: manager,
                                  target: _target!,
                                  days: 0,
                                  reason: _reasonCtrl.text,
                                ),
                                'Permanently banned.',
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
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
              _card('Ban Appeals — Contact Manager', [
                StreamBuilder<List<BanAppeal>>(
                  stream: BanAppealService().appealsStream(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return const Text(
                        'Ban appeals could not load. Please try again in a moment.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
                      );
                    }
                    final appeals = snapshot.data ?? const <BanAppeal>[];
                    if (appeals.isEmpty) {
                      return const Text(
                        'No ban appeals yet. When a banned user contacts '
                        'the manager from the ban popup or the login '
                        'screen, the appeal will show here.',
                        style: TextStyle(color: AppTheme.muted, fontSize: 12.5),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final appeal in appeals.take(20)) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.card2,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppTheme.line),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  [
                                    if (appeal.zomeoId.isNotEmpty)
                                      'ID ${appeal.zomeoId}',
                                    if (appeal.email.isNotEmpty) appeal.email,
                                    appeal.status == 'open'
                                        ? 'Open'
                                        : 'Reviewed',
                                  ].join('  •  '),
                                  style: const TextStyle(
                                    color: AppTheme.champagne,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  appeal.message,
                                  style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 13,
                                  ),
                                ),
                                if (appeal.status == 'open') ...[
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _run(
                                              () => BanAppealService()
                                                  .markReviewed(appeal.id),
                                              'Appeal marked reviewed.',
                                            ),
                                      child: const Text('Mark reviewed'),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    );
                  },
                ),
              ]),
              if (manager.isGlobalManager)
                _card('Global Manager — A to Z', [
                  _field(_newIdCtrl, 'New ID number'),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Golden Colourful ID Badge',
                      style: TextStyle(color: Colors.white),
                    ),
                    subtitle: const Text(
                      'Golden wings and crown badge with rainbow ID number.',
                      style: TextStyle(color: AppTheme.muted, fontSize: 12),
                    ),
                    value: _target?.goldenId ?? false,
                    activeThumbColor: AppTheme.selection,
                    onChanged: _target == null || _busy
                        ? null
                        : (v) => _run(
                            () => _service.setGoldenId(
                              manager: manager,
                              target: _target!,
                              golden: v,
                            ),
                            v
                                ? 'Golden ID badge turned ON.'
                                : 'Golden ID badge turned OFF.',
                          ).then((_) => _refreshTarget()),
                  ),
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
                    'VIP/SVIP grants are done from the Frame / Tag Control section above. '
                    'Remove them from here:',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var t = 1; t <= 8; t++)
                        ActionChip(
                          label: Text('Remove VIP$t'),
                          onPressed: _target == null || _busy
                              ? null
                              : () => _runMessage(
                                  () => _service.removeTier(
                                    manager: manager,
                                    target: _target!,
                                    svip: false,
                                    tier: t,
                                  ),
                                ),
                        ),
                      for (var t = 1; t <= 5; t++)
                        ActionChip(
                          label: Text('Remove SVIP$t'),
                          onPressed: _target == null || _busy
                              ? null
                              : () => _runMessage(
                                  () => _service.removeTier(
                                    manager: manager,
                                    target: _target!,
                                    svip: true,
                                    tier: t,
                                  ),
                                ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Remove / Transfer Host • Agency • BD',
                    style: TextStyle(
                      color: AppTheme.champagne,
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
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ]),
              _roomCard(manager),
              if (manager.isGlobalManager) _priceCard(manager),
              if (manager.isGlobalManager) _levelThresholdCard(manager),
              if (manager.isGlobalManager) _giftCard(manager),
              _earningCard(manager),
              _settingsCard(manager),
              _permissionsCard(manager),
              const SizedBox(height: 8),
              Text(
                EntryEffectOverlay.duration.inSeconds > 0
                    ? 'Entry effects play full-screen first when a user joins a room.'
                    : '',
                style: TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
            ],
          ),
        ),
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
    return _card('Panel Access — Roles (Manager / Super Admin)', [
      const Text(
        'Search for the user above by email or ID, select a role and country, and grant access. '
        'For email search, the user must have logged in to the app at least once. You cannot change your own access from here.',
        style: TextStyle(color: Colors.white70, fontSize: 12),
      ),
      const SizedBox(height: 12),
      const Text(
        'Select a role',
        style: TextStyle(
          color: AppTheme.champagne,
          fontWeight: FontWeight.w800,
        ),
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
              selectedColor: AppTheme.selection,
              onSelected:
                  !_service.isOwner(manager) &&
                      AdminUser.isGlobalRole(entry.key)
                  ? null
                  : (_) => setState(() => _role = entry.key),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Text(
        isGlobalRole ? 'Country: all countries' : 'Select a country',
        style: const TextStyle(
          color: AppTheme.champagne,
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
              selectedColor: AppTheme.selection,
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
              _target == null ? 'Search for a user first' : 'Give Panel Access',
              _target == null || _busy || _target!.uid == manager.uid
                  ? null
                  : () async {
                      final ok = await _confirm(
                        'Give panel access?',
                        '${_target!.nickname} will get ${AdminUser.labelForRole(_role)}'
                            '${isGlobalRole ? '' : ' (${AdminUser.countryLabels[_roleCountry]})'} access.',
                      );
                      if (!ok || !mounted) return;
                      await _run(
                        () => _service.grantRole(
                          manager: manager,
                          target: _target!,
                          role: _role,
                          country: _roleCountry,
                        ),
                        'Panel access has been given. The panel will appear when the user reopens the app.',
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
                        'Panel access for ${_target!.nickname} will be removed.',
                      );
                      if (!ok || !mounted) return;
                      await _run(
                        () => _service.revokeRole(
                          manager: manager,
                          targetUid: _target!.uid,
                          targetNickname: _target!.nickname,
                        ),
                        'Panel access has been removed.',
                      );
                    },
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      const Text(
        'Current panel users',
        style: TextStyle(
          color: AppTheme.champagne,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      StreamBuilder<List<AdminUser>>(
        stream: _service.panelUsersStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Could not load panel users. Please try again in a little while.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            );
          }
          final users = snapshot.data ?? const <AdminUser>[];
          if (users.isEmpty) {
            return const Text(
              'There are no panel users yet.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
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
                    color: AppTheme.champagne,
                  ),
                  title: Text(
                    user.nickname.isEmpty ? user.uid : user.nickname,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    '${user.roleLabel}${user.country.isEmpty ? '' : ' • ${user.country}'}'
                    '${user.email.isEmpty ? '' : '\n${user.email}'}',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  trailing: user.uid == manager.uid
                      ? const Chip(label: Text('You'))
                      : !_service.isOwner(manager) &&
                            AdminUser.isGlobalRole(user.role)
                      ? const Chip(label: Text('Owner only'))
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
                                    'Panel access for ${user.nickname.isEmpty ? user.uid : user.nickname} will be removed.',
                                  );
                                  if (!ok || !mounted) return;
                                  await _run(
                                    () => _service.revokeRole(
                                      manager: manager,
                                      targetUid: user.uid,
                                      targetNickname: user.nickname,
                                    ),
                                    'Panel access has been removed.',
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
        style: TextStyle(
          color: AppTheme.champagne,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      StreamBuilder<List<Map<String, dynamic>>>(
        stream: _service.auditStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Text(
              'Could not load history. Please try again in a little while.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            );
          }
          final logs = snapshot.data ?? const <Map<String, dynamic>>[];
          if (logs.isEmpty) {
            return const Text(
              'There is no history yet.',
              style: TextStyle(color: AppTheme.muted, fontSize: 12),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final log in logs.take(8))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '${log['action'] == 'grant_role' ? 'Access given' : 'Access removed'}: '
                    '${log['targetNickname'] ?? log['targetUid'] ?? ''}'
                    '${(log['role'] as String? ?? '').isEmpty ? '' : ' • ${AdminUser.labelForRole(log['role'] as String?)}'}'
                    '${(log['country'] as String? ?? '').isEmpty ? '' : ' • ${log['country']}'}',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ),
            ],
          );
        },
      ),
    ]);
  }

  String _profileLine() {
    final target = _target!;
    final wallet = _extras['wallet'] as Map<String, dynamic>?;
    final moderation = _extras['moderation'] as Map<String, dynamic>?;
    final admin = _extras['admin'] as Map<String, dynamic>?;
    final parts = <String>[
      if (target.gender.isNotEmpty) target.gender,
      if (target.age > 0) 'Age ${target.age}',
      if (target.bio.isNotEmpty) target.bio,
      'VIP ${target.vipTier} • SVIP ${target.svipTier}',
      if (target.equippedFrameId.isNotEmpty) 'Frame: ${target.equippedFrameId}',
      if (target.equippedEntryId.isNotEmpty) 'Entry: ${target.equippedEntryId}',
      if (wallet != null)
        'Coins: ${wallet['coins'] ?? 0} • Beans: ${wallet['beans'] ?? 0}',
      if (moderation != null) 'Moderation: ${moderation['status'] ?? '-'}',
      if (admin != null)
        'Panel role: ${AdminUser.labelForRole(admin['role'] as String?)}',
    ];
    return parts.join('\n');
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(
      text,
      style: const TextStyle(
        color: AppTheme.champagne,
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _note(String text) => Text(
    text,
    style: AppTheme.body(12, weight: FontWeight.w600, color: AppTheme.muted),
  );

  Widget _stat(String label, String value) => Container(
    width: 104,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppTheme.bg.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.selection.withValues(alpha: 0.22)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.champagne,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: AppTheme.body(
            11,
            weight: FontWeight.w600,
            color: AppTheme.muted,
          ),
        ),
      ],
    ),
  );

  Widget _dashboardCard(AdminUser manager) {
    return _card('Dashboard', [
      FutureBuilder<ManagerDashboard>(
        future: _dashboard,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _note(
              'Could not load the dashboard. Please try refreshing.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.selection),
            );
          }
          final data = snapshot.data!;
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _stat('Online in rooms', '${data.onlineInRooms}'),
              _stat('Live rooms', '${data.liveRooms}/${data.totalRooms}'),
              _stat('Total users', '${data.totalUsers}'),
              _stat('VIP users', '${data.vipUsers}'),
              _stat('SVIP users', '${data.svipUsers}'),
              _stat(
                'Today gift coins',
                data.todayBlocked
                    ? 'Unavailable'
                    : '${data.todayGiftCoins ?? 0}',
              ),
              _stat(
                'Today gifts',
                data.todayBlocked
                    ? 'Unavailable'
                    : '${data.todayGiftCount ?? 0}',
              ),
            ],
          );
        },
      ),
      const SizedBox(height: 10),
      _goldButton(
        'Refresh Dashboard',
        _busy ? null : () => setState(() => _dashboard = _service.dashboard()),
      ),
      const SizedBox(height: 6),
      _note(
        'Online counts users currently in rooms. '
        'Earnings shown are for today.',
      ),
    ]);
  }

  Widget _userActionsCard(AdminUser manager) {
    final owner = _service.isOwner(manager);
    return _card('User Management — Role / Mute / Free Coins', [
      _label('Give a role (search for a user first)'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final entry in const [
            ('owner', 'Owner'),
            ('globalmanager', 'Global Manager'),
            ('manager', 'Manager'),
            ('superadmin', 'Super Admin'),
            ('admin', 'Admin'),
            ('host', 'Host'),
            ('cohost', 'Co-Host'),
            ('none', 'Remove Role'),
          ])
            ActionChip(
              label: Text(entry.$2),
              onPressed:
                  _target == null ||
                      _busy ||
                      ((entry.$1 == 'owner' ||
                              entry.$1 == 'globalmanager' ||
                              entry.$1 == 'manager' ||
                              entry.$1 == 'superadmin') &&
                          !owner)
                  ? null
                  : () async {
                      final ok = await _confirm(
                        '${entry.$2} role?',
                        '${_target!.nickname} will get the ${entry.$2} role.',
                      );
                      if (!ok || !mounted) return;
                      await _runMessage(
                        () => _service.setUserRole(
                          manager: manager,
                          target: _target!,
                          role: entry.$1,
                        ),
                      );
                    },
            ),
        ],
      ),
      if (!owner)
        _note(
          'Only the Global Manager can give the Owner, Global Manager, Manager or Super Admin role.',
        ),
      const SizedBox(height: 12),
      _label('Mute / Unmute (1 day)'),
      Row(
        children: [
          Expanded(
            child: _redButton(
              'Mute',
              _target == null || _busy
                  ? null
                  : () => _run(
                      () => _service.setMuted(
                        manager: manager,
                        target: _target!,
                        muted: true,
                      ),
                      'User muted for 1 day.',
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _goldButton(
              'Unmute',
              _target == null || _busy
                  ? null
                  : () => _run(
                      () => _service.setMuted(
                        manager: manager,
                        target: _target!,
                        muted: false,
                      ),
                      'User unmuted.',
                    ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _label('Free Coins (Global Manager only)'),
      _field(_coinsCtrl, 'Coins amount, for example 50000'),
      const SizedBox(height: 8),
      _goldButton(
        'Send Free Coins',
        _target == null || _busy || !manager.isGlobalManager
            ? null
            : () async {
                final amount = int.tryParse(_coinsCtrl.text.trim()) ?? 0;
                final ok = await _confirm(
                  'Send $amount coins?',
                  '$amount free coins will be sent to ${_target!.nickname} '
                      '(ID ${_target!.zomeoId}).',
                );
                if (!ok || !mounted) return;
                await _run(
                  () => _service.grantFreeCoins(
                    manager: manager,
                    target: _target!,
                    amount: amount,
                  ),
                  '$amount coins have been sent.',
                );
                await _refreshTarget();
              },
      ),
      if (manager.isGlobalManager) ...[
        const SizedBox(height: 8),
        _goldButton(
          'Load Coin Seller Wallet',
          _target == null || _busy || !manager.isGlobalManager
              ? null
              : () async {
                  final amount = int.tryParse(_coinsCtrl.text.trim()) ?? 0;
                  final loadIntent = 'load|${_target!.uid}|$amount';
                  if (_sellerLoadIntent != loadIntent) {
                    _sellerLoadIntent = loadIntent;
                    _sellerLoadKey =
                        'coin_seller_load_${manager.uid}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
                  }
                  final ok = await _confirm(
                    'Load Coin Seller wallet?',
                    '$amount coins will be loaded into the separate '
                        'Coin Seller wallet of ${_target!.nickname} '
                        '(ID ${_target!.zomeoId}). Their personal wallet '
                        'will not change.',
                  );
                  if (!ok || !mounted) return;
                  await _run(() async {
                    await _service.loadCoinSellerWallet(
                      manager: manager,
                      target: _target!,
                      amount: amount,
                      idempotencyKey: _sellerLoadKey,
                    );
                    _sellerLoadKey = null;
                    _sellerLoadIntent = null;
                  }, 'Coin Seller wallet loaded with $amount coins.');
                  await _refreshTarget();
                },
        ),
        _note(
          'Coin Seller wallet is separate from the personal wallet. '
          'Recharge and Transfer deduct only from the Coin Seller wallet.',
        ),
      ],
    ]);
  }

  Widget _levelChip({
    required String label,
    required bool selected,
    required bool current,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 46,
        padding: const EdgeInsets.symmetric(vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppTheme.selection : AppTheme.card2,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: current && !selected
                ? AppTheme.champagne
                : selected
                ? AppTheme.selection
                : AppTheme.line,
            width: current ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? const Color(0xFF2A1503) : Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  /// Assign any Sending (LV) / Receiving (heart) level to the
  /// searched ID. All levels 0-70 are shown; tapping Apply sets
  /// the ID's Exp to that level and the badge updates on the ID
  /// in real time (profile, Me, seat, chat, Fans).

  String _fmtCoins(int value) {
    final text = '$value';
    final buffer = StringBuffer();
    for (var i = 0; i < text.length; i++) {
      if (i > 0 && (text.length - i) % 3 == 0) buffer.write(',');
      buffer.write(text[i]);
    }
    return buffer.toString();
  }

  /// Recharge / Send (Global Manager only): search an ID above,
  /// select dollars, Send. The ID gets the Coin Seller portal
  /// (Coin Seller Panel row in its Me menu) and dollars x 60,000
  /// coins in its separate Coin Seller wallet. No payment is
  /// taken in the app; send only after payment is confirmed
  /// outside the app.
  Widget _rechargeCard(AdminUser manager) {
    final target = _target;
    final custom = int.tryParse(_rechargeCtrl.text.trim());
    final dollars = custom ?? _rechargeDollars ?? 0;
    final coins = ManagerService.rechargeCoinsForDollars(dollars);
    final valid = dollars >= 1 && dollars <= ManagerService.rechargeMaxDollars;
    final alreadySeller =
        target != null &&
        target.tags.any(
          (t) =>
              t.trim().toLowerCase() == 'coin seller' ||
              t.trim().toLowerCase() == 'coin seller vip',
        );
    return _card('Recharge / Send — Coin Seller Portal', [
      _note(
        'Search for a user ID above first, then select the '
        'recharge dollars and tap Send. Rate: 1 Dollar = 60,000 '
        'Coins. Send opens the Coin Seller portal on that ID '
        '(Coin Seller Panel in its Me menu) and adds the coins '
        'to its separate Coin Seller wallet. The personal wallet '
        'is not touched. No payment is taken in the app — send '
        'only after payment is confirmed outside the app.',
      ),
      const SizedBox(height: 10),
      if (target == null)
        _note('No ID searched yet.')
      else
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.bg.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppTheme.selection.withValues(alpha: 0.30),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppTheme.card2,
                backgroundImage: target.avatarUrl.isEmpty
                    ? null
                    : NetworkImage(target.avatarUrl),
                child: target.avatarUrl.isEmpty
                    ? const Icon(Icons.person, color: AppTheme.champagne)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      target.nickname,
                      style: AppTheme.body(
                        15,
                        color: AppTheme.champagne,
                        weight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'ID ${target.zomeoId.isEmpty ? target.uid : target.zomeoId}',
                      style: AppTheme.body(12, color: Colors.white70),
                    ),
                    Text(
                      alreadySeller
                          ? 'Coin Seller portal is already open on this ID.'
                          : 'Coin Seller portal will open on this ID.',
                      style: AppTheme.body(
                        12,
                        color: AppTheme.selection,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 12),
      _label('Recharge amount (Dollar)'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final amount in ManagerService.rechargeQuickDollars)
            GestureDetector(
              onTap: _busy
                  ? null
                  : () => setState(() {
                      _rechargeDollars = amount;
                      _rechargeCtrl.clear();
                    }),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: custom == null && _rechargeDollars == amount
                      ? AppTheme.selection
                      : AppTheme.card2,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: custom == null && _rechargeDollars == amount
                        ? AppTheme.selection
                        : AppTheme.line,
                  ),
                ),
                child: Text(
                  '\$$amount',
                  style: TextStyle(
                    color: custom == null && _rechargeDollars == amount
                        ? const Color(0xFF2A1503)
                        : Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _rechargeCtrl,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Or type custom dollars, for example 25',
          hintStyle: const TextStyle(color: AppTheme.muted),
          filled: true,
          fillColor: AppTheme.bg.withValues(alpha: 0.45),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: AppTheme.selection.withValues(alpha: 0.30),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: AppTheme.selection.withValues(alpha: 0.30),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          const CoinIcon(size: 26),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              valid
                  ? '\$$dollars = ${_fmtCoins(coins)} coins to the Coin Seller wallet'
                  : 'Select dollars to see the coins.',
              style: AppTheme.body(
                14,
                color: AppTheme.champagne,
                weight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      if (dollars > ManagerService.rechargeMaxDollars) ...[
        const SizedBox(height: 6),
        _note(
          'One Send can be at most '
          '\$${ManagerService.rechargeMaxDollars}. '
          'Send a bigger recharge in two parts.',
        ),
      ],
      const SizedBox(height: 12),
      _goldButton(
        'Send Recharge',
        target == null || _busy || !valid
            ? null
            : () async {
                final rechargeIntent = 'recharge|${target.uid}|$dollars';
                if (_sellerRechargeIntent != rechargeIntent) {
                  _sellerRechargeIntent = rechargeIntent;
                  _sellerRechargeKey =
                      'coin_seller_recharge_${manager.uid}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
                }
                final ok = await _confirm(
                  'Send \$$dollars recharge?',
                  '${_fmtCoins(coins)} coins will be added to the '
                      'separate Coin Seller wallet of '
                      '${target.nickname} (ID ${target.zomeoId}). '
                      '${alreadySeller ? 'Their Coin Seller portal is already open.' : 'Their Coin Seller portal will open (Coin Seller Panel in the Me menu).'} '
                      'Their personal wallet will not change.',
                );
                if (!ok || !mounted) return;
                await _runMessage(() async {
                  final result = await _service.rechargeCoinSellerPortal(
                    manager: manager,
                    target: target,
                    dollars: dollars,
                    idempotencyKey: _sellerRechargeKey,
                  );
                  _sellerRechargeKey = null;
                  _sellerRechargeIntent = null;
                  return '\$$dollars recharge sent: '
                      '${_fmtCoins(result.coins)} coins added to the '
                      'Coin Seller wallet of ${target.nickname}.'
                      '${result.portalOpened ? ' Coin Seller portal opened on this ID.' : ''}';
                });
              },
      ),
    ]);
  }

  /// Reward Packages (Global Manager only): search an ID above,
  /// select one package, Send. Coins go to the ID's personal
  /// wallet and the VIP tier + duration apply in the same
  /// transaction. This is separate from Recharge / Send above:
  /// recharge loads the Coin Seller portal wallet at
  /// 1 Dollar = 60,000 Coins, a reward package is coins + VIP.
  Widget _rewardPackagesCard(AdminUser manager) {
    final target = _target;
    return _card('Reward Packages — Coins + VIP', [
      _note(
        'Global Manager only. Search for a user ID above first, '
        'then select a package and tap Send. Coins are added to '
        'the personal wallet of that ID and the VIP level and '
        'duration apply together in one send. This is not the '
        'Coin Seller recharge above and does not touch the Coin '
        'Seller wallet.',
      ),
      const SizedBox(height: 10),
      if (target == null)
        _note('No ID searched yet.')
      else
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppTheme.card2,
              backgroundImage: target.avatarUrl.isEmpty
                  ? null
                  : NetworkImage(target.avatarUrl),
              child: target.avatarUrl.isEmpty
                  ? const Icon(Icons.person, color: AppTheme.champagne)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    target.nickname,
                    style: AppTheme.body(
                      15,
                      color: AppTheme.champagne,
                      weight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'ID ${target.zomeoId.isEmpty ? target.uid : target.zomeoId}',
                    style: AppTheme.body(12, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final package in ManagerService.rewardPackages)
            GestureDetector(
              onTap: _busy
                  ? null
                  : () => setState(() => _rewardPackage = package),
              child: Container(
                width: 150,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.bg.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _rewardPackage.name == package.name
                        ? AppTheme.selection
                        : AppTheme.line,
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
                        Expanded(
                          child: Text(
                            '${_fmtCoins(package.coins)} coins',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Image.asset(
                      VipStyle.tagAsset(package.vipTier),
                      width: 58,
                      height: 17,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, _, _) => Text(
                        'VIP ${package.vipTier}',
                        style: const TextStyle(
                          color: AppTheme.champagne,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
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
        target == null
            ? 'Search for a user ID first'
            : 'Send ${_rewardPackage.name} to ${target.nickname}',
        target == null || _busy
            ? null
            : () async {
                final rewardIntent =
                    'reward|${target.uid}|${_rewardPackage.name}';
                if (_rewardIntent != rewardIntent) {
                  _rewardIntent = rewardIntent;
                  _rewardKey =
                      'global_reward_${manager.uid}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
                }
                final ok = await _confirm(
                  'Send ${_rewardPackage.name}?',
                  '${_fmtCoins(_rewardPackage.coins)} coins and '
                      'VIP ${_rewardPackage.vipTier} '
                      '(${_rewardPackage.durationLabel}) will be '
                      'sent to ${target.nickname} '
                      '(ID ${target.zomeoId}). The coins go to '
                      'their personal wallet, not the Coin Seller '
                      'wallet.',
                );
                if (!ok || !mounted) return;
                await _runMessage(() async {
                  final message = await _service.sendRewardPackage(
                    manager: manager,
                    target: target,
                    package: _rewardPackage,
                    idempotencyKey: _rewardKey,
                  );
                  _rewardKey = null;
                  _rewardIntent = null;
                  return message;
                });
              },
      ),
    ]);
  }

  /// Coin Reseller (Global Manager only, new role Dec 27,
  /// 2026): search an ID above, give or remove the Coin
  /// Reseller tag, and load the separate reseller wallet.
  /// The tag opens the Coin Reseller Panel in that ID's Me
  /// menu and shows on profile, chat and room; removing it
  /// closes the panel. A lower panel can never give it.
  Widget _coinResellerCard(AdminUser manager) {
    final target = _target;
    final isReseller =
        target != null &&
        target.tags.any((t) => t.trim().toLowerCase() == 'coin reseller');
    return _card('Coin Reseller — Tag & Wallet', [
      _note(
        'Global Manager only. Search for a user ID above first. '
        'Give the Coin Reseller tag and the Coin Reseller Panel '
        'opens in their Me menu; remove the tag and the panel '
        'closes. Load coins into their separate Coin Reseller '
        'wallet here — their personal wallet is not touched.',
      ),
      const SizedBox(height: 10),
      if (target == null)
        _note('No ID searched yet.')
      else
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: AppTheme.card2,
              backgroundImage: target.avatarUrl.isEmpty
                  ? null
                  : NetworkImage(target.avatarUrl),
              child: target.avatarUrl.isEmpty
                  ? const Icon(Icons.person, color: AppTheme.champagne)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    target.nickname,
                    style: AppTheme.body(
                      15,
                      color: AppTheme.champagne,
                      weight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'ID ${target.zomeoId.isEmpty ? target.uid : target.zomeoId}',
                    style: AppTheme.body(12, color: Colors.white70),
                  ),
                  Text(
                    isReseller
                        ? 'Coin Reseller panel is open on this ID.'
                        : 'Coin Reseller panel is not open on this ID.',
                    style: AppTheme.body(
                      12,
                      color: AppTheme.selection,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const RoleTagPill(label: 'Coin Reseller', height: 22),
          ],
        ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _goldButton(
              'Give Coin Reseller Tag',
              target == null || _busy || isReseller
                  ? null
                  : () async {
                      final ok = await _confirm(
                        'Give Coin Reseller tag?',
                        '${target.nickname} (ID ${target.zomeoId}) will '
                            'get the Coin Reseller tag and the Coin '
                            'Reseller Panel will open in their Me menu.',
                      );
                      if (!ok || !mounted) return;
                      await _runMessage(
                        () => _service.setCoinResellerTag(
                          manager: manager,
                          target: target,
                          grant: true,
                        ),
                      );
                      await _refreshTarget();
                    },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _redButton(
              'Remove Tag',
              target == null || _busy || !isReseller
                  ? null
                  : () async {
                      final ok = await _confirm(
                        'Remove Coin Reseller tag?',
                        'The Coin Reseller Panel will close on '
                            '${target.nickname} (ID ${target.zomeoId}). '
                            'Their reseller wallet balance is kept.',
                      );
                      if (!ok || !mounted) return;
                      await _runMessage(
                        () => _service.setCoinResellerTag(
                          manager: manager,
                          target: target,
                          grant: false,
                        ),
                      );
                      await _refreshTarget();
                    },
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _label('Load Coin Reseller Wallet (coins)'),
      _field(_resellerLoadCtrl, 'Coins amount, for example 500000'),
      const SizedBox(height: 8),
      _goldButton(
        'Load Coin Reseller Wallet',
        target == null || _busy
            ? null
            : () async {
                final amount = int.tryParse(_resellerLoadCtrl.text.trim()) ?? 0;
                final loadIntent = 'reseller_load|${target.uid}|$amount';
                if (_resellerLoadIntent != loadIntent) {
                  _resellerLoadIntent = loadIntent;
                  _resellerLoadKey =
                      'coin_reseller_load_${manager.uid}_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
                }
                final ok = await _confirm(
                  'Load Coin Reseller wallet?',
                  '$amount coins will be loaded into the separate '
                      'Coin Reseller wallet of ${target.nickname} '
                      '(ID ${target.zomeoId}).'
                      '${isReseller ? '' : ' The Coin Reseller tag will also be given so their panel opens.'} '
                      'Their personal wallet will not change.',
                );
                if (!ok || !mounted) return;
                await _run(() async {
                  await _service.loadCoinResellerWallet(
                    manager: manager,
                    target: target,
                    amount: amount,
                    idempotencyKey: _resellerLoadKey,
                  );
                  _resellerLoadKey = null;
                  _resellerLoadIntent = null;
                }, 'Coin Reseller wallet loaded with $amount coins.');
                await _refreshTarget();
              },
      ),
    ]);
  }

  /// Old IDs created before commission parent links existed:
  /// derive the parent from the original grant/host assignment
  /// without changing tags, roles or access.
  Widget _hierarchyRepairCard(AdminUser manager) {
    return _card('Commission Hierarchy Link — Repair Old ID', [
      _note(
        'Search the ID above first. Repair only writes the '
        'commission parent link from the original grant or host '
        'assignment. Tags, panel access and levels do not change, '
        'so nobody is downgraded.',
      ),
      const SizedBox(height: 10),
      _goldButton(
        'Repair Hierarchy Link',
        _target == null || _busy
            ? null
            : () => _run(() async {
                final message = await _service.repairHierarchyLink(
                  manager: manager,
                  target: _target!,
                );
                await _refreshTarget();
                if (mounted) {
                  AppPopup.show(context, message);
                }
              }, 'Hierarchy link repaired.'),
      ),
    ]);
  }

  Widget _assignLevelCard(AdminUser manager, AppState state) {
    final target = _target;
    return _card('Assign Level to ID — Sending / Receiving', [
      _note(
        'Search for a user ID above first. Pick any Sending LV '
        'and Receiving heart level from 0 to 70, then tap Apply. '
        'The level badge on that ID changes in real time. '
        'The outlined level is the ID\'s current level.',
      ),
      const SizedBox(height: 10),
      if (target == null)
        _note('No ID searched yet.')
      else
        StreamBuilder<WalletModel?>(
          stream: state.economyService.walletStream(target.uid),
          builder: (context, snapshot) {
            // Read-back must be the real saved level: while the
            // wallet is loading, or if it cannot load, never show
            // a guessed LV0 as the current level.
            if (snapshot.hasError) {
              return _note(
                'Current level could not load. Please check your '
                'internet connection and search the ID again.',
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return _note('Loading current level...');
            }
            final wallet = snapshot.data;
            final currentSending = state.senderLevelForWallet(wallet);
            final currentReceiving = state.receiverLevelForWallet(wallet);
            final sending = (_assignSendingLevel ?? currentSending).clamp(
              0,
              AppConfig.maxLevel,
            );
            final receiving = (_assignReceivingLevel ?? currentReceiving).clamp(
              0,
              AppConfig.maxLevel,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${target.nickname} • ID ${target.zomeoId.isEmpty ? target.uid : target.zomeoId}',
                  style: AppTheme.body(
                    14,
                    color: AppTheme.champagne,
                    weight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    LevelPill(level: currentSending),
                    const SizedBox(width: 8),
                    CharmPill(value: currentReceiving),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Current level (live)',
                        style: AppTheme.body(12, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _label('Sending Level (LV) — pick any level'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var level = 0; level <= AppConfig.maxLevel; level++)
                      _levelChip(
                        label: 'LV $level',
                        selected: sending == level,
                        current: currentSending == level,
                        onTap: () =>
                            setState(() => _assignSendingLevel = level),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _label('Receiving Level (heart) — pick any level'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var level = 0; level <= AppConfig.maxLevel; level++)
                      _levelChip(
                        label: '♥ $level',
                        selected: receiving == level,
                        current: currentReceiving == level,
                        onTap: () =>
                            setState(() => _assignReceivingLevel = level),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    LevelPill(level: sending),
                    const SizedBox(width: 8),
                    CharmPill(value: receiving),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Selected level to assign',
                        style: AppTheme.body(12, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _goldButton(
                  'Apply Level to ID',
                  _busy
                      ? null
                      : () async {
                          final ok = await _confirm(
                            'Assign level?',
                            '${target.nickname} (ID ${target.zomeoId}) '
                                'will become Sending LV$sending and '
                                'Receiving LV$receiving. The badges on '
                                'the ID will change in real time.',
                          );
                          if (!ok || !mounted) return;
                          setState(() => _busy = true);
                          try {
                            await _service.assignLevels(
                              manager: manager,
                              target: target,
                              sendingLevel: sending,
                              receivingLevel: receiving,
                              config: state.appConfig,
                            );
                            if (!mounted) return;
                            // Clear the selection so the panel only
                            // shows the live current level read back
                            // from the wallet, never a preview that
                            // looks applied before it really is.
                            setState(() {
                              _assignSendingLevel = null;
                              _assignReceivingLevel = null;
                            });
                            AppPopup.show(
                              context,
                              'Level assigned: Sending LV$sending, '
                              'Receiving LV$receiving.',
                            );
                          } catch (e) {
                            if (!mounted) return;
                            setState(() {
                              _assignSendingLevel = null;
                              _assignReceivingLevel = null;
                            });
                            AppPopup.show(
                              context,
                              friendlyErrorText(
                                'Level could not be assigned',
                                e,
                              ),
                            );
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
                ),
              ],
            );
          },
        ),
    ]);
  }

  Widget _tierControl(
    AdminUser manager,
    List<StoreItem> frames,
    List<StoreItem> entries,
  ) {
    if (!manager.isGlobalManager) {
      return _note(
        'Only a Global Manager can grant VIP/SVIP frame+tag. '
        'In the app, purchases are made with coins only from the VIP section.',
      );
    }
    final maxTier = _grantSvip ? 5 : 8;
    final tier = _grantTier.clamp(1, maxTier);
    final price = _grantSvip
        ? EconomyCatalog.svipPrices[tier - 1]
        : EconomyCatalog.vipPrices[tier - 1];
    final label = _grantSvip ? 'SVIP $tier' : 'VIP $tier';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('VIP / SVIP Frame + Tag Grant (send to an ID)'),
        _note(
          'Flow: search for the user ID above, select a level, and tap '
          'Send/Grant. The frame+tag will be applied to the account. '
          'In the app, purchases are made with coins only in the VIP section; the price is $price coins.',
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('VIP 1-8'),
              selected: !_grantSvip,
              selectedColor: AppTheme.selection,
              onSelected: (_) => setState(() {
                _grantSvip = false;
                _grantTier = _grantTier.clamp(1, 8);
              }),
            ),
            ChoiceChip(
              label: const Text('SVIP 1-5'),
              selected: _grantSvip,
              selectedColor: AppTheme.selection,
              onSelected: (_) => setState(() {
                _grantSvip = true;
                _grantTier = _grantTier.clamp(1, 5);
              }),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var t = 1; t <= maxTier; t++)
              GestureDetector(
                onTap: () => setState(() => _grantTier = t),
                child: Container(
                  width: 76,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: tier == t ? AppTheme.selection : Colors.white24,
                      width: 2,
                    ),
                  ),
                  child: Column(
                    children: [
                      if (!_grantSvip)
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            const CircleAvatar(
                              radius: 18,
                              child: Icon(Icons.person, size: 18),
                            ),
                            Image.asset(
                              VipStyle.frameAsset(t),
                              width: 56,
                              height: 56,
                              errorBuilder: (_, _, _) =>
                                  const SizedBox(width: 56, height: 56),
                            ),
                          ],
                        )
                      else
                        const Icon(
                          Icons.workspace_premium,
                          color: AppTheme.champagne,
                          size: 40,
                        ),
                      if (!_grantSvip)
                        Image.asset(
                          VipStyle.tagAsset(t),
                          height: 16,
                          errorBuilder: (_, _, _) => Text(
                            'VIP $t',
                            style: const TextStyle(
                              color: AppTheme.champagne,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        )
                      else
                        Text(
                          'SVIP $t',
                          style: const TextStyle(
                            color: AppTheme.champagne,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      Text(
                        '${_grantSvip ? EconomyCatalog.svipPrices[t - 1] : EconomyCatalog.vipPrices[t - 1]} coins',
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        _label('Duration'),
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
        const SizedBox(height: 6),
        _label('Also equip a frame (optional)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('No extra frame'),
              selected: _tierFrameItem == null,
              selectedColor: AppTheme.selection,
              onSelected: (_) => setState(() => _tierFrameItem = null),
            ),
            for (final item in frames)
              ChoiceChip(
                label: Text(item.name),
                selected: _tierFrameItem?.id == item.id,
                selectedColor: AppTheme.selection,
                onSelected: (_) => setState(() => _tierFrameItem = item),
              ),
          ],
        ),
        const SizedBox(height: 6),
        _label('Also equip an entry (optional)'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('No entry'),
              selected: _tierEntryItem == null,
              selectedColor: AppTheme.selection,
              onSelected: (_) => setState(() => _tierEntryItem = null),
            ),
            for (final item in entries)
              ChoiceChip(
                label: Text(item.name),
                selected: _tierEntryItem?.id == item.id,
                selectedColor: AppTheme.selection,
                onSelected: (_) => setState(() => _tierEntryItem = item),
              ),
          ],
        ),
        const SizedBox(height: 12),
        _goldButton(
          _target == null
              ? 'Search for a user ID first'
              : 'Send/Grant $label to ${_target!.nickname}',
          _target == null || _busy
              ? null
              : () async {
                  final ok = await _confirm(
                    'Grant $label?',
                    '$label frame+tag will be applied to ${_target!.nickname} '
                        '(ID ${_target!.zomeoId})'
                        '${_tierFrameItem == null ? '' : ', frame ${_tierFrameItem!.name} will be equipped'}'
                        '${_tierEntryItem == null ? '' : ', entry ${_tierEntryItem!.name} will be equipped'}.',
                  );
                  if (!ok || !mounted) return;
                  await _runMessage(
                    () => _service.grantTier(
                      manager: manager,
                      target: _target!,
                      svip: _grantSvip,
                      tier: tier,
                      days: _vipDays,
                      frameItem: _tierFrameItem,
                      entryItem: _tierEntryItem,
                    ),
                  );
                },
        ),
      ],
    );
  }

  Widget _roomCard(AdminUser manager) {
    return _card('Room Management — Live Rooms', [
      StreamBuilder<List<RoomModel>>(
        stream: _service.roomsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return _note('Could not load rooms.');
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.selection),
            );
          }
          final rooms = snapshot.data!;
          if (rooms.isEmpty) return _note('There are no rooms yet.');
          // Panel lists every copy (Home dedupes) so duplicate /
          // useless rooms can be selected and deleted here.
          final duplicateIds = RoomModel.duplicateIds(rooms);
          return Column(
            children: [
              if (duplicateIds.isNotEmpty)
                _note(
                  '${duplicateIds.length} duplicate room copies found. '
                  'Select a Duplicate room below and tap Delete Room. '
                  'Home already shows each room only once.',
                ),
              for (final room in rooms.take(50))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    room.locked ? Icons.lock : Icons.meeting_room,
                    color: AppTheme.champagne,
                  ),
                  title: Text(
                    '${room.title} • ID ${room.displayRoomId}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'Host ${room.hostName} • ${room.country} • '
                    'Online ${room.online} • Coins ${room.coins}',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  trailing: _selectedRoom?.id == room.id
                      ? const Chip(label: Text('Selected'))
                      : duplicateIds.contains(room.id)
                      ? const Chip(label: Text('Duplicate'))
                      : room.isPersonalRoom
                      ? const Chip(label: Text('Personal'))
                      : null,
                  onTap: () => setState(() {
                    _selectedRoom = room;
                    _roomTitleCtrl.text = room.title;
                    _roomAnnouncementCtrl.text = room.announcement;
                    _roomBgCtrl.text = room.themeImageUrl;
                  }),
                ),
            ],
          );
        },
      ),
      if (_selectedRoom != null) ...[
        const SizedBox(height: 12),
        _label('Selected: ${_selectedRoom!.title}'),
        _field(_roomTitleCtrl, 'Room name'),
        const SizedBox(height: 8),
        _field(_roomAnnouncementCtrl, 'Announcement'),
        const SizedBox(height: 8),
        _field(_roomBgCtrl, 'Background image URL (https)'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < 7; i++)
              ActionChip(
                label: Text(i == 6 ? 'Home background' : 'BG ${i + 1}'),
                onPressed: _busy
                    ? null
                    : () => _run(
                        () => _service.updateRoom(
                          manager: manager,
                          room: _selectedRoom!,
                          themeIndex: i,
                        ),
                        'Background theme ${i + 1} has been applied.',
                      ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _goldButton(
                'Save Room',
                _busy
                    ? null
                    : () => _run(
                        () => _service.updateRoom(
                          manager: manager,
                          room: _selectedRoom!,
                          title: _roomTitleCtrl.text,
                          announcement: _roomAnnouncementCtrl.text,
                          themeImageUrl: _roomBgCtrl.text,
                        ),
                        'Room has been saved.',
                      ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _goldButton(
                _selectedRoom!.locked ? 'Unlock Room' : 'Lock Room',
                _busy
                    ? null
                    : () => _run(
                        () => _service.updateRoom(
                          manager: manager,
                          room: _selectedRoom!,
                          isLocked: !_selectedRoom!.locked,
                        ),
                        _selectedRoom!.locked
                            ? 'Room has been unlocked.'
                            : 'Room has been locked.',
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _goldButton(
                _target == null
                    ? 'Change host: search for a user'
                    : 'Make ${_target!.nickname} Host',
                _target == null || _busy || !manager.isGlobalManager
                    ? null
                    : () async {
                        final ok = await _confirm(
                          'Change host?',
                          '${_target!.nickname} will become the host of this room.',
                        );
                        if (!ok || !mounted) return;
                        await _run(
                          () => _service.changeRoomHost(
                            manager: manager,
                            room: _selectedRoom!,
                            newHost: _target!,
                          ),
                          'Host has been changed.',
                        );
                      },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _redButton(
                'Delete Room',
                _busy || _selectedRoom!.isPersonalRoom
                    ? null
                    : () async {
                        final ok = await _confirm(
                          'Delete room?',
                          '${_selectedRoom!.title} will be deleted for '
                              'everyone. Use this for a duplicate or '
                              'useless room.',
                        );
                        if (!ok || !mounted) return;
                        await _run(
                          () => _service.closeRoom(
                            manager: manager,
                            room: _selectedRoom!,
                          ),
                          'Room has been deleted.',
                        );
                        if (mounted) setState(() => _selectedRoom = null);
                      },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _label('Room Users (online)'),
        _roomUsers(manager, _selectedRoom!),
      ],
    ]);
  }

  Widget _roomUsers(AdminUser manager, RoomModel room) {
    return StreamBuilder<List<RoomMember>>(
      stream: _service.roomMembersStream(room.id),
      builder: (context, snapshot) {
        if (snapshot.hasError) return _note('Could not load room users.');
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.selection),
          );
        }
        final members = snapshot.data!;
        if (members.isEmpty) return _note('No one is online in this room yet.');
        return Column(
          children: [
            for (final member in members)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${member.nickname} • ID ${member.zomeoId} • ${member.role}',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  'Seat ${member.seatIndex} • ${member.muted ? 'Muted' : 'Unmuted'} • VIP ${member.vipTier}',
                  style: TextStyle(color: AppTheme.muted),
                ),
                trailing: PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white70),
                  onSelected: (action) async {
                    if (action == 'kick') {
                      await _run(
                        () => _service.kickRoomUser(
                          manager: manager,
                          room: room,
                          uid: member.uid,
                          nickname: member.nickname,
                        ),
                        '${member.nickname} has been kicked.',
                      );
                    } else if (action == 'ban') {
                      await _run(
                        () => _service.banRoomUser(
                          manager: manager,
                          room: room,
                          member: member,
                          reason: _reasonCtrl.text,
                        ),
                        '${member.nickname} has been banned from the room.',
                      );
                    } else if (action == 'unban') {
                      await _run(
                        () => _service.unbanRoomUser(
                          manager: manager,
                          room: room,
                          uid: member.uid,
                        ),
                        'The room ban for ${member.nickname} has been removed.',
                      );
                    } else if (action == 'mute' || action == 'unmute') {
                      await _run(
                        () => _service.setRoomMemberMuted(
                          manager: manager,
                          room: room,
                          uid: member.uid,
                          muted: action == 'mute',
                        ),
                        action == 'mute'
                            ? '${member.nickname} muted.'
                            : '${member.nickname} unmuted.',
                      );
                    } else if (action == 'cohost' || action == 'member') {
                      await _run(
                        () => _service.setRoomMemberRole(
                          manager: manager,
                          room: room,
                          uid: member.uid,
                          role: action,
                        ),
                        '${member.nickname} is now $action.',
                      );
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'kick', child: Text('Kick')),
                    PopupMenuItem(value: 'ban', child: Text('Ban from room')),
                    PopupMenuItem(value: 'unban', child: Text('Unban room')),
                    PopupMenuItem(value: 'mute', child: Text('Mute')),
                    PopupMenuItem(value: 'unmute', child: Text('Unmute')),
                    PopupMenuItem(value: 'cohost', child: Text('Make Co-Host')),
                    PopupMenuItem(value: 'member', child: Text('Make Member')),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _priceCard(AdminUser manager) {
    final maxTier = _priceSvip ? 5 : 8;
    final tier = _priceTier.clamp(1, maxTier);
    final label = _priceSvip ? 'SVIP' : 'VIP';
    return _card('VIP / SVIP Price + Entry ON/OFF', [
      _note(
        'The price saved here shows in the VIP section and purchases '
        'are charged at this price. The entry switch controls only '
        'the selected level: OFF means that level\'s entry effect '
        'will not show in rooms. Only a Global Manager can save '
        'these settings.',
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('VIP'),
            selected: !_priceSvip,
            selectedColor: AppTheme.selection,
            onSelected: (_) => setState(() {
              _priceSvip = false;
              _syncPriceField();
            }),
          ),
          ChoiceChip(
            label: const Text('SVIP'),
            selected: _priceSvip,
            selectedColor: AppTheme.selection,
            onSelected: (_) => setState(() {
              _priceSvip = true;
              _priceTier = _priceTier.clamp(1, 5);
              _syncPriceField();
            }),
          ),
          for (var t = 1; t <= maxTier; t++)
            ChoiceChip(
              label: Text('$label$t'),
              selected: tier == t,
              selectedColor: AppTheme.selection,
              onSelected: (_) => setState(() {
                _priceTier = t;
                _syncPriceField();
              }),
            ),
        ],
      ),
      const SizedBox(height: 10),
      _field(_priceCtrl, '$label$tier price (coins)'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          '$label$tier entry ON',
          style: const TextStyle(color: Colors.white),
        ),
        subtitle: const Text(
          'OFF: this level\'s entry effect will not show in rooms.',
          style: TextStyle(color: Colors.white70),
        ),
        value: _levelEntryEnabled,
        activeThumbColor: AppTheme.selection,
        onChanged: manager.isGlobalManager
            ? (v) => setState(() => _levelEntryEnabled = v)
            : null,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'All entry effects ON',
          style: TextStyle(color: Colors.white),
        ),
        subtitle: const Text(
          'Master switch for every VIP and SVIP entry effect.',
          style: TextStyle(color: Colors.white70),
        ),
        value: _entryEnabled,
        activeThumbColor: AppTheme.selection,
        onChanged: manager.isGlobalManager
            ? (v) => setState(() => _entryEnabled = v)
            : null,
      ),
      _goldButton(
        'Save Price + Entry Setting',
        _busy || !manager.isGlobalManager
            ? null
            : () async {
                final price = int.tryParse(_priceCtrl.text.trim()) ?? 0;
                if (price <= 0) {
                  AppPopup.show(context, 'Enter a valid price.');
                  return;
                }
                await _run(
                  () => _service.saveConfig(
                    manager: manager,
                    values: {
                      _priceSvip ? 'svipPrices' : 'vipPrices': {'$tier': price},
                      _priceSvip ? 'svipEntryEnabled' : 'vipEntryEnabled': {
                        '$tier': _levelEntryEnabled,
                      },
                      'entryEffectsEnabled': _entryEnabled,
                    },
                  ),
                  'The $label$tier price and entry setting have been saved.',
                );
              },
      ),
    ]);
  }

  Widget _levelThresholdCard(AdminUser manager) {
    final side = _levelReceiving ? 'Receiving' : 'Sending';
    final previous = _levelTier <= 1
        ? null
        : _config.levelThreshold(
            receiving: _levelReceiving,
            level: _levelTier - 1,
          );
    final next = _levelTier >= AppConfig.maxLevel
        ? null
        : _config.levelThreshold(
            receiving: _levelReceiving,
            level: _levelTier + 1,
          );
    return _card('Sending / Receiving Level Thresholds', [
      _note(
        'Set the lifetime gift coins needed for each level. '
        'Sending (LV) uses total gift coins sent. Receiving (heart) '
        'uses total gift coins received. Badges unlock automatically '
        'when a user reaches the milestone. The saved threshold applies '
        'to every user immediately. Only a Global Manager can save it.',
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          ChoiceChip(
            label: const Text('Sending LV'),
            selected: !_levelReceiving,
            selectedColor: AppTheme.selection,
            onSelected: (_) => setState(() {
              _levelReceiving = false;
              _syncLevelThresholdField();
            }),
          ),
          ChoiceChip(
            label: const Text('Receiving Heart'),
            selected: _levelReceiving,
            selectedColor: AppTheme.selection,
            onSelected: (_) => setState(() {
              _levelReceiving = true;
              _syncLevelThresholdField();
            }),
          ),
        ],
      ),
      const SizedBox(height: 12),
      _label('$side moving milestone badges (automatic)'),
      const SizedBox(height: 6),
      _note(
        'These exact badges appear automatically on the profile '
        'when the user reaches LV10, LV20 ... LV70, and upgrade '
        'by themselves as the level increases. Supplied moving '
        'badges (Sending LV70; Receiving LV10/20/30/40/70) play '
        'on the profile. Tap a badge to edit that milestone '
        'threshold below.',
      ),
      const SizedBox(height: 8),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final milestone in MilestoneLevelBadge.milestones)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() {
                    _levelTier = milestone;
                    _syncLevelThresholdField();
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _levelTier == milestone
                            ? AppTheme.selection
                            : Colors.white24,
                        width: _levelTier == milestone ? 1.6 : 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        MilestoneLevelBadge(
                          receiving: _levelReceiving,
                          level: milestone,
                          size: 72,
                          playMoving: _levelTier == milestone,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'LV$milestone',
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
              ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _label('Level'),
      DropdownButtonFormField<int>(
        initialValue: _levelTier,
        dropdownColor: AppTheme.card,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppTheme.bg.withValues(alpha: 0.45),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: AppTheme.selection.withValues(alpha: 0.30),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: AppTheme.selection.withValues(alpha: 0.30),
            ),
          ),
        ),
        items: [
          for (var level = 1; level <= AppConfig.maxLevel; level++)
            DropdownMenuItem(value: level, child: Text('Level $level')),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() {
            _levelTier = value;
            _syncLevelThresholdField();
          });
        },
      ),
      const SizedBox(height: 10),
      _field(_levelThresholdCtrl, '$side Level $_levelTier coins needed'),
      const SizedBox(height: 8),
      _note(
        _levelTier == 1
            ? 'Level 1 badge unlocks at this milestone. '
                  'It must be less than Level 2 ($next coins). '
                  'Default: ${AppConfig.defaultLevelThreshold(receiving: _levelReceiving, level: _levelTier)} coins.'
            : 'Must be more than Level ${_levelTier - 1} ($previous coins)'
                  '${next == null ? '.' : ' and less than Level ${_levelTier + 1} ($next coins).'} '
                  'Default: ${AppConfig.defaultLevelThreshold(receiving: _levelReceiving, level: _levelTier)} coins.',
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          ActionChip(
            label: const Text('Use Default'),
            onPressed: () => setState(() {
              _levelThresholdCtrl.text =
                  '${AppConfig.defaultLevelThreshold(receiving: _levelReceiving, level: _levelTier)}';
            }),
          ),
        ],
      ),
      const SizedBox(height: 10),
      _goldButton(
        'Save $side Level $_levelTier Threshold',
        _busy || !manager.isGlobalManager
            ? null
            : () async {
                final coins = int.tryParse(
                  _levelThresholdCtrl.text.trim().replaceAll(',', ''),
                );
                final valid =
                    coins != null &&
                    coins >= 1 &&
                    coins <= AppConfig.maxLevelThreshold &&
                    (_levelTier == 1
                        ? next == null || coins < next
                        : coins > (previous ?? 0) &&
                              (next == null || coins < next));
                if (!valid) {
                  AppPopup.show(
                    context,
                    _levelTier == 1
                        ? 'Enter coins between 1 and ${next! - 1}.'
                        : 'Enter coins between ${previous! + 1} and '
                              '${next == null ? AppConfig.maxLevelThreshold : next - 1}.',
                  );
                  return;
                }
                await _run(
                  () => _service.saveConfig(
                    manager: manager,
                    values: {
                      _levelReceiving
                          ? 'receiverLevelThresholds'
                          : 'senderLevelThresholds': {
                        '$_levelTier': coins,
                      },
                    },
                  ),
                  '$side Level $_levelTier threshold saved at $coins coins.',
                );
              },
      ),
    ]);
  }

  Widget _giftCard(AdminUser manager) {
    return _card('Gift / Coins Control', [
      _note(
        'Select a gift, set its price and ON/OFF, then save. '
        'An OFF gift disappears from the gift panel and cannot be sent. '
        'The new price applies to every gift send, including the lucky '
        'gift rebate. Only a Global Manager can change gift settings.',
      ),
      const SizedBox(height: 10),
      _label('Select a gift'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final gift in EconomyCatalog.gifts)
            ActionChip(
              label: Text(
                '${gift.name} ${_config.giftPrice(gift)}'
                '${_config.giftEnabled(gift.id) ? '' : ' OFF'}',
              ),
              onPressed: () => setState(() {
                _giftIdCtrl.text = gift.id;
                _giftNameCtrl.text = gift.name;
                _giftPriceCtrl.text = '${_config.giftPrice(gift)}';
                _giftCategoryCtrl.text = gift.category;
                _giftEnabled = _config.giftEnabled(gift.id);
              }),
            ),
        ],
      ),
      const SizedBox(height: 10),
      _field(_giftIdCtrl, 'Gift ID (select a gift above)'),
      const SizedBox(height: 8),
      _field(_giftPriceCtrl, 'Gift price (coins)'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Gift ON', style: TextStyle(color: Colors.white)),
        subtitle: const Text(
          'OFF hides this gift from the gift panel for all users.',
          style: TextStyle(color: Colors.white70),
        ),
        value: _giftEnabled,
        activeThumbColor: AppTheme.selection,
        onChanged: manager.isGlobalManager
            ? (v) => setState(() => _giftEnabled = v)
            : null,
      ),
      _goldButton(
        'Save Gift',
        _busy || !manager.isGlobalManager
            ? null
            : () async {
                final id = _giftIdCtrl.text.trim();
                final price = int.tryParse(_giftPriceCtrl.text.trim()) ?? 0;
                if (EconomyCatalog.giftById(id) == null || price <= 0) {
                  AppPopup.show(
                    context,
                    'Select an existing gift and enter a valid price.',
                  );
                  return;
                }
                await _run(
                  () => _service.saveConfig(
                    manager: manager,
                    values: {
                      'giftOverrides': {
                        id: {'price': price, 'enabled': _giftEnabled},
                      },
                    },
                  ),
                  _giftEnabled
                      ? 'Gift has been saved at $price coins.'
                      : 'Gift has been switched OFF.',
                );
              },
      ),
      const SizedBox(height: 14),
      _label('Add a coin pack'),
      _field(_packIdCtrl, 'Pack ID (for example pack-100k)'),
      const SizedBox(height: 8),
      _field(_packCoinsCtrl, 'Coins'),
      const SizedBox(height: 8),
      _field(_packPriceCtrl, 'Price label (for example Rs 500)'),
      const SizedBox(height: 8),
      _goldButton(
        'Save Coin Pack',
        _busy
            ? null
            : () async {
                final id = _packIdCtrl.text.trim();
                final coins = int.tryParse(_packCoinsCtrl.text.trim()) ?? 0;
                if (id.isEmpty || coins <= 0) {
                  AppPopup.show(
                    context,
                    'Enter a pack ID and a valid number of coins.',
                  );
                  return;
                }
                await _run(
                  () => _service.saveConfig(
                    manager: manager,
                    values: {
                      'coinPacks': {
                        id: {
                          'coins': coins,
                          'priceLabel': _packPriceCtrl.text.trim(),
                          'enabled': true,
                        },
                      },
                    },
                  ),
                  'Coin pack has been saved.',
                );
              },
      ),
    ]);
  }

  Widget _earningCard(AdminUser manager) {
    return _card('Earning Reports — Host / Room', [
      Wrap(
        spacing: 8,
        children: [
          for (final entry in const [
            (1, 'Daily'),
            (7, 'Weekly'),
            (30, 'Monthly'),
          ])
            ChoiceChip(
              label: Text(entry.$2),
              selected: _reportDays == entry.$1,
              selectedColor: AppTheme.selection,
              onSelected: (_) => setState(() => _reportDays = entry.$1),
            ),
        ],
      ),
      const SizedBox(height: 10),
      _goldButton(
        'Load Report',
        _busy
            ? null
            : () => setState(
                () => _earning = _service.earningReport(days: _reportDays),
              ),
      ),
      const SizedBox(height: 8),
      _goldButton(
        'Export Report (Copy CSV)',
        _earning == null
            ? null
            : () async {
                final report = await _earning!;
                final csv = StringBuffer(
                  'type,name,coins\n'
                  'total,all,${report.totalCoins}\n'
                  'beans,all,${report.totalBeans}\n'
                  'gifts,all,${report.giftCount}\n',
                );
                for (final e in report.byHost) {
                  csv.writeln('host,${e.key},${e.value}');
                }
                for (final e in report.byRoom) {
                  csv.writeln('room,${e.key},${e.value}');
                }
                await Clipboard.setData(ClipboardData(text: csv.toString()));
                if (mounted) {
                  AppPopup.show(context, 'Earning report copied as CSV.');
                }
              },
      ),
      if (_earning != null) ...[
        const SizedBox(height: 12),
        FutureBuilder<EarningReport>(
          future: _earning,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _note(
                'The earning report could not be loaded. Please try again in a moment.',
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: AppTheme.selection),
              );
            }
            final report = snapshot.data!;
            if (report.giftCount == 0) {
              return _note('There were no gifts in this period.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _stat('Gift coins', '${report.totalCoins}'),
                    _stat('Beans earned', '${report.totalBeans}'),
                    _stat('Gifts', '${report.giftCount}'),
                  ],
                ),
                const SizedBox(height: 10),
                _label('Top Hosts'),
                for (final entry in report.byHost)
                  Text(
                    '${entry.key}: ${entry.value} coins',
                    style: const TextStyle(color: Colors.white70),
                  ),
                const SizedBox(height: 8),
                _label('Top Rooms'),
                for (final entry in report.byRoom)
                  Text(
                    'Room ${entry.key}: ${entry.value} coins',
                    style: const TextStyle(color: Colors.white70),
                  ),
              ],
            );
          },
        ),
      ],
    ]);
  }

  Widget _settingsCard(AdminUser manager) {
    return _card('Settings — Bad Words / Banner / Notice / Maintenance', [
      if (_configError)
        _note(
          'Saved settings could not be loaded. Please try again in a moment.',
        ),
      _label('Bad words (separate with commas)'),
      _note(
        'These words are masked as *** in room chat and private chat. '
        'Add or remove words, then save settings.',
      ),
      const SizedBox(height: 8),
      _field(_badWordsCtrl, 'word1, word2, word3'),
      const SizedBox(height: 8),
      _field(_bannerTitleCtrl, 'Banner title'),
      const SizedBox(height: 8),
      _field(_bannerTextCtrl, 'Banner text'),
      const SizedBox(height: 8),
      _field(_noticeCtrl, 'Notice (for all users)'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'Show banner / notice on home',
          style: TextStyle(color: Colors.white),
        ),
        subtitle: const Text(
          'OFF hides the banner and notice for all users.',
          style: TextStyle(color: Colors.white70),
        ),
        value: _bannerEnabled,
        activeThumbColor: AppTheme.selection,
        onChanged: manager.isGlobalManager
            ? (v) => setState(() => _bannerEnabled = v)
            : null,
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text(
          'Maintenance mode ON',
          style: TextStyle(color: Colors.white),
        ),
        value: _maintenance,
        activeThumbColor: AppTheme.selection,
        onChanged: manager.isGlobalManager
            ? (v) => setState(() => _maintenance = v)
            : null,
      ),
      _field(_maintenanceCtrl, 'Maintenance message'),
      const SizedBox(height: 10),
      _goldButton(
        'Save Settings',
        _busy || !manager.isGlobalManager
            ? null
            : () => _run(
                () => _service.saveConfig(
                  manager: manager,
                  values: {
                    'badWords': _badWordsCtrl.text
                        .split(',')
                        .map((word) => word.trim().toLowerCase())
                        .where((word) => word.isNotEmpty)
                        .toList(),
                    'bannerTitle': _bannerTitleCtrl.text.trim(),
                    'bannerText': _bannerTextCtrl.text.trim(),
                    'notice': _noticeCtrl.text.trim(),
                    'bannerEnabled': _bannerEnabled,
                    'maintenanceMode': _maintenance,
                    'maintenanceMessage': _maintenanceCtrl.text.trim(),
                  },
                ),
                'Settings have been saved.',
              ),
      ),
      const SizedBox(height: 14),
      _label('Reported Users'),
      _note(
        'Who reported whom, the reason and the time. '
        'Use the menu to dismiss a report, mute the user for a day, '
        'or ban them. Only an Admin or Global Manager can see reports.',
      ),
      const SizedBox(height: 8),
      StreamBuilder<List<ReportItem>>(
        stream: _service.reportsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _note(
              'Could not load reports. Only an Admin/Global Manager '
              'can read reports.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.selection),
            );
          }
          final reports = snapshot.data!;
          if (reports.isEmpty) return _note('There are no reports yet.');
          return Column(
            children: [
              for (final report in reports.take(20))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${report.targetType} \u2022 ${report.status} '
                    '\u2022 ${report.reason}',
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    'By ${report.reporterName} \u2022 '
                    'Target ${report.targetId}'
                    '${report.createdAt == null ? '' : ' \u2022 ${_reportTime(report.createdAt!)}'}'
                    '${report.details.isEmpty ? '' : '\n${report.details}'}',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                  trailing: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, color: Colors.white70),
                    onSelected: (action) =>
                        _onReportAction(manager, report, action),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'reviewed', child: Text('Reviewed')),
                      PopupMenuItem(value: 'dismissed', child: Text('Dismiss')),
                      PopupMenuItem(
                        value: 'mute1',
                        child: Text('Mute user for 1 day'),
                      ),
                      PopupMenuItem(
                        value: 'ban3',
                        child: Text('Ban user for 3 days'),
                      ),
                      PopupMenuItem(
                        value: 'ban7',
                        child: Text('Ban user for 7 days'),
                      ),
                      PopupMenuItem(
                        value: 'banPermanent',
                        child: Text('Ban user permanently'),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ]);
  }

  String _reportTime(DateTime time) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${time.day}/${time.month}/${time.year} '
        '${two(time.hour)}:${two(time.minute)}';
  }

  Future<void> _onReportAction(
    AdminUser manager,
    ReportItem report,
    String action,
  ) async {
    if (action == 'reviewed' || action == 'dismissed') {
      await _run(
        () => _service.reviewReport(
          manager: manager,
          reportId: report.id,
          status: action,
        ),
        'Report marked as $action.',
      );
      return;
    }
    final label = switch (action) {
      'mute1' => 'mute this user for 1 day',
      'ban3' => 'ban this user for 3 days',
      'ban7' => 'ban this user for 7 days',
      _ => 'ban this user permanently',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm action'),
        content: Text(
          'Are you sure you want to $label? '
          'The report will be marked as actioned.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runMessage(
      () => _service.actOnReport(
        manager: manager,
        report: report,
        action: action,
      ),
    );
  }

  Widget _permissionsCard(AdminUser manager) {
    final owner = _service.isOwner(manager);
    return _card('Role Permissions', [
      Text(
        'You: ${manager.roleLabel}${owner ? ' (Owner)' : ''}'
        '${manager.country.isEmpty ? '' : ' • ${manager.country}'}',
        style: const TextStyle(
          color: AppTheme.champagne,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      _note(
        'Owner (Global Manager): full access; can give/remove Owner/Manager/'
        'Super Admin '
        'access.\n'
        'Global Manager: all countries, VIP/SVIP grants, free coins, rooms, and '
        'settings — but cannot change the Owner or another Manager.\n'
        'Super Admin: own panel only — Admin, Agency and BD tag+frame, '
        'regular frames, and VIP 1 to VIP 5. No VIP 6 to VIP 8 or SVIP.\n'
        'Admin / Moderator / CS / Agency / BD: only users in their own country, '
        'tags, frames/entries, and bans. No VIP/SVIP or panel access.\n'
        'Host / Co-Host / normal user: the panel is not shown.',
      ),
    ]);
  }

  Widget _card(String title, List<Widget> children) =>
      PanelCard(title: title, children: children);

  Widget _field(TextEditingController c, String hint) => TextField(
    controller: c,
    style: const TextStyle(color: Colors.white),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppTheme.muted),
      filled: true,
      fillColor: AppTheme.bg.withValues(alpha: 0.45),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppTheme.selection.withValues(alpha: 0.30),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: AppTheme.selection.withValues(alpha: 0.30),
        ),
      ),
    ),
  );

  Widget _goldButton(String label, VoidCallback? onTap) => ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: AppTheme.selection,
      foregroundColor: AppTheme.darkText,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );

  Widget _redButton(String label, VoidCallback? onTap) => ElevatedButton(
    onPressed: onTap,
    style: ElevatedButton.styleFrom(
      backgroundColor: AppTheme.deepRed,
      foregroundColor: Colors.white,
      elevation: 0,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
  );
}
