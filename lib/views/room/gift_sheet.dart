import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/gift_model.dart';
import '../../models/room_member.dart';
import '../../providers/app_state.dart';
import '../../models/commission_plan.dart';
import '../../services/cloudinary_service.dart';
import '../../services/commission_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gift_art.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/vip_decor.dart';
import '../profile/my_dress_screen.dart';
import '../wallet/recharge_screen.dart';
import '../../widgets/app_popup.dart';

const _panelBg = Color(0xFF0D1226);
const _teal = AppTheme.selection;
const _sendBlue = Color(0xFF38BDF8);

class GiftSheet extends StatefulWidget {
  final String targetUid;
  final String targetName;
  final String targetAvatarUrl;
  final String targetAvatarPreset;

  /// Personal gift from a profile: the recipient is fixed and does
  /// not need to be seated or in a room. No Whole room option.
  final bool personal;
  const GiftSheet({
    super.key,
    required this.targetUid,
    required this.targetName,
    this.targetAvatarUrl = '',
    this.targetAvatarPreset = '',
    this.personal = false,
  });
  @override
  State<GiftSheet> createState() => _GiftSheetState();
}

class _GiftSheetState extends State<GiftSheet> {
  String _category = 'Popular';
  // Multi-select: exactly the ticked seated users get the gift.
  final Set<String> _selectedUids = {};
  String? _error;
  bool _sending = false;
  int? _expPopup;

  static const _tabs = ['Popular', 'Lucky', 'Couple', 'RelationShip'];

  /// Category tabs, plus 'New' when a live custom gift uses it.
  List<String> _tabsFor(AppState state) => [
    ..._tabs,
    if (state.gifts.any((g) => g.category == 'New')) 'New',
  ];
  static const _quantities = [1, 7, 10, 99, 520, 1314];

  @override
  void initState() {
    super.initState();
    if (widget.targetUid.isNotEmpty) _selectedUids.add(widget.targetUid);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final gifts = state.gifts.where((g) => g.category == _category).toList();
    final selected =
        state.selectedGiftIndex != null &&
            state.selectedGiftIndex! >= 0 &&
            state.selectedGiftIndex! < state.gifts.length
        ? state.gifts[state.selectedGiftIndex!]
        : null;
    final seated =
        widget.personal
              ? <RoomMember>[]
              : state.roomMembers
                    .where((m) => m.online && m.seatIndex >= 0)
                    .toList()
          ..sort((a, b) => a.seatIndex.compareTo(b.seatIndex));
    // Self-gifting is allowed: when nobody valid is ticked yet,
    // default to yourself if seated (alone never blocks gifting),
    // otherwise the first seated user.
    final seatedUids = seated.map((m) => m.uid).toSet();
    final selectedMembers = seated
        .where((m) => _selectedUids.contains(m.uid))
        .toList();
    if (!widget.personal && selectedMembers.isEmpty && seated.isNotEmpty) {
      RoomMember? self;
      for (final m in seated) {
        if (m.uid == state.authUid) self = m;
      }
      selectedMembers.add(self ?? seated.first);
    }
    final recipientCount = widget.personal ? 1 : selectedMembers.length;
    final allSelected =
        seated.isNotEmpty && selectedMembers.length == seated.length;
    final total = selected == null
        ? 0
        : selected.price * state.giftQuantity * recipientCount;

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.62,
      decoration: const BoxDecoration(
        color: _panelBg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _levelExpHeader(state, total),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 64,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _collapseButton(),
                          const SizedBox(width: 10),
                          if (seated.isNotEmpty) ...[
                            _wholeRoomChip(seated, allSelected),
                            const SizedBox(width: 10),
                          ],
                          if (seated.isEmpty)
                            _recipientChip(
                              uid: widget.targetUid,
                              name: widget.targetName,
                              seat: null,
                              avatarUrl: _targetAvatarUrl(state),
                              avatarPreset: _targetAvatarPreset(state),
                              selected: true,
                              onTap: () {},
                            ),
                          for (final m in seated) ...[
                            _recipientChip(
                              uid: m.uid,
                              name: m.uid == state.authUid
                                  ? '${m.nickname} (You)'
                                  : m.nickname,
                              seat: m.seatIndex + 1,
                              avatarUrl: _memberAvatarUrl(state, m),
                              avatarPreset: _memberAvatarPreset(state, m),
                              zomeoId: m.zomeoId,
                              vipTier: m.vipTier,
                              selected: selectedMembers.any(
                                (e) => e.uid == m.uid,
                              ),
                              onTap: () => setState(() {
                                // Tick/untick: gift goes to exactly
                                // the ticked people, no more.
                                if (_selectedUids.contains(m.uid)) {
                                  _selectedUids.remove(m.uid);
                                } else {
                                  _selectedUids
                                    ..removeWhere(
                                      (uid) => !seatedUids.contains(uid),
                                    )
                                    ..add(m.uid);
                                }
                                _error = null;
                              }),
                            ),
                            const SizedBox(width: 10),
                          ],
                        ],
                      ),
                    ),
                    // Percentage hisaab live settings se (item 19):
                    // selected gift ki sending par Host/Agency ko
                    // kitna banta hai, hardcode kabhi nahi.
                    if (selected != null)
                      StreamBuilder<CommissionSettings>(
                        stream: CommissionService().settingsStream(),
                        builder: (context, snap) {
                          final settings =
                              snap.data ?? const CommissionSettings();
                          final perRecipient =
                              selected.price * state.giftQuantity;
                          final amounts = CommissionPlan.amountsForSending(
                            perRecipient,
                            settings.percents,
                            poolPercent: settings.diamondPoolPercent,
                          );
                          return Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Sending ${state.formatNumber(perRecipient)} '
                              '(diamond pool '
                              '${state.formatNumber(CommissionPlan.diamondPoolFor(perRecipient, settings.diamondPoolPercent))}): '
                              'Host ${settings.percentFor('host')}% = '
                              '${state.formatNumber(amounts['host'] ?? 0)} '
                              'diamonds • Agency '
                              '${settings.percentFor('agency')}% = '
                              '${state.formatNumber(amounts['agency'] ?? 0)} '
                              'diamonds',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                11.5,
                                weight: FontWeight.w700,
                                color: Colors.white70,
                              ),
                            ),
                          );
                        },
                      ),
                    if (!widget.personal && seated.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          recipientCount == 0
                              ? 'Tick who should get the gift'
                              : '$recipientCount selected'
                                    '${selected == null ? '' : ' - total ${state.formatNumber(total)} coins'}',
                          style: AppTheme.body(
                            12,
                            weight: FontWeight.w800,
                            color: _teal,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final tab in _tabsFor(state))
                                  Padding(
                                    padding: const EdgeInsets.only(right: 18),
                                    child: GestureDetector(
                                      onTap: () => setState(() {
                                        _category = tab;
                                        state.selectedGiftIndex = null;
                                      }),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            tab,
                                            style: AppTheme.body(
                                              15,
                                              weight: _category == tab
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: _category == tab
                                                  ? _teal
                                                  : Colors.white70,
                                            ),
                                          ),
                                          if (tab == 'Popular')
                                            Icon(
                                              Icons.swap_vert,
                                              size: 14,
                                              color: _category == tab
                                                  ? _teal
                                                  : Colors.white54,
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white70,
                            size: 20,
                          ),
                          tooltip: 'My bag',
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MyDressScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                    childAspectRatio: 0.72,
                  ),
                  itemCount: gifts.length,
                  itemBuilder: (_, i) {
                    final g = gifts[i];
                    final idx = state.gifts.indexWhere((e) => e.id == g.id);
                    final on = state.selectedGiftIndex == idx;
                    return _giftCell(state, g, on, () {
                      setState(() {
                        state.selectedGiftIndex = idx;
                        _error = null;
                      });
                    });
                  },
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    _error!,
                    style: AppTheme.body(12, color: const Color(0xFFFF7A7A)),
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Row(
                  children: [
                    const CoinIcon(size: 22),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        state.formatNumber(state.coins),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          15,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.chevron_right,
                        color: Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'Recharge',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RechargeScreen(),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _quantityPill(state),
                    _sendButton(state, selected, total, selectedMembers),
                  ],
                ),
              ),
            ],
          ),
          if (_expPopup != null)
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.elasticOut,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF8A5A00),
                          Color(0xFFFFC107),
                          Color(0xFFFFD54F),
                          Color(0xFF8A5A00),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFFFF3C4)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFC107).withValues(alpha: .6),
                          blurRadius: 18,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.bolt,
                          size: 16,
                          color: Color(0xFF5C3A00),
                        ),
                        Text(
                          '+$_expPopup Exp',
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w900,
                            color: const Color(0xFF5C3A00),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _levelExpHeader(AppState state, int selectedGiftExp) {
    if (!state.ownWalletReady) {
      // Wallet totals not loaded yet: neutral state, never a
      // guessed Lv.0 Exp bar that jumps when the wallet lands.
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3D1016), Color(0xFF1C0B24)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.gold.withValues(alpha: 0.55),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.star, color: AppTheme.gold2, size: 20),
            const SizedBox(width: 8),
            Text(
              'Sending level loading...',
              style: AppTheme.body(
                13,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }
    final exp = state.effectiveTotalGiftSent.clamp(0, 1 << 62);
    final level = state.senderLevel.clamp(0, 70);
    final isMax = level >= 70;
    final currentThreshold = level == 0
        ? 0
        : state.appConfig.levelThreshold(receiving: false, level: level);
    final nextLevel = isMax ? 70 : level + 1;
    final nextThreshold = isMax
        ? currentThreshold
        : state.appConfig.levelThreshold(receiving: false, level: nextLevel);
    final span = (nextThreshold - currentThreshold).clamp(1, 1 << 62);
    final progress = isMax
        ? 1.0
        : ((exp - currentThreshold) / span).clamp(0.0, 1.0);
    final remaining = isMax ? 0 : (nextThreshold - exp).clamp(0, nextThreshold);
    final percent = isMax ? 100 : (progress * 100).floor().clamp(0, 99);
    final afterExp = exp + selectedGiftExp;
    final afterLevel = state.appConfig.levelForCoins(
      receiving: false,
      coins: afterExp,
    );
    final previewProgress = isMax
        ? 1.0
        : ((afterExp - currentThreshold) / span).clamp(progress, 1.0);
    final afterRemaining = afterLevel >= 70
        ? 0
        : (state.appConfig.levelThreshold(
                    receiving: false,
                    level: afterLevel + 1,
                  ) -
                  afterExp)
              .clamp(0, 1 << 62);
    final previewText = selectedGiftExp <= 0
        ? null
        : afterLevel > level
        ? '+${state.formatNumber(selectedGiftExp)} Exp from this gift'
              '  •  reaches Lv.$afterLevel'
        : isMax
        ? '+${state.formatNumber(selectedGiftExp)} Exp from this gift'
        : '+${state.formatNumber(selectedGiftExp)} Exp from this gift'
              '  •  ${state.formatNumber(afterRemaining)} Exp remaining after gift';

    return Semantics(
      label: isMax
          ? 'Sending Level 70, maximum level reached, '
                '${state.formatNumber(exp)} Exp'
          : 'Sending Level $level, next level $nextLevel, '
                '${state.formatNumber(exp)} of '
                '${state.formatNumber(nextThreshold)} Exp, '
                '${state.formatNumber(remaining)} Exp remaining',
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3D1016), Color(0xFF1C0B24)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppTheme.gold.withValues(alpha: 0.55),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.goldGradient,
                    border: Border.all(color: AppTheme.champagne),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.gold.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.bolt,
                    size: 20,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SENDING LEVEL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          9.5,
                          weight: FontWeight.w800,
                          color: AppTheme.muted,
                        ),
                      ),
                      Text(
                        state.ownWalletReady ? 'Lv.$level' : 'Lv.--',
                        maxLines: 1,
                        style: AppTheme.body(
                          19,
                          weight: FontWeight.w900,
                          color: AppTheme.champagne,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isMax ? 'MAX LEVEL' : 'NEXT LEVEL',
                      style: AppTheme.body(
                        9.5,
                        weight: FontWeight.w800,
                        color: AppTheme.muted,
                      ),
                    ),
                    Text(
                      isMax ? 'Lv.70' : 'Lv.$nextLevel',
                      style: AppTheme.body(
                        17,
                        weight: FontWeight.w900,
                        color: AppTheme.gold2,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 9),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 8,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(color: Colors.white.withValues(alpha: 0.16)),
                    if (previewProgress > progress)
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: previewProgress,
                        child: Container(
                          color: AppTheme.champagne.withValues(alpha: 0.45),
                        ),
                      ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress == 0 ? 0.012 : progress,
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Color(0xFFFF5A3C),
                              Color(0xFFFFB020),
                              AppTheme.gold2,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Flexible(
                  child: Text(
                    isMax
                        ? '${state.formatNumber(exp)} Exp'
                        : '${state.formatNumber(exp)} / '
                              '${state.formatNumber(nextThreshold)} Exp',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      11,
                      weight: FontWeight.w700,
                      color: Colors.white70,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '$percent%',
                  style: AppTheme.body(
                    11,
                    weight: FontWeight.w900,
                    color: AppTheme.champagne,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    isMax
                        ? 'Maximum level reached'
                        : '${state.formatNumber(remaining)} Exp remaining',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppTheme.body(
                      11,
                      weight: FontWeight.w900,
                      color: AppTheme.gold2,
                    ),
                  ),
                ),
              ],
            ),
            if (previewText != null) ...[
              const SizedBox(height: 4),
              Text(
                previewText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  10.5,
                  weight: FontWeight.w700,
                  color: AppTheme.champagne.withValues(alpha: 0.82),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _memberAvatarUrl(AppState state, RoomMember member) {
    if (member.uid == state.authUid &&
        CloudinaryService.isValidAvatarUrl(state.myProfile?.avatarUrl ?? '')) {
      return state.myProfile!.avatarUrl;
    }
    if (CloudinaryService.isValidAvatarUrl(member.avatarUrl)) {
      return member.avatarUrl;
    }
    if (member.uid == widget.targetUid &&
        CloudinaryService.isValidAvatarUrl(widget.targetAvatarUrl)) {
      return widget.targetAvatarUrl;
    }
    return member.avatarUrl;
  }

  String _memberAvatarPreset(AppState state, RoomMember member) {
    if (member.uid == state.authUid &&
        (state.myProfile?.avatarPreset ?? '').isNotEmpty) {
      return state.myProfile!.avatarPreset;
    }
    if (member.avatarPreset.isNotEmpty) return member.avatarPreset;
    return member.uid == widget.targetUid ? widget.targetAvatarPreset : '';
  }

  String _targetAvatarUrl(AppState state) {
    if (CloudinaryService.isValidAvatarUrl(widget.targetAvatarUrl)) {
      return widget.targetAvatarUrl;
    }
    if (widget.targetUid == state.authUid) {
      return state.myProfile?.avatarUrl ?? '';
    }
    final member = state.roomMembers
        .where((m) => m.uid == widget.targetUid)
        .firstOrNull;
    return member?.avatarUrl ?? widget.targetAvatarUrl;
  }

  String _targetAvatarPreset(AppState state) {
    if (widget.targetAvatarPreset.isNotEmpty) {
      return widget.targetAvatarPreset;
    }
    if (widget.targetUid == state.authUid) {
      return state.myProfile?.avatarPreset ?? '';
    }
    final member = state.roomMembers
        .where((m) => m.uid == widget.targetUid)
        .firstOrNull;
    return member?.avatarPreset ?? '';
  }

  Widget _recipientAvatar({
    required String uid,
    required String name,
    required String avatarUrl,
    required String avatarPreset,
    required String zomeoId,
  }) {
    // Live profile avatar: equipped frame > SVIP > VIP and the
    // real DP, following equip/unequip while the sheet is open.
    // Member docs can carry an empty/stale DP/frame snapshot
    // (the H chip in Haroon's photo), so the snapshot is only
    // the loading fallback, never the final identity.
    final state = context.read<AppState>();
    final member = state.roomMembers.where((m) => m.uid == uid).firstOrNull;
    final isSelf = uid.isNotEmpty && uid == state.authUid;
    return LiveProfileAvatar(
      uid: uid,
      fallback: AppUser(
        id: int.tryParse(zomeoId) ?? 0,
        uid: uid,
        name: name.replaceAll(' (You)', ''),
        level: 1,
        country: member?.country ?? '',
        bio: '',
        avatarUrl: avatarUrl,
        avatarPreset: avatarPreset,
        equippedFrameId: isSelf
            ? (state.myProfile?.equippedFrameId ?? '')
            : (member?.equippedFrameId ?? ''),
        equippedSeatFrameId: isSelf
            ? (state.myProfile?.equippedSeatFrameId ?? '')
            : (member?.equippedSeatFrameId ?? ''),
        vipTier: isSelf ? state.vipTier : (member?.vipTier ?? 0),
        svipTier: isSelf ? state.svipTier : (member?.svipTier ?? 0),
        zomeoId: zomeoId,
      ),
      size: 42,
      framed: true,
      vipTierFloor: isSelf ? state.vipTier : 0,
      svipTierFloor: isSelf ? state.svipTier : 0,
    );
  }

  Widget _collapseButton() {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: const Icon(Icons.keyboard_arrow_down, color: _teal, size: 22),
      ),
    );
  }

  Widget _wholeRoomChip(List<RoomMember> seated, bool allSelected) {
    return GestureDetector(
      onTap: () => setState(() {
        // Whole room = tick everyone; tap again to untick all.
        if (allSelected) {
          _selectedUids.clear();
        } else {
          _selectedUids
            ..clear()
            ..addAll(seated.map((m) => m.uid));
        }
        _error = null;
      }),
      child: SizedBox(
        width: 46,
        child: Column(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: allSelected
                    ? const Color(0xFF123B3A)
                    : const Color(0xFF2A1458),
                border: Border.all(
                  color: allSelected ? _teal : Colors.white24,
                  width: allSelected ? 2.2 : 1,
                ),
              ),
              child: Icon(
                Icons.groups,
                size: 22,
                color: allSelected ? _teal : Colors.white70,
              ),
            ),
            Text(
              'Whole room',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                8,
                weight: FontWeight.w700,
                color: allSelected ? _teal : Colors.white54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recipientChip({
    required String uid,
    required String name,
    required int? seat,
    required String avatarUrl,
    String avatarPreset = '',
    String zomeoId = '',
    int vipTier = 0,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 52,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? _teal : Colors.white24,
                      width: selected ? 2.2 : 1,
                    ),
                  ),
                  child: _recipientAvatar(
                    uid: uid,
                    name: name,
                    avatarUrl: avatarUrl,
                    avatarPreset: avatarPreset,
                    zomeoId: zomeoId,
                  ),
                ),
                if (seat != null)
                  Positioned(
                    right: 0,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? _teal : const Color(0xFF334155),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$seat',
                        style: AppTheme.body(
                          10,
                          weight: FontWeight.w800,
                          color: selected
                              ? const Color(0xFF04211C)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                if (vipTier > 0)
                  Positioned(
                    left: -2,
                    top: -2,
                    child: VipBadge(tier: vipTier, scale: 0.62),
                  ),
                Positioned(
                  right: -2,
                  top: -2,
                  child: Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      color: selected ? _teal : const Color(0xFF1B2340),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: selected ? Colors.white : Colors.white54,
                        width: 1.4,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check,
                            size: 13,
                            color: Color(0xFF04211C),
                          )
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(
                9,
                weight: FontWeight.w700,
                color: selected ? _teal : Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _giftCell(AppState state, GiftModel g, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: on ? const Color(0xFF123B3A) : Colors.transparent,
          border: Border.all(
            color: on ? _teal : Colors.transparent,
            width: 1.4,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Center(child: GiftArt(gift: g, size: 58)),
                  if (g.badge.isNotEmpty)
                    Positioned(
                      top: -2,
                      left: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: switch (g.badge) {
                            'Lucky' => const Color(0xFF65D90F),
                            'New' => const Color(0xFF8BE000),
                            _ => const Color(0xFF9333EA),
                          },
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          g.badge,
                          style: AppTheme.body(
                            9,
                            weight: FontWeight.w800,
                            color: g.badge == 'Effect'
                                ? Colors.white
                                : const Color(0xFF173300),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              g.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTheme.body(11, color: Colors.white),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CoinIcon(size: 14),
                const SizedBox(width: 3),
                Text(
                  state.formatNumber(g.price),
                  style: AppTheme.body(11, color: Colors.white70),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quantityPill(AppState state) {
    return PopupMenuButton<int>(
      initialValue: state.giftQuantity,
      color: const Color(0xFF1B2340),
      onSelected: (q) => setState(() => state.giftQuantity = q),
      itemBuilder: (_) => [
        for (final q in _quantities)
          PopupMenuItem(
            value: q,
            child: Text('$q', style: AppTheme.body(14, color: Colors.white)),
          ),
      ],
      child: Container(
        width: 92,
        height: 42,
        decoration: const BoxDecoration(
          color: Color(0xFF111A33),
          borderRadius: BorderRadius.horizontal(left: Radius.circular(99)),
          border: Border(
            top: BorderSide(color: Colors.white24),
            bottom: BorderSide(color: Colors.white24),
            left: BorderSide(color: Colors.white24),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${state.giftQuantity}',
              style: AppTheme.body(
                15,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(
              Icons.keyboard_arrow_up,
              size: 18,
              color: Colors.white70,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sendButton(
    AppState state,
    GiftModel? selected,
    int total,
    List<RoomMember> selectedMembers,
  ) {
    return GestureDetector(
      onTap: _sending
          ? null
          : () {
              if (selected == null) {
                setState(() => _error = 'Choose a gift first.');
                return;
              }
              if (!widget.personal && selectedMembers.isEmpty) {
                setState(() => _error = 'Select at least one person.');
                return;
              }
              if (total > state.availableGiftCoins) {
                final message =
                    'Not enough coins. You need '
                    '${state.formatNumber(total - state.availableGiftCoins)} '
                    'more.';
                setState(() => _error = message);
                // Professional popup, not only a small inline line
                // under the gift grid that is easy to miss.
                AppPopup.show(context, message);
                return;
              }
              // Instant: close the sheet on tap so the centre popup,
              // WIN banner, chat line and seat gift box show at
              // once. The transaction finishes in the background;
              // only a failure comes back as a message (and the
              // optimistic gift rolls back in AppState).
              _sending = true;
              final navigator = Navigator.of(context);
              final personal = widget.personal;
              final targetUid = widget.targetUid;
              final targetName = widget.targetName;
              final targets = [
                for (final m in selectedMembers) (uid: m.uid, name: m.nickname),
              ];
              final giftName = selected.name;
              final quantity = state.giftQuantity;
              navigator.pop();
              () async {
                try {
                  if (personal) {
                    await state.sendGiftTo(
                      recipientUid: targetUid,
                      recipientName: targetName,
                      personal: true,
                    );
                    AppPopup.show(
                      context,
                      'Sent $giftName x$quantity to $targetName',
                    );
                  } else {
                    await state.sendGiftToMultiple(targets);
                  }
                } catch (error) {
                  AppPopup.show(
                    context,
                    friendlyErrorText('Gift could not be sent', error),
                  );
                }
              }();
            },
      child: Container(
        width: 92,
        height: 42,
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [_teal, _sendBlue]),
          borderRadius: BorderRadius.horizontal(right: Radius.circular(99)),
        ),
        alignment: Alignment.center,
        child: _sending
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Send',
                style: AppTheme.body(
                  15,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}
