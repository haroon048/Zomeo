import 'dart:async';
import 'dart:math';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../../data/economy_catalog.dart';
import '../../data/emoji_reactions.dart';
import '../../models/app_user.dart';
import '../../models/chat_message.dart';
import '../../models/global_gift_banner.dart';
import '../../models/gift_model.dart';
import '../../models/room_member.dart';
import '../../models/room_model.dart';
import '../../models/private_chat.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../services/relationship_service.dart';
import '../../services/livekit_voice_service.dart';
import '../../theme/app_theme.dart';
import 'room_information_screen.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/car_entry_effect.dart';
import '../../widgets/entry_effect.dart';
import '../../widgets/gift_art.dart';
import '../../widgets/golden_id_badge.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/profile_badges.dart';
import '../../widgets/vip_decor.dart';
import '../games/game_center_screen.dart';
import '../host/host_center_screen.dart';
import '../messages/chat_screen.dart';
import '../messages/notifications_screen.dart';
import '../profile/upload_room_theme_screen.dart';
import '../profile/user_profile_screen.dart';
import '../shell/maintenance_screen.dart';
import 'edit_room_screen.dart';
import 'gift_sheet.dart';
import 'room_music_sheet.dart';
import '../../widgets/app_popup.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key});
  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final _chatCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _inputFocus = FocusNode();
  bool _showInput = false;
  ChatMessage? _replyTo;
  int _lastChatCount = -1;
  String _chatTab = 'All';
  // Seat positions for the gift-combo fly animation (sender mic
  // to recipient mic), measured from the real seat widgets.
  final _stackKey = GlobalKey();
  final _seatKeys = List.generate(20, (_) => GlobalKey());
  String? _entranceName;
  String? _entranceVehicleId;
  String? _entranceMicWaveId;
  String? _entranceFrameId;
  String? _entranceAvatarUrl;
  String? _entranceEntryId;
  int _entranceVipTier = 0;
  int _entranceSvipTier = 0;
  Timer? _entranceTimer;
  Stream<Map<String, String>>? _cpPartnerStream;
  String _cpPartnerStreamKey = '';

  // Order matches AppCatalog.roomThemes (Edit room background picker).
  static const List<List<Color>> _bgGradients = [
    [Color(0xFF4A060D), Color(0xFF7A0E18), Color(0xFF180307)],
    [Color(0xFF3D1016), Color(0xFF8E1220), Color(0xFF1E0509)],
    [Color(0xFF5C0E18), Color(0xFFB4001E), Color(0xFF2B0B10)],
    [Color(0xFF2B0B10), Color(0xFF6D0F2E), Color(0xFF180307)],
    [Color(0xFF4A0E16), Color(0xFF9A7408), Color(0xFF180307)],
    [Color(0xFF3D050A), Color(0xFF7A0E18), Color(0xFF120204)],
    [Color(0xFF5C0E18), Color(0xFF8E1220), Color(0xFF180307)],
  ];
  void _showEntrance(
    String name, {
    String vehicleId = '',
    String micWaveId = '',
    String frameId = '',
    String avatarUrl = '',
    String entryId = '',
    int vipTier = 0,
    int svipTier = 0,
  }) {
    // Global Manager Panel per-level entry ON/OFF: a level switched
    // OFF in the panel shows no VIP/SVIP entry effect (the normal
    // "entered the room" banner still shows).
    final config = context.read<AppState>().appConfig;
    // VIP entries are supplied full-screen videos: they must
    // show as video for everyone, never as the SVIP/VIP card, even
    // when the account also holds SVIP or an equipped car/entry.
    final showVipVideo =
        VipEntryEffect.hasVideoEntry(vipTier) &&
        config.entryEnabled(svip: false, tier: vipTier);
    final showSvip =
        !showVipVideo &&
        svipTier > 0 &&
        config.entryEnabled(svip: true, tier: svipTier);
    final showVip =
        showVipVideo ||
        (!showSvip &&
            vipTier > 0 &&
            config.entryEnabled(svip: false, tier: vipTier));
    _entranceTimer?.cancel();
    setState(() {
      _entranceName = name;
      _entranceVehicleId = vehicleId;
      _entranceMicWaveId = micWaveId;
      _entranceFrameId = frameId;
      _entranceAvatarUrl = avatarUrl;
      _entranceEntryId = entryId;
      _entranceVipTier = showVip ? vipTier : 0;
      _entranceSvipTier = showSvip ? svipTier : 0;
    });
    _entranceTimer = Timer(
      showVipVideo
          ? VipEntryEffect.durationFor(vipTier)
          : CarEntryEffect.hasVehicle(vehicleId)
          ? CarEntryEffect.duration
          : EntryEffectOverlay.isVideoEntry(entryId)
          ? EntryEffectOverlay.duration
          : showSvip
          ? VipEntryEffect.svipDurationFor(svipTier)
          : showVip
          ? VipEntryEffect.durationFor(vipTier)
          : const Duration(seconds: 4),
      () {
        if (mounted) {
          setState(() {
            _entranceName = null;
            _entranceVehicleId = null;
            _entranceMicWaveId = null;
            _entranceFrameId = null;
            _entranceAvatarUrl = null;
            _entranceEntryId = null;
            _entranceVipTier = 0;
            _entranceSvipTier = 0;
          });
        }
      },
    );
  }

  void _hideEntrance() {
    _entranceTimer?.cancel();
    if (!mounted) return;
    final state = context.read<AppState>();
    if (state.entranceQueue.isNotEmpty) {
      final e = state.entranceQueue.removeAt(0);
      _showEntrance(
        e.sender,
        vehicleId: e.equippedVehicleId,
        micWaveId: e.equippedMicWaveId,
        frameId: e.equippedFrameId,
        avatarUrl: e.avatarUrl,
        entryId: e.equippedEntryId,
        vipTier: e.vipTier,
        svipTier: e.svipTier,
      );
      return;
    }
    setState(() {
      _entranceName = null;
      _entranceVehicleId = null;
      _entranceMicWaveId = null;
      _entranceFrameId = null;
      _entranceAvatarUrl = null;
      _entranceEntryId = null;
      _entranceVipTier = 0;
      _entranceSvipTier = 0;
    });
  }

  void _closeInput() {
    _inputFocus.unfocus();
    if ((_showInput || _replyTo != null) && mounted) {
      setState(() {
        _showInput = false;
        _replyTo = null;
      });
    }
  }

  void _startReply(ChatMessage message) {
    HapticFeedback.selectionClick();
    setState(() {
      _replyTo = message;
      _showInput = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _inputFocus.requestFocus();
    });
  }

  void _leaveOrMinimiseSheet(BuildContext context, AppState state) {
    final currentId = state.currentRoom?.id;
    final moreRooms = state.liveRooms
        .where((room) => room.id != currentId)
        .toList();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close room drawer',
      barrierColor: Colors.black.withValues(alpha: 0.55),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, _, _) {
        final width = (MediaQuery.sizeOf(dialogContext).width * 0.46).clamp(
          168.0,
          260.0,
        );
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: width,
              height: double.infinity,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF4A060D),
                      Color(0xFF2B0B10),
                      Color(0xFF180307),
                    ],
                  ),
                  border: Border(
                    left: BorderSide(color: AppTheme.gold, width: 1.5),
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _drawerCircle(
                              icon: Icons.open_in_full,
                              label: 'Minimize',
                              onTap: () {
                                Navigator.of(dialogContext).pop();
                                state.minimiseRoom();
                                Navigator.of(context).pop();
                              },
                            ),
                            _drawerCircle(
                              icon: Icons.logout,
                              label: 'Logout',
                              onTap: () {
                                Navigator.of(dialogContext).pop();
                                state.leaveRoom();
                                Navigator.of(context).pop();
                              },
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                        child: Text(
                          'More Rooms',
                          style: AppTheme.display(
                            19,
                          ).copyWith(color: AppTheme.gold2),
                        ),
                      ),
                      Expanded(
                        child: moreRooms.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  'No other live rooms right now.',
                                  style: AppTheme.body(
                                    13,
                                    color: Colors.white.withValues(alpha: 0.7),
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  0,
                                  12,
                                  16,
                                ),
                                itemCount: moreRooms.length,
                                itemBuilder: (_, i) {
                                  final room = moreRooms[i];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: InkWell(
                                      onTap: () {
                                        Navigator.of(dialogContext).pop();
                                        _closeInput();
                                        state.enterRoomModel(room);
                                      },
                                      borderRadius: BorderRadius.circular(16),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Color(0xFF5C0E18),
                                              Color(0xFF2B0B10),
                                            ],
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                          border: Border.all(
                                            color: AppTheme.gold.withValues(
                                              alpha: 0.75,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                    top: Radius.circular(16),
                                                  ),
                                              child: Stack(
                                                children: [
                                                  AspectRatio(
                                                    aspectRatio: 1.55,
                                                    child: SizedBox.expand(
                                                      child:
                                                          CloudinaryService.isValidAvatarUrl(
                                                            room.coverUrl,
                                                          )
                                                          ? Image.network(
                                                              room.coverUrl,
                                                              fit: BoxFit.cover,
                                                              alignment:
                                                                  Alignment
                                                                      .center,
                                                              filterQuality:
                                                                  FilterQuality
                                                                      .high,
                                                              cacheWidth: 480,
                                                              errorBuilder:
                                                                  (_, _, _) =>
                                                                      _moreRoomFallback(
                                                                        room,
                                                                      ),
                                                            )
                                                          : _moreRoomFallback(
                                                              room,
                                                            ),
                                                    ),
                                                  ),
                                                  Positioned(
                                                    right: 8,
                                                    bottom: 8,
                                                    child: Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 7,
                                                            vertical: 3,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            const Color(
                                                              0xFF2B0B10,
                                                            ).withValues(
                                                              alpha: 0.82,
                                                            ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              999,
                                                            ),
                                                        border: Border.all(
                                                          color: AppTheme.gold,
                                                        ),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize:
                                                            MainAxisSize.min,
                                                        children: [
                                                          const Icon(
                                                            Icons
                                                                .local_fire_department,
                                                            size: 15,
                                                            color: Color(
                                                              0xFFFF5722,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 2,
                                                          ),
                                                          Text(
                                                            '${room.online}',
                                                            style:
                                                                AppTheme.body(
                                                                  12,
                                                                  weight:
                                                                      FontWeight
                                                                          .w800,
                                                                  color: Colors
                                                                      .white,
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                  if (room.locked)
                                                    const Positioned(
                                                      left: 8,
                                                      top: 8,
                                                      child: Icon(
                                                        Icons.lock,
                                                        size: 18,
                                                        color: Color(
                                                          0xFFFFD54F,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                    10,
                                                    8,
                                                    10,
                                                    10,
                                                  ),
                                              child: Row(
                                                children: [
                                                  Text(
                                                    _flagEmoji(room.country),
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Expanded(
                                                    child: Text(
                                                      room.title,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: AppTheme.body(
                                                        13.5,
                                                        weight: FontWeight.w800,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
    );
  }

  Widget _drawerCircle({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppTheme.goldGradient,
            border: Border.all(color: AppTheme.champagne, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppTheme.gold.withValues(alpha: 0.35),
                blurRadius: 12,
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 62,
                height: 62,
                child: Icon(icon, size: 28, color: const Color(0xFF4A060D)),
              ),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: AppTheme.body(
            12,
            weight: FontWeight.w700,
            color: AppTheme.champagne,
          ),
        ),
      ],
    );
  }

  Widget _moreRoomFallback(RoomModel room) {
    const gradients = <List<Color>>[
      [Color(0xFF7A0E18), Color(0xFFE51B23)],
      [Color(0xFF4A060D), Color(0xFFB4001E)],
      [Color(0xFF8E1220), Color(0xFFFF7A2F)],
      [Color(0xFF5C0E18), Color(0xFFD9A514)],
      [Color(0xFF3D1016), Color(0xFF9A7408)],
    ];
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradients[room.title.hashCode.abs() % gradients.length],
        ),
      ),
      child: Text(
        room.title.isEmpty ? 'M' : room.title.characters.first.toUpperCase(),
        style: const TextStyle(
          color: AppTheme.champagne,
          fontSize: 34,
          fontWeight: FontWeight.w900,
          shadows: [Shadow(color: Color(0xFF4A060D), blurRadius: 8)],
        ),
      ),
    );
  }

  String _flagEmoji(String country) {
    final code = country.trim().toUpperCase();
    if (code.length != 2) return '🌐';
    return String.fromCharCodes(
      code.codeUnits.map((unit) => 0x1F1E6 + unit - 0x41),
    );
  }

  @override
  void dispose() {
    _chatCtrl.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    _entranceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.maintenanceBlocked) {
      return const MaintenanceScreen();
    }
    final room = state.currentRoom;
    if (room == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: Text('No room open', style: AppTheme.display(16))),
      );
    }
    final host = room.isReal
        ? AppUser(
            id: int.tryParse(room.hostZomeoId) ?? 0,
            uid: room.hostUid,
            name: room.hostName,
            level: room.hostLevel,
            country: room.hostCountry,
            bio: '',
          )
        : state.userById(room.hostId);
    final themeIndex =
        (room.isReal ? room.themeIndex : state.roomBg) % _bgGradients.length;
    final bg = _bgGradients[themeIndex];
    // Default room background is the same royal picture as Home/Me
    // (theme 6). A host/admin picture replaces it and is fitted to
    // the full screen; other themes stay available if admin picks one.
    final customBg = CloudinaryService.isValidAvatarUrl(room.themeImageUrl)
        ? room.themeImageUrl
        : '';
    final useHomeBg = customBg.isNotEmpty || themeIndex == 6;
    final isHost = room.isReal
        ? room.hostUid == state.authUid
        : room.hostId == 0;
    if (_entranceName == null &&
        state.entranceQueue.isNotEmpty &&
        (state.entryEffectOn ||
            state.entranceQueue.first.equippedVehicleId.isNotEmpty)) {
      final e = state.entranceQueue.removeAt(0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _entranceName == null) {
          _showEntrance(
            e.sender,
            vehicleId: e.equippedVehicleId,
            micWaveId: e.equippedMicWaveId,
            frameId: e.equippedFrameId,
            avatarUrl: e.avatarUrl,
            entryId: e.equippedEntryId,
            vipTier: e.vipTier,
            svipTier: e.svipTier,
          );
        }
      });
    }
    final latestGift = state.giftEffectOn ? state.latestGiftMessage : null;
    final broadcastText = state.announcement.trim().isNotEmpty
        ? state.announcement.trim()
        : 'Welcome to the live broadcast! Official 24-hour online inspection of the room\'s contents. Any spread of illegal, vulgar, violent and other bad information will be closed.';
    final chat = _chatTab == 'Chat'
        ? state.roomChat.where((m) => !m.isSystem).toList()
        : state.roomChat;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: !_showInput && !keyboardOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeInput();
      },
      child: Scaffold(
        // Keyboard must not squeeze the seat grid: only the chat list
        // (Expanded) shrinks, the input bar rides above the keyboard.
        resizeToAvoidBottomInset: false,
        body: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () {
            if (_showInput || keyboardOpen) _closeInput();
          },
          child: ProBackground(
            imageUrl: customBg,
            gradientColors: useHomeBg ? null : bg,
            child: SafeArea(
              child: Stack(
                key: _stackKey,
                children: [
                  const Positioned.fill(child: _StageBackdrop()),
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 8, 0),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      RoomInformationScreen(room: room),
                                ),
                              ),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 52,
                                height: 52,
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFD54F),
                                      Color(0xFFB8860B),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFFFFC107,
                                      ).withValues(alpha: 0.45),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child:
                                      CloudinaryService.isValidAvatarUrl(
                                        room.coverUrl,
                                      )
                                      ? Image.network(
                                          room.coverUrl,
                                          fit: BoxFit.cover,
                                          cacheWidth: 480,
                                          errorBuilder: (_, _, _) =>
                                              _roomThumbFallback(host),
                                        )
                                      : _roomThumbFallback(host),
                                ),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => _members(context, state),
                                onLongPress: () =>
                                    _roomMenu(context, state, isHost),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  alignment: Alignment.topCenter,
                                  children: [
                                    Container(
                                      margin: const EdgeInsets.only(top: 7),
                                      padding: const EdgeInsets.fromLTRB(
                                        10,
                                        7,
                                        10,
                                        6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            Color(0xFF7A0E18),
                                            Color(0xFF2B0508),
                                            Color(0xFF5C0E18),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(18),
                                        border: Border.all(
                                          color: const Color(0xFFFFC107),
                                          width: 1.6,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(
                                              0xFFFF8F00,
                                            ).withValues(alpha: 0.45),
                                            blurRadius: 14,
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  room.title,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  textAlign: TextAlign.center,
                                                  style: AppTheme.display(17)
                                                      .copyWith(
                                                        color: const Color(
                                                          0xFFFFD54F,
                                                        ),
                                                      ),
                                                ),
                                              ),
                                              const SizedBox(width: 2),
                                              InkWell(
                                                onTap:
                                                    room.hostUid.isEmpty ||
                                                        room.hostUid ==
                                                            state.authUid
                                                    ? null
                                                    : () =>
                                                          state.toggleFollowUid(
                                                            room.hostUid,
                                                          ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                child: Padding(
                                                  padding: const EdgeInsets.all(
                                                    3,
                                                  ),
                                                  child: Stack(
                                                    clipBehavior: Clip.none,
                                                    children: [
                                                      Icon(
                                                        Icons.favorite,
                                                        size: 22,
                                                        color:
                                                            state.followingUids
                                                                .contains(
                                                                  room.hostUid,
                                                                )
                                                            ? const Color(
                                                                0xFFFF2E88,
                                                              )
                                                            : const Color(
                                                                0xFFFF5CA8,
                                                              ),
                                                      ),
                                                      if (!state.followingUids
                                                          .contains(
                                                            room.hostUid,
                                                          ))
                                                        const Positioned(
                                                          right: -3,
                                                          top: -3,
                                                          child: Icon(
                                                            Icons.add_circle,
                                                            size: 11,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.center,
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Text(
                                                  'Room:${room.displayRoomId}',
                                                  style: AppTheme.body(
                                                    12,
                                                    weight: FontWeight.w600,
                                                    color: Colors.white
                                                        .withValues(
                                                          alpha: 0.75,
                                                        ),
                                                  ),
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    gradient:
                                                        const LinearGradient(
                                                          colors: [
                                                            Color(0xFFFFB300),
                                                            Color(0xFFFF6F00),
                                                          ],
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        Icons.star,
                                                        size: 11,
                                                        color: Colors.white,
                                                      ),
                                                      const SizedBox(width: 2),
                                                      _liveSenderLevelText(
                                                        state,
                                                        uid: host.uid,
                                                        style: AppTheme.body(
                                                          11,
                                                          weight:
                                                              FontWeight.w800,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 5),
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(
                                                          alpha: 0.45,
                                                        ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          999,
                                                        ),
                                                    border: Border.all(
                                                      color: const Color(
                                                        0xFFFFD54F,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        room.isBirthday
                                                            ? Icons.cake
                                                            : Icons.forum,
                                                        size: 11,
                                                        color: const Color(
                                                          0xFFFFD54F,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        room.isBirthday
                                                            ? 'Birthday'
                                                            : 'Chat',
                                                        style: AppTheme.body(
                                                          11,
                                                          weight:
                                                              FontWeight.w800,
                                                          color: Colors.white,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Positioned(
                                      top: -4,
                                      child: _RoyalCrown(width: 34, height: 18),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Share room',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.share,
                                color: Color(0xFFFFD54F),
                                size: 26,
                              ),
                              onPressed: () => _shareRoom(context, room.id),
                            ),
                            IconButton(
                              tooltip: 'Leave or minimise',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.power_settings_new,
                                color: Color(0xFFFFD54F),
                                size: 28,
                              ),
                              onPressed: () =>
                                  _leaveOrMinimiseSheet(context, state),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF7A0E18),
                                    Color(0xFF2B0508),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFFFC107),
                                  width: 1.4,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.emoji_events,
                                    size: 17,
                                    color: Color(0xFFFFC107),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    state.formatCompact(room.coins),
                                    style: AppTheme.body(
                                      13,
                                      weight: FontWeight.w800,
                                      color: const Color(0xFFFFD54F),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Tooltip(
                              message: LiveKitVoiceService.statusLabel(
                                state.voiceStatus,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    state.voiceStatus == VoiceStatus.muted ||
                                            state.mutedByHost
                                        ? Icons.mic_off
                                        : Icons.graphic_eq,
                                    size: 19,
                                    color:
                                        state.voiceStatus ==
                                            VoiceStatus.connected
                                        ? const Color(0xFF69F0AE)
                                        : state.voiceStatus == VoiceStatus.error
                                        ? const Color(0xFFEF9A9A)
                                        : const Color(0xFFFFD54F),
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    state.mutedByHost
                                        ? 'Muted by host'
                                        : state.voiceStatus ==
                                              VoiceStatus.connected
                                        ? 'Voice on'
                                        : state.voiceStatus ==
                                              VoiceStatus.connecting
                                        ? 'Voice connecting...'
                                        : state.voiceStatus == VoiceStatus.error
                                        ? 'Voice error'
                                        : state.voiceStatus == VoiceStatus.muted
                                        ? 'Muted'
                                        : 'Voice',
                                    style: AppTheme.body(
                                      10.5,
                                      weight: FontWeight.w800,
                                      color: Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: state.voiceSpeakerOn
                                  ? 'Speaker on. Tap for earpiece'
                                  : 'Earpiece. Tap for speaker',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 30,
                                minHeight: 30,
                              ),
                              icon: Icon(
                                state.voiceSpeakerOn
                                    ? Icons.volume_up
                                    : Icons.headphones,
                                size: 18,
                                color: const Color(0xFFFFD54F),
                              ),
                              onPressed: () => state.toggleSpeaker(),
                            ),
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: _onlineStack(context, state, room),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (state.voiceError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: AppTheme.err),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      state.voiceError!,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.body(
                                        11,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  if (state.voiceStatus ==
                                      VoiceStatus.error) ...[
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: () => state.retryVoice(),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: AppTheme.goldGradient,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          'Retry voice',
                                          style: AppTheme.body(
                                            11,
                                            weight: FontWeight.w900,
                                            color: AppTheme.darkText,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      _pkBar(state, isHost),
                      _seatInviteBanner(state),
                      if (isHost) _seatRequestsBanner(context, state),
                      if (state.backendError != null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppTheme.err),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    state.backendError!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      12,
                                      weight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Dismiss',
                                  visualDensity: VisualDensity.compact,
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 28,
                                    minHeight: 28,
                                  ),
                                  icon: const Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  onPressed: () =>
                                      setState(() => state.backendError = null),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ...[
                        // Full-screen entry effects (VIP video,
                        // car, video entry, VIP/SVIP card) carry
                        // their own name pill; the generic banner
                        // card must not show behind/after them.
                        if (_entranceName != null &&
                            !VipEntryEffect.hasVideoEntry(_entranceVipTier) &&
                            !CarEntryEffect.hasVehicle(
                              _entranceVehicleId ?? '',
                            ) &&
                            !EntryEffectOverlay.isVideoEntry(
                              _entranceEntryId ?? '',
                            ) &&
                            !VipEntryEffect.hasEffect(_entranceVipTier) &&
                            !VipEntryEffect.hasSvipEffect(_entranceSvipTier))
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors:
                                      EconomyCatalog.storeItemById(
                                        _entranceVehicleId ?? '',
                                      )?.colors ??
                                      [AppTheme.gold2, AppTheme.gold],
                                ),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: AppTheme.cardShadow,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    EconomyCatalog.storeItemById(
                                          _entranceVehicleId ?? '',
                                        )?.icon ??
                                        Icons.star,
                                    size: 15,
                                    color: AppTheme.darkText,
                                  ),
                                  const SizedBox(width: 6),
                                  if ((_entranceFrameId ?? '').isNotEmpty)
                                    AnimatedDecorationFrame(
                                      frameId: _entranceFrameId!,
                                      size: 26,
                                      child: CircleAvatar(
                                        radius: 13,
                                        backgroundColor: AppTheme.card,
                                        backgroundImage:
                                            (_entranceAvatarUrl ?? '').isEmpty
                                            ? null
                                            : NetworkImage(_entranceAvatarUrl!),
                                        child:
                                            (_entranceAvatarUrl ?? '').isEmpty
                                            ? Text(
                                                _entranceName!.characters.first
                                                    .toUpperCase(),
                                                style: AppTheme.body(
                                                  11,
                                                  weight: FontWeight.w800,
                                                ),
                                              )
                                            : null,
                                      ),
                                    ),
                                  if ((_entranceMicWaveId ?? '')
                                      .isNotEmpty) ...[
                                    const SizedBox(width: 4),
                                    MicWaveDecoration(
                                      micWaveId: _entranceMicWaveId!,
                                      speaking: true,
                                      width: 42,
                                      height: 16,
                                    ),
                                  ],
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      EconomyCatalog.storeItemById(
                                                _entranceVehicleId ?? '',
                                              ) ==
                                              null
                                          ? '$_entranceName entered the room'
                                          : '$_entranceName arrived in ${EconomyCatalog.storeItemById(_entranceVehicleId ?? '')!.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTheme.body(
                                        13,
                                        weight: FontWeight.w800,
                                        color: AppTheme.darkText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        StreamBuilder<Map<String, String>>(
                          stream: Firebase.apps.isEmpty
                              ? null
                              : _cpStreamForSeated(state),
                          builder: (context, cpSnapshot) {
                            final cpPartners =
                                cpSnapshot.data ?? const <String, String>{};
                            return _seatArea(context, state, cpPartners);
                          },
                        ),
                      ],
                      const RoomMusicMiniPlayer(),
                      Expanded(
                        flex: 4,
                        child: _inlineChatPanel(state, chat, broadcastText),
                      ),
                      if (!keyboardOpen && !_showInput)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              _bottomAction(
                                'assets/icons/golden-chat.webp',
                                'Chat',
                                0,
                                () {
                                  setState(() => _showInput = !_showInput);
                                  if (_showInput) _inputFocus.requestFocus();
                                },
                              ),
                              _bottomAction(
                                'assets/icons/golden-inbox.webp',
                                'Inbox',
                                state.unreadNotifications,
                                () => _inboxSheet(context, state),
                              ),
                              _bottomAction(
                                'assets/icons/golden-tools.webp',
                                'Tools',
                                0,
                                () => _toolsSheet(context, state),
                              ),
                              _bottomAction(
                                'assets/icons/golden-mic-off.webp',
                                state.micIndex >= 0 && state.muted
                                    ? 'Unmute'
                                    : 'Mute',
                                0,
                                () => state.toggleMic(),
                                active: state.micIndex >= 0 && !state.muted,
                              ),
                              _bottomAction(
                                'assets/icons/golden-emoji.webp',
                                'Emoji',
                                0,
                                () => _emojiSheet(context),
                              ),
                              _bottomAction(
                                'assets/icons/golden-games.webp',
                                'Games',
                                0,
                                () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const GameCenterScreen(),
                                  ),
                                ),
                              ),
                              _bottomAction(
                                'assets/icons/golden-gift.webp',
                                'Gift',
                                0,
                                () => showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => GiftSheet(
                                    targetUid: room.hostUid,
                                    targetName: room.hostName,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  // Gift banners float as an overlay below the
                  // header: they never take Column space, so the
                  // mic seats stay exactly in place when a banner
                  // slides in or out.
                  if (state.currentGlobalGiftBanner != null ||
                      latestGift != null)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 96,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Global big-gift marquee: a big gift in
                          // ANY room runs across the top of every
                          // room; tap joins that room.
                          if (state.currentGlobalGiftBanner != null)
                            _GlobalGiftMarquee(
                              key: ValueKey(
                                'globalgift_${state.currentGlobalGiftBanner!.id}',
                              ),
                              banner: state.currentGlobalGiftBanner!,
                              onTap: () => state.enterRoom(
                                state.currentGlobalGiftBanner!.roomId,
                              ),
                            ),
                          if (latestGift != null)
                            IgnorePointer(
                              child: _SlidingGiftBanner(
                                // A new gift gets a new key, so the
                                // banner slides in again for that gift
                                // instead of staying stuck on screen.
                                key: ValueKey(
                                  'winbanner_${latestGift.id.isNotEmpty ? latestGift.id : '${latestGift.text}_${latestGift.createdAt?.millisecondsSinceEpoch ?? 0}'}',
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    4,
                                    12,
                                    0,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 7,
                                    ),
                                    // Ayome WIN banner: dark centre, thick
                                    // golden ornate border, gold glow.
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF3A2403),
                                          Color(0xFF171003),
                                          Color(0xFF3A2403),
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: const Color(0xFFFFC107),
                                        width: 2.6,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(
                                            0xFFFFC107,
                                          ).withValues(alpha: 0.55),
                                          blurRadius: 16,
                                        ),
                                      ],
                                    ),
                                    child: _WinBannerShine(
                                      child: _giftBannerRow(latestGift),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  if (_showInput) _chatInputBar(state),
                  // Gift just sent: centre popup for a few seconds
                  // with the real gift artwork (Lion shows Lion),
                  // the sender and the amount. Everyone in the
                  // room sees it; it hides itself.
                  if (state.giftPopupMessage != null)
                    Center(
                      child: IgnorePointer(
                        child: _GiftCentrePopup(
                          key: ValueKey('giftpopup_${state.giftPopupCounter}'),
                          gift: state.giftPopupMessage!,
                        ),
                      ),
                    )
                  else if (state.giftFlyText != null)
                    // No giant gift-box icon in the centre (Haroon
                    // photo 24 Dec): the real gift art already
                    // shows in the centre popup and flies to the
                    // mic. This is only a small text pill now.
                    Center(
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFFFD54F),
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            state.giftFlyText!,
                            style: AppTheme.body(
                              14,
                              weight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Gift combo: gifts fly mic-to-mic on every tap,
                  // milestone numbers flash in the centre, the blue
                  // banner counts xN with the running +coins total
                  // and the pink Combo button re-sends instantly.
                  for (final fly in state.giftComboFlies)
                    _GiftComboFly(
                      key: ValueKey('combofly_${fly.id}'),
                      gift: fly.gift,
                      start: _seatCenter(fly.senderSeat, sender: true),
                      end: _seatCenter(fly.recipientSeat),
                      onDone: () => state.removeGiftComboFly(fly.id),
                    ),
                  if (state.giftComboMilestone != null)
                    Center(
                      child: IgnorePointer(
                        child: _ComboMilestone(
                          key: ValueKey(
                            'combomilestone_${state.giftComboMilestone}',
                          ),
                          count: state.giftComboMilestone!,
                        ),
                      ),
                    ),
                  if (state.giftComboNotice != null)
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 190,
                      child: IgnorePointer(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppTheme.err),
                            ),
                            child: Text(
                              state.giftComboNotice!,
                              textAlign: TextAlign.center,
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (state.giftComboActive) ...[
                    Positioned(
                      left: 10,
                      right: 80,
                      bottom: 104,
                      child: IgnorePointer(child: _comboBanner(state)),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 92,
                      child: _comboButton(context, state),
                    ),
                  ],
                  // VIP supplied entry video first: full screen
                  // for everyone, never the card/car/entry behind
                  // it. Then equipped car entry (moving, full
                  // screen) — a stale/video entry id or VIP tier
                  // must never suppress it to a text line only.
                  if (VipEntryEffect.hasVideoEntry(_entranceVipTier) &&
                      _entranceName != null)
                    Positioned.fill(
                      child: EntryEffectOverlay(
                        key: ValueKey(
                          'vip-video-entry-$_entranceVipTier-$_entranceName',
                        ),
                        effectId: 'vip-entry-$_entranceVipTier',
                        name: _entranceName!,
                        avatarUrl: _entranceAvatarUrl ?? '',
                        onDone: _hideEntrance,
                        muted: !state.soundOn,
                      ),
                    )
                  else if (state.carAnimationAutoPlay &&
                      CarEntryEffect.hasVehicle(_entranceVehicleId ?? '') &&
                      _entranceName != null)
                    Positioned.fill(
                      child: CarEntryEffect(
                        key: ValueKey(
                          'car-entry-$_entranceVehicleId-$_entranceName',
                        ),
                        vehicleId: _entranceVehicleId!,
                        name: _entranceName!,
                        avatarUrl: _entranceAvatarUrl ?? '',
                        onDone: _hideEntrance,
                      ),
                    )
                  else if (EntryEffectOverlay.isVideoEntry(
                        _entranceEntryId ?? '',
                      ) &&
                      _entranceName != null)
                    Positioned.fill(
                      child: EntryEffectOverlay(
                        key: ValueKey('entry-$_entranceEntryId-$_entranceName'),
                        effectId: _entranceEntryId!,
                        name: _entranceName!,
                        avatarUrl: _entranceAvatarUrl ?? '',
                        onDone: _hideEntrance,
                        muted: !state.soundOn,
                      ),
                    )
                  else if ((VipEntryEffect.hasEffect(_entranceVipTier) ||
                          VipEntryEffect.hasSvipEffect(_entranceSvipTier)) &&
                      _entranceName != null)
                    Positioned.fill(
                      child: VipEntryEffect(
                        key: ValueKey(
                          'vip-entry-$_entranceVipTier-$_entranceSvipTier-$_entranceName',
                        ),
                        level: _entranceVipTier,
                        svipLevel: _entranceSvipTier,
                        name: _entranceName!,
                        avatarUrl: _entranceAvatarUrl ?? '',
                        onDone: _hideEntrance,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roomThumbFallback(AppUser host) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              AppTheme.roomGradients[host.id % AppTheme.roomGradients.length],
        ),
      ),
      child: Text(
        host.initials,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    );
  }

  Widget _onlineStack(BuildContext context, AppState state, RoomModel room) {
    final members = state.roomMembers.where((m) => m.online).toList();
    final count = room.isReal
        ? (members.isEmpty ? room.online : members.length)
        : room.online + state.extraOnline;
    final shown = members.take(5).toList();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _members(context, state),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (shown.isNotEmpty)
              SizedBox(
                width: 24.0 + (shown.length - 1) * 15,
                height: 26,
                child: Stack(
                  children: [
                    for (var k = 0; k < shown.length; k++)
                      Positioned(
                        left: k * 15.0,
                        child: Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFFFC107),
                              width: 1.4,
                            ),
                            gradient: LinearGradient(
                              colors:
                                  AppTheme.roomGradients[shown[k]
                                          .nickname
                                          .hashCode
                                          .abs() %
                                      AppTheme.roomGradients.length],
                            ),
                            image:
                                CloudinaryService.isValidAvatarUrl(
                                  shown[k].avatarUrl,
                                )
                                ? DecorationImage(
                                    image: NetworkImage(shown[k].avatarUrl),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                          child:
                              CloudinaryService.isValidAvatarUrl(
                                shown[k].avatarUrl,
                              )
                              ? null
                              : Text(
                                  shown[k].nickname.characters.first
                                      .toUpperCase(),
                                  style: AppTheme.body(
                                    11,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(width: 5),
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFB4001E), Color(0xFF5C0E18)],
                ),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFC107), width: 1.3),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person, size: 13, color: Colors.white),
                  Text(
                    '$count',
                    maxLines: 1,
                    style: AppTheme.body(
                      9.5,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Live Sending (LV) level text for seat/host/member rows.
  /// These rows used the static profile/member level (usually 1),
  /// so the seat chip and members list disagreed with the LV
  /// badge on the same user's profile after gifting. Own level
  /// includes in-flight gift Exp, exactly like the profile.
  Widget _liveSenderLevelText(
    AppState state, {
    required String uid,
    required TextStyle style,
    String prefix = '',
    String suffix = '',
  }) {
    // Wallet totals only; while loading/failed the chip shows
    // a neutral placeholder, never a guessed LV 0 that then
    // jumps to the assigned LV 70.
    return LiveWalletLevels(
      uid: uid,
      builder: (context, senderLevel, _, _) => Text(
        '$prefix${senderLevel ?? '--'}$suffix',
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: style,
      ),
    );
  }

  /// Live Sending/Receiving tags for any user. Levels come from
  /// that user's wallet totals (totalGiftSent/totalGiftReceived),
  /// never from the static profile.level, so a gift changes the
  /// LV/heart tag and milestone badge on every phone at once.
  /// While the wallet loads, LV/heart show placeholders and no
  /// milestone/medal is guessed.
  Widget _liveProfileTags(
    AppState state, {
    required String uid,
    required int vipTier,
    required int svipTier,
    String familyName = '',
    List<String> tags = const [],
    String agencyId = '',
    String bdId = '',
    String hostAgencyId = '',
    bool showTierTag = true,
    bool showMedals = true,
    bool compact = false,
    WrapAlignment alignment = WrapAlignment.center,
  }) {
    final own = uid.isNotEmpty && uid == state.authUid;
    return LiveWalletLevels(
      uid: uid,
      builder: (context, senderLevel, receiverLevel, wallet) {
        final ready = senderLevel != null && receiverLevel != null;
        return ProfileTags(
          level: senderLevel ?? 0,
          charm: receiverLevel ?? 0,
          levelsReady: ready,
          earnedMedals: !showMedals || !ready
              ? const []
              : own
              ? state.earnedMedals
              : state.earnedMedalsForWallet(
                  wallet,
                  familyJoined: familyName.isNotEmpty,
                ),
          vipTier: vipTier,
          svipTier: svipTier,
          familyName: familyName,
          tags: tags,
          agencyId: agencyId,
          bdId: bdId,
          hostAgencyId: hostAgencyId,
          showTierTag: showTierTag,
          compact: compact,
          alignment: alignment,
        );
      },
    );
  }

  Widget _chatCard(AppState state, ChatMessage m) {
    final member = state.roomMembers
        .where((e) => e.uid == m.senderUid)
        .firstOrNull;
    final isHostMsg =
        state.currentRoom != null &&
        m.senderUid.isNotEmpty &&
        m.senderUid == state.currentRoom!.hostUid;
    final isSelfMsg = m.senderUid.isNotEmpty && m.senderUid == state.authUid;
    final avatarUrl = isSelfMsg && (state.myProfile?.avatarUrl ?? '').isNotEmpty
        ? state.myProfile!.avatarUrl
        : (member?.avatarUrl ?? '').isNotEmpty
        ? member!.avatarUrl
        : m.avatarUrl;
    final displayName =
        isSelfMsg && (state.myProfile?.nickname ?? '').isNotEmpty
        ? state.myProfile!.nickname
        : (member?.nickname ?? '').isNotEmpty
        ? member!.nickname
        : m.sender;
    // One tier everywhere: the live profile/member value wins over
    // the snapshot saved in an old message doc, including zero /
    // empty after a removal. Falling back to the snapshot (or
    // unioning its tags) made removed VIP/tags/frames keep
    // showing on every old chat card.
    final vipTier = isSelfMsg
        ? state.vipTier
        : member != null
        ? member.vipTier
        : m.vipTier;
    final svipTier = isSelfMsg
        ? state.svipTier
        : member != null
        ? member.svipTier
        : m.svipTier;
    final frameId = isSelfMsg
        ? (state.myProfile?.equippedFrameId ?? m.equippedFrameId)
        : member != null
        ? member.equippedFrameId
        : m.equippedFrameId;
    final roleTags = <String>[
      if (isSelfMsg)
        ...(state.myProfile?.tags ?? const <String>[])
      else if (member != null)
        ...member.tags
      else
        ...m.senderTags,
      if (isSelfMsg && state.isGlobalManager) 'Global Manager',
      if (isSelfMsg && state.isSuperAdmin) 'Super Admin',
      if (isHostMsg) 'Host',
      if (!isHostMsg && member?.role == 'cohost') 'Co-Host',
      if (m.isGift) 'Gift',
    ];
    void openProfile() {
      if (m.senderUid.isEmpty) return;
      final seatUser = state.seats
          .where((u) => u != null && u.uid == m.senderUid)
          .firstOrNull;
      _profilePopup(
        context,
        state,
        seatUser ??
            AppUser(
              id: int.tryParse(member?.zomeoId ?? '') ?? 0,
              uid: m.senderUid,
              name: displayName,
              level: isSelfMsg ? state.senderLevel : (member?.level ?? m.level),
              country: member?.country ?? 'PK',
              bio: '',
              muted: member?.muted ?? false,
              equippedFrameId: frameId,
              equippedSeatFrameId: member?.equippedSeatFrameId ?? '',
              equippedMicWaveId:
                  member?.equippedMicWaveId ?? m.equippedMicWaveId,
              equippedVehicleId:
                  member?.equippedVehicleId ?? m.equippedVehicleId,
              equippedEntryId: member?.equippedEntryId ?? m.equippedEntryId,
              avatarUrl: avatarUrl,
              vipTier: vipTier,
              svipTier: svipTier,
              goldenId: member?.goldenId ?? m.goldenId,
              zomeoId: (member?.zomeoId ?? '').isNotEmpty
                  ? member!.zomeoId
                  : m.senderZomeoId,
              tags: roleTags,
            ),
      );
    }

    return _SwipeToReply(
      onReply: () => _startReply(m),
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.86,
          ),
          // Whole card is tappable (DP, name, tags and message), so a
          // tap anywhere on the card opens the sender profile card.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: m.senderUid.isEmpty ? null : openProfile,
            child: VipBubble(
              vipTier: vipTier,
              svipTier: svipTier,
              isGift: m.isGift,
              child: Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.fromLTRB(9, 7, 11, 8),
                decoration: VipBubbleStyle.decoration(
                  vipTier: vipTier,
                  svipTier: svipTier,
                  isGift: m.isGift,
                  radius: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: m.senderUid.isEmpty ? null : openProfile,
                      // Live profile frame/DP: a sender who left
                      // the room (or equipped after sending) still
                      // shows the current frame, not the snapshot
                      // saved in the old message document.
                      child: LiveProfileAvatar(
                        uid: m.senderUid,
                        fallback: AppUser(
                          id: int.tryParse(member?.zomeoId ?? '') ?? 0,
                          uid: m.senderUid,
                          name: displayName,
                          level: isSelfMsg
                              ? state.senderLevel
                              : (member?.level ?? m.level),
                          country: member?.country ?? 'PK',
                          bio: '',
                          avatarUrl: avatarUrl,
                          equippedFrameId: frameId,
                          equippedSeatFrameId:
                              member?.equippedSeatFrameId ?? '',
                          vipTier: vipTier,
                          svipTier: svipTier,
                        ),
                        size: 44,
                        framed: true,
                        vipTierFloor: isSelfMsg ? state.vipTier : 0,
                        svipTierFloor: isSelfMsg ? state.svipTier : 0,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: m.senderUid.isEmpty ? null : openProfile,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        AppTheme.body(
                                          13.5,
                                          weight: FontWeight.w800,
                                          color: const Color(0xFFFFE082),
                                        ).copyWith(
                                          shadows: const [
                                            Shadow(
                                              color: Color(0x80000000),
                                              offset: Offset(0, 1),
                                              blurRadius: 3,
                                            ),
                                          ],
                                        ),
                                  ),
                                ),
                                // Plain small ID only in chat: the big
                                // golden wings chip next to the DP
                                // frame looked like a second frame.
                                // The golden chip stays on profile.
                                if (((member?.zomeoId ?? '').isNotEmpty
                                        ? member!.zomeoId
                                        : m.senderZomeoId)
                                    .isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  Text(
                                    'ID ${(member?.zomeoId ?? '').isNotEmpty ? member!.zomeoId : m.senderZomeoId}',
                                    maxLines: 1,
                                    style: AppTheme.body(
                                      10.5,
                                      weight: FontWeight.w700,
                                      color: const Color(0xFFFFD54F),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          // Screenshot style: name, then SVIP/VIP
                          // tag + level badges, role tags, message
                          // below.
                          _liveProfileTags(
                            state,
                            uid: m.senderUid,
                            vipTier: vipTier,
                            svipTier: svipTier,
                            familyName:
                                (isSelfMsg
                                        ? state.myProfile?.familyId
                                        : member?.familyId) ==
                                    'sweet-family'
                                ? 'Sweet Family'
                                : '',
                            tags: roleTags,
                            showTierTag: true,
                            compact: true,
                            alignment: WrapAlignment.start,
                          ),
                          const SizedBox(height: 5),
                          if (m.hasReply) ...[
                            Container(
                              padding: const EdgeInsets.fromLTRB(8, 5, 8, 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(8),
                                border: const Border(
                                  left: BorderSide(
                                    color: Color(0xFFFFD54F),
                                    width: 3,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    m.replyToSender,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      11.5,
                                      weight: FontWeight.w800,
                                      color: const Color(0xFFFFE082),
                                    ),
                                  ),
                                  Text(
                                    m.replyToText,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      12,
                                      color: Colors.white.withValues(
                                        alpha: 0.85,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                          ],
                          if (m.imageUrl.startsWith('https://'))
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                m.imageUrl,
                                width: 180,
                                height: 140,
                                cacheWidth: 720,
                                fit: BoxFit.cover,
                                filterQuality: FilterQuality.high,
                                errorBuilder: (_, _, _) => Container(
                                  width: 180,
                                  height: 140,
                                  alignment: Alignment.center,
                                  color: Colors.white.withValues(alpha: 0.12),
                                  child: const Icon(
                                    Icons.image_outlined,
                                    size: 34,
                                    color: Colors.white70,
                                  ),
                                ),
                              ),
                            )
                          else if (m.isGift)
                            _giftChatLine(m)
                          else if (EmojiReactions.isEmojiOnly(m.text))
                            _BigChatEmoji(emoji: m.text.trim())
                          else if (m.text != '[Image]')
                            Text(
                              m.text,
                              style: AppTheme.body(13.5, color: Colors.white),
                            )
                          else
                            const Icon(
                              Icons.image_outlined,
                              size: 30,
                              color: Colors.white70,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _emojiSheet(BuildContext context) {
    final state = context.read<AppState>();
    if (state.micIndex < 0) {
      AppPopup.show(context, 'Take a mic seat first, then send a reaction.');
      return;
    }
    // Ayome panel: dark sheet, big animated emojis, Recently row
    // and All Emojis grid. The panel stays open while picking, so
    // several emojis can be sent one after another and each one
    // shows big on the seat frame and in the chat card.
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EmojiPanel(state: state),
    );
  }

  Widget _pkBar(AppState state, bool isHost) {
    if (state.pkAuid.isEmpty || state.pkBuid.isEmpty) {
      return const SizedBox.shrink();
    }
    final remaining = state.pkEndsAt?.difference(DateTime.now());
    final countdown = state.pkEnded
        ? 'PK ended'
        : remaining == null
        ? ''
        : '${remaining.inMinutes}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';
    final total = state.pkScoreA + state.pkScoreB;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.pink),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${state.pkAName}  ${state.pkScoreA}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                Text(
                  state.pkWinnerName == null
                      ? 'PK  $countdown'
                      : state.pkWinnerName == 'Draw'
                      ? 'PK Draw'
                      : '${state.pkWinnerName} wins PK',
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w800,
                    color: AppTheme.gold2,
                  ),
                ),
                Expanded(
                  child: Text(
                    '${state.pkScoreB}  ${state.pkBName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                if (isHost)
                  IconButton(
                    tooltip: state.pkEnded ? 'Clear PK' : 'End PK',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                      color: Colors.white,
                    ),
                    onPressed: () => state.endPk(clear: state.pkEnded),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: total == 0 ? 0.5 : state.pkScoreA / total,
              minHeight: 6,
              backgroundColor: AppTheme.pink.withValues(alpha: 0.5),
              valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.gold2),
            ),
            const SizedBox(height: 4),
            Text(
              'Gift coins sent to each PK user count as score.',
              style: AppTheme.body(
                10,
                color: Colors.white.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seatInviteBanner(AppState state) {
    final index = state.mySeatInviteIndex;
    if (index < 0 || state.micIndex >= 0) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.gold2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Host invited you to seat ${index + 1}',
                style: AppTheme.body(
                  12,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            TextButton(
              onPressed: () => state.acceptSeatInvite(),
              child: const Text('Accept'),
            ),
            TextButton(
              onPressed: () => state.declineSeatInvite(),
              child: const Text('Decline'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _seatRequestsBanner(BuildContext context, AppState state) {
    final requests = state.seatRequests;
    if (requests.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: InkWell(
        onTap: () => _seatRequestsSheet(context, state),
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.gold2),
          ),
          child: Text(
            '${requests.length} seat request${requests.length == 1 ? '' : 's'} - tap to review',
            style: AppTheme.body(
              12,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  void _seatRequestsSheet(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Seat requests', style: AppTheme.display(16)),
              const SizedBox(height: 8),
              if (state.seatRequests.isEmpty)
                Text(
                  'No seat requests right now.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                )
              else
                ...state.seatRequests.map(
                  (member) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(member.nickname, style: AppTheme.body(14)),
                    subtitle: Text(
                      'Seat ${(state.seatRequestByUid[member.uid] ?? -1) + 1}',
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () async {
                            await state.approveSeatRequest(member);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          child: const Text('Approve'),
                        ),
                        TextButton(
                          onPressed: () async {
                            await state.declineSeatRequest(member);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          child: const Text('Decline'),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _inviteSheet(BuildContext context, AppState state, int seatIndex) {
    final listeners = state.roomMembers
        .where((member) => member.seatIndex < 0 && member.uid != state.authUid)
        .toList();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invite to seat ${seatIndex + 1}',
                style: AppTheme.display(16),
              ),
              const SizedBox(height: 8),
              if (listeners.isEmpty)
                Text(
                  'No listeners in the room to invite yet.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                )
              else
                ...listeners.map(
                  (member) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(member.nickname, style: AppTheme.body(14)),
                    trailing: TextButton(
                      onPressed: () async {
                        await state.inviteToSeat(member, seatIndex);
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          AppPopup.show(
                            context,
                            'Invite sent to ${member.nickname}',
                          );
                        }
                      },
                      child: const Text('Invite'),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chatTabBtn(String label) {
    final selected = _chatTab == label;
    return InkWell(
      onTap: () => setState(() => _chatTab = label),
      child: Column(
        children: [
          Text(
            label,
            style: AppTheme.body(
              15,
              weight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected
                  ? const Color(0xFFFFD54F)
                  : const Color(0xFFD98A8A),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 24,
            height: 2,
            decoration: BoxDecoration(
              color: selected ? AppTheme.selection : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomAction(
    String asset,
    String label,
    int badge,
    VoidCallback onTap, {
    bool enabled = true,
    bool active = false,
  }) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 52,
            child: Center(
              child: SizedBox(
                width: 44,
                height: 52,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: enabled ? 1 : 0.45,
                      child: active
                          ? const CustomPaint(
                              size: Size(32, 32),
                              painter: _ThickMicPainter(
                                muted: false,
                                color: Color(0xFFFFD66B),
                              ),
                            )
                          : Image.asset(
                              asset,
                              width: 34,
                              height: 34,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                    ),
                    if (badge > 0)
                      Positioned(
                        right: 0,
                        top: 2,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            badge > 99 ? '99+' : '$badge',
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFB3122E),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Centre of a mic seat in stack coordinates for the combo fly
  /// animation. Not seated: sender flies from the Combo button
  /// corner, recipient lands mid-screen.
  Offset _seatCenter(int seat, {bool sender = false}) {
    final size = MediaQuery.sizeOf(context);
    try {
      final stackBox =
          _stackKey.currentContext?.findRenderObject() as RenderBox?;
      if (seat >= 0 && seat < _seatKeys.length && stackBox != null) {
        final box =
            _seatKeys[seat].currentContext?.findRenderObject() as RenderBox?;
        if (box != null && box.hasSize) {
          final topLeft = box.localToGlobal(Offset.zero, ancestor: stackBox);
          // Seat circle sits in the upper part of the cell.
          return topLeft + Offset(box.size.width / 2, box.size.width * 0.42);
        }
      }
    } catch (_) {}
    return sender
        ? Offset(size.width - 42, size.height - 150)
        : Offset(size.width / 2, size.height * 0.32);
  }

  /// Blue combo banner: sender DP/name, recipient, gift, xN and
  /// the running total in the red +coins box.
  Widget _comboBanner(AppState state) {
    final gift = state.giftComboGift!;
    final recipients = state.giftComboRecipients;
    final toName = recipients.isEmpty
        ? ''
        : recipients.length == 1
        ? recipients.first.name
        : '${recipients.first.name} +${recipients.length - 1}';
    final avatar = state.myProfile?.avatarUrl ?? '';
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 4, 7, 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xE61D4ED8), Color(0xE60EA5E9)],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white70, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0EA5E9).withValues(alpha: 0.55),
            blurRadius: 14,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: Colors.white24,
            backgroundImage: CloudinaryService.isValidAvatarUrl(avatar)
                ? NetworkImage(avatar)
                : null,
            child: CloudinaryService.isValidAvatarUrl(avatar)
                ? null
                : const Icon(Icons.person, size: 18, color: Colors.white),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.myProfile?.nickname ?? state.me.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    11,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'to $toName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(10, color: Colors.white70),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          GiftArt(gift: gift, size: 24),
          Text(
            'x${state.giftComboCount}',
            style: AppTheme.body(
              14,
              weight: FontWeight.w900,
              color: const Color(0xFFFFE082),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '+${state.formatNumber(state.giftComboTotalCoins)}',
              style: AppTheme.body(
                11,
                weight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Big pink Combo button: every tap re-sends the same gift at
  /// once, no panel. Balance is checked per tap in AppState.
  Widget _comboButton(BuildContext context, AppState state) {
    return GestureDetector(
      onTap: () {
        final error = state.tapGiftCombo();
        if (error != null && context.mounted) {
          AppPopup.show(context, error);
        }
      },
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            center: Alignment(-0.35, -0.4),
            colors: [Color(0xFFFF8FAB), Color(0xFFFF2E88), Color(0xFFC2185B)],
          ),
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF2E88).withValues(alpha: 0.65),
              blurRadius: 18,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GiftArt(gift: state.giftComboGift!, size: 22),
            Text(
              'Combo',
              style: AppTheme.body(
                10,
                weight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            Text(
              'x${state.giftComboCount}',
              style: AppTheme.body(
                11,
                weight: FontWeight.w800,
                color: const Color(0xFFFFE082),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Mic seats for the current Room Mode. Chat: 5 / 9 / 15 / 20
  /// seats. Birthday: heart layout, 15 seats or 16 with the large
  /// central Boss seat (seat 1). The 15-seat chat grid keeps its
  /// exact Ayome-measured cell size; other modes reuse the same
  /// seat widget so frame/DP fit never changes.
  /// CP partner stream scoped to the seated uids, recreated
  /// only when the seated set changes (speaking/mute rebuilds
  /// keep the same subscription). Partner seat-leave is
  /// handled by the both-seated check on each seat; accept /
  /// remove streams in through the relationship query.
  Stream<Map<String, String>> _cpStreamForSeated(AppState state) {
    final seated = state.seats
        .map((seat) => seat?.uid ?? '')
        .where((uid) => uid.isNotEmpty)
        .toSet();
    final key = (seated.toList()..sort()).join(',');
    if (_cpPartnerStream == null || _cpPartnerStreamKey != key) {
      _cpPartnerStreamKey = key;
      _cpPartnerStream = RelationshipService().activeCpPartnerStreamForUids(
        seated,
      );
    }
    return _cpPartnerStream!;
  }

  Widget _seatArea(
    BuildContext context,
    AppState state,
    Map<String, String> cpPartners,
  ) {
    final room = state.currentRoom;
    final count = state.seats.length;
    final width = MediaQuery.sizeOf(context).width - 12;
    final cellW = width / 5;
    final cellH = cellW / 0.87;

    Widget seatCell(int i, {double scale = 1}) {
      final seat = KeyedSubtree(
        key: _seatKeys[i],
        child: _seat(context, state, i, cpPartners),
      );
      return SizedBox(
        width: cellW,
        height: cellH,
        child: scale == 1 ? seat : Transform.scale(scale: scale, child: seat),
      );
    }

    Widget positioned(List<(double, double)> points, double height) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < points.length && i < count; i++)
                Positioned(
                  left: points[i].$1 * width - cellW / 2,
                  top: points[i].$2 * height - cellH / 2,
                  child: seatCell(
                    i,
                    scale: room?.isBirthday == true && room!.bossSeat && i == 0
                        ? 1.18
                        : room?.isBirthday == true
                        ? 0.80
                        : 1,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    if (room?.isBirthday == true) {
      return positioned(
        RoomModel.birthdaySeatPoints(bossSeat: room!.bossSeat),
        cellH * 3.6,
      );
    }
    if (count == 5) {
      return positioned(const [
        (0.50, 0.20),
        (0.18, 0.47),
        (0.82, 0.47),
        (0.30, 0.83),
        (0.70, 0.83),
      ], cellH * 2.4);
    }
    if (count == 9) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
        child: SizedBox(
          height: cellH * 3,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [seatCell(0)],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [for (var i = 1; i < 5; i++) seatCell(i)],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [for (var i = 5; i < 9; i++) seatCell(i)],
              ),
            ],
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
      child: SizedBox(
        height: cellH * (count / 5).ceil(),
        child: GridView.builder(
          shrinkWrap: true,
          clipBehavior: Clip.none,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 5,
            mainAxisSpacing: 0,
            crossAxisSpacing: 0,
            childAspectRatio: 0.87,
          ),
          itemCount: count,
          itemBuilder: (_, i) => seatCell(i),
        ),
      ),
    );
  }

  /// Ayome-style Room Mode sheet, opened from Tools inside the
  /// room. Only the room owner or an admin sees it (AppState and
  /// Firestore rules enforce the same). Voice only: no Video type.
  void _roomModeSheet(BuildContext context, AppState state) {
    final room = state.currentRoom;
    if (room == null || !state.canChangeRoomMode) return;
    var mode = room.roomMode;
    var seatCount = room.isBirthday ? 15 : room.seatCount;
    var bossSeat = room.bossSeat;
    var busy = false;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final effectiveCount = RoomModel.normalizeSeatCount(
            seatCount,
            roomMode: mode,
            bossSeat: bossSeat,
          );
          final isCurrent = state.isCurrentRoomMode(
            roomMode: mode,
            micSeatCount: effectiveCount,
            bossSeat: bossSeat,
          );
          final isPending = state.isPendingRoomMode(
            roomMode: mode,
            micSeatCount: effectiveCount,
            bossSeat: bossSeat,
          );

          Widget typeChip(String value, IconData icon, String label) {
            final selected = mode == value;
            return Expanded(
              child: InkWell(
                onTap: busy ? null : () => setSheetState(() => mode = value),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(
                            colors: [Color(0xFFB4001E), Color(0xFF7A0E18)],
                          )
                        : null,
                    color: selected ? null : AppTheme.card2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected ? AppTheme.selection : AppTheme.line,
                      width: selected ? 1.6 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        icon,
                        size: 20,
                        color: selected ? AppTheme.selection : AppTheme.muted,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        label,
                        style: AppTheme.body(
                          15,
                          weight: FontWeight.w800,
                          color: selected ? AppTheme.text : AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          Widget optionCard({
            required bool selected,
            required String label,
            required int dots,
            required VoidCallback onTap,
            bool bossDot = false,
            bool heartPreview = false,
          }) {
            return InkWell(
              onTap: busy ? null : onTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFF4A2A08) : AppTheme.card2,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? AppTheme.selection : AppTheme.line,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 72,
                      child: heartPreview
                          ? LayoutBuilder(
                              builder: (context, constraints) {
                                final points = RoomModel.birthdaySeatPoints(
                                  bossSeat: bossDot,
                                );
                                return Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    for (var i = 0; i < points.length; i++)
                                      Positioned(
                                        left:
                                            points[i].$1 *
                                                constraints.maxWidth -
                                            (bossDot && i == 0 ? 11 : 7),
                                        top:
                                            points[i].$2 * 72 -
                                            (bossDot && i == 0 ? 11 : 7),
                                        child: Container(
                                          width: bossDot && i == 0 ? 22 : 14,
                                          height: bossDot && i == 0 ? 22 : 14,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: selected
                                                ? AppTheme.gold2
                                                : AppTheme.muted.withValues(
                                                    alpha: 0.55,
                                                  ),
                                          ),
                                          child: Icon(
                                            Icons.mic,
                                            size: bossDot && i == 0 ? 13 : 8,
                                            color: AppTheme.darkText,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            )
                          : Center(
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 5,
                                runSpacing: 5,
                                children: [
                                  for (var i = 0; i < dots; i++)
                                    Container(
                                      width: 13,
                                      height: 13,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: selected
                                            ? AppTheme.gold2
                                            : AppTheme.muted.withValues(
                                                alpha: 0.55,
                                              ),
                                      ),
                                      child: const Icon(
                                        Icons.mic,
                                        size: 8,
                                        color: AppTheme.darkText,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: AppTheme.body(
                        13.5,
                        weight: FontWeight.w800,
                        color: selected ? AppTheme.text : AppTheme.muted,
                      ),
                    ),
                    if (selected)
                      const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Icon(
                          Icons.check_circle,
                          size: 16,
                          color: AppTheme.gold2,
                        ),
                      ),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Text('Room Mode', style: AppTheme.display(19))),
                  const SizedBox(height: 18),
                  Text(
                    'Room type',
                    style: AppTheme.body(14, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      typeChip(RoomModel.modeChat, Icons.forum, 'Chat'),
                      const SizedBox(width: 10),
                      typeChip(RoomModel.modeBirthday, Icons.cake, 'Birthday'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Number of Mic',
                    style: AppTheme.body(14, weight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  if (mode == RoomModel.modeChat)
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.35,
                      children: [
                        for (final count in RoomModel.chatSeatCounts)
                          optionCard(
                            selected: seatCount == count,
                            label: '$count Seats',
                            dots: count,
                            onTap: () => setSheetState(() => seatCount = count),
                          ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: optionCard(
                            selected: bossSeat,
                            label: 'Boss Seat',
                            dots: RoomModel.bossSeatCount,
                            bossDot: true,
                            heartPreview: true,
                            onTap: () => setSheetState(() => bossSeat = true),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: optionCard(
                            selected: !bossSeat,
                            label: 'No Boss Seat',
                            dots: RoomModel.birthdaySeatCount,
                            heartPreview: true,
                            onTap: () => setSheetState(() => bossSeat = false),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 14),
                  if (isPending || isCurrent)
                    Center(
                      child: Text(
                        isPending
                            ? 'Applying room mode...'
                            : 'The current room is already in this mode',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w700,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy || isCurrent || isPending
                          ? null
                          : () async {
                              setSheetState(() => busy = true);
                              final appliedMode = mode;
                              final appliedCount = effectiveCount;
                              final appliedBoss = bossSeat;
                              Navigator.of(sheetContext).pop();
                              AppPopup.show(
                                context,
                                'Applying room mode...',
                                duration: const Duration(seconds: 3),
                              );
                              final error = await state.changeRoomMode(
                                roomMode: appliedMode,
                                micSeatCount: appliedCount,
                                bossSeat: appliedBoss,
                              );
                              AppPopup.dismissCurrent();
                              AppPopup.show(
                                context,
                                error ??
                                    (appliedMode == RoomModel.modeBirthday
                                        ? 'Birthday mode applied • '
                                              '$appliedCount voice seats'
                                        : 'Chat mode applied • '
                                              '$appliedCount mic seats'),
                              );
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.gold2,
                        foregroundColor: AppTheme.darkText,
                        disabledBackgroundColor: AppTheme.muted.withValues(
                          alpha: 0.35,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        busy || isPending ? 'Applying...' : 'Confirm',
                        style: AppTheme.body(
                          16,
                          weight: FontWeight.w900,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _seat(
    BuildContext context,
    AppState state,
    int i, [
    Map<String, String> cpPartners = const {},
  ]) {
    final user = i < state.seats.length ? state.seats[i] : null;
    final locked = i < state.seatLocked.length && state.seatLocked[i];
    final member = user == null
        ? null
        : state.roomMembers.where((m) => m.uid == user.uid).firstOrNull;
    final broadcastSpeaking =
        member?.isSpeakingBroadcastAt(DateTime.now()) ?? false;
    final speaking =
        user != null &&
        !user.muted &&
        (state.speakingUids.contains(user.uid) || broadcastSpeaking);
    final isHostSeat =
        user != null &&
        state.currentRoom != null &&
        user.uid.isNotEmpty &&
        user.uid == state.currentRoom!.hostUid;
    final showWave =
        user != null && user.equippedMicWaveId.isNotEmpty && speaking;
    // VIP/SVIP mic wave is functional on the seat, not only a
    // preview on the VIP screen: while seated, unmuted and really
    // speaking, the tier wave moves behind the DP/frame. An
    // equipped store mic wave still wins, so waves never stack.
    final showTierWave =
        user != null &&
        speaking &&
        !showWave &&
        (SvipDecor.isValid(user.svipTier) || VipStyle.of(user.vipTier) != null);
    final speakingLevel = user == null
        ? 0.0
        : (state.speakingLevels[user.uid] ?? 0) > (member?.speakingLevel ?? 0)
        ? (state.speakingLevels[user.uid] ?? 0)
        : (member?.speakingLevel ?? 0);
    // Running gift total for this seat in this room session:
    // gift box + total (600 + 1000 = 1.6k) stays under the seat
    // until this user leaves the room. No ID number, no tag and
    // no "Sending" word under a seat.
    final seatGiftTotal = user == null
        ? 0
        : state.seatGiftTotalFor(user.uid, user.name);
    final showSending = seatGiftTotal > 0;
    final screenW = MediaQuery.sizeOf(context).width;
    final cellW = (screenW - 12) / 5;
    // Frame box uses the full cell width: shrinking it by 2 and
    // capping at 68 made the frame art and the DP hole inside it
    // smaller than the empty seat circles next to it.
    // Ayome seat circle is 12.2% of screen width (90/739px in
    // the screenshot), leaving a 7.2%-of-width gap between
    // neighbouring circles. The old 62px circle on a 74px pitch
    // left only a 12px gap and rows 120px apart.
    final circleD = (screenW * 0.122).clamp(36.0, 54.0);
    final seatBoxW = circleD + 6;
    // Tall enough for the premium-big frame (below) so its
    // banner sits above the name row instead of covering it.
    // Compact Ayome row pitch: seat circle + name inside the cell,
    // with clear space between rows. While the gift total shows
    // under the name the seat box gives up its height so the badge
    // fits inside the cell instead of overflowing it.
    final seatBoxH = circleD + 2 - (showSending ? 14.0 : 0.0);
    // Client confirm (22 Dec): whichever frame is selected in
    // the store shows on the mic seat, VIP/SVIP included. Seat
    // crop keeps DP full-circle and frame inside the cell.
    // CP frame/heart on a mic seat only when BOTH CP partners
    // are seated together (Haroon confirmed this behaviour);
    // a CP user alone never gets the CP frame forced on.
    final cpPartnerUid = user == null ? null : cpPartners[user.uid];
    final cpTogether =
        user != null &&
        cpPartnerUid != null &&
        state.seats.any((seat) => seat?.uid == cpPartnerUid);
    final hasFrame =
        user != null &&
        (cpTogether ||
            user.equippedFrameId.isNotEmpty ||
            user.equippedSeatFrameId.isNotEmpty ||
            user.svipTier >= 1 ||
            user.vipTier >= 1);
    Widget avatarCore;
    if (locked || user == null) {
      // Photo seat: golden hexagonal mic seat with a crown on top;
      // locked seat shows a golden lock instead of the mic.
      avatarCore = _RoyalHexSeat(
        locked: locked,
        birthday: state.currentRoom?.isBirthday ?? false,
        width: seatBoxW + 4,
        height: seatBoxH + 8,
      );
    } else {
      // One frame at a time on a seat: the frame actually
      // equipped on the ID first (Store/official frame, then a
      // seat frame), CP matching frame only when nothing is
      // equipped AND both CP partners are seated together,
      // else SVIP/VIP tier -- all in seat-crop mode. When an
      // equipped frame wins, a small CP heart badge on the seat
      // still shows the couple together (below).
      final effectiveFrameId = AvatarWidget.resolveFrameId(
        equippedFrameId: user.equippedFrameId,
        equippedSeatFrameId: user.equippedSeatFrameId,
        cpTogether: cpTogether,
      );
      avatarCore = AvatarWidget(
        user: user,
        frameId: effectiveFrameId,
        // DP fills the whole mic circle; the equipped seat
        // frame ring sits on the mic border with wings outside.
        // The old 1.18x made the frame far too big on the seat.
        size: circleD,
        framed: true,
        seatMode: true,
        speaking: speaking,
        muted: user.muted,
        level: speakingLevel,
      );
      if (!speaking &&
          !cpTogether &&
          effectiveFrameId.isEmpty &&
          user.svipTier < 1 &&
          user.vipTier < 1) {
        // Ayome golden seat ring only when no frame at all.
        avatarCore = Container(
          width: seatBoxW - 4,
          height: seatBoxW - 4,
          padding: const EdgeInsets.all(2.5),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFFC107), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFC107).withValues(alpha: 0.45),
                blurRadius: 12,
              ),
            ],
          ),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFFFFE082).withValues(alpha: 0.9),
                width: 1.4,
              ),
            ),
            child: avatarCore,
          ),
        );
      }
    }
    // Emoji overlay inside the same container as the circular
    // DP: the Stack is sized by avatarCore alone (the emoji is
    // Positioned, so it never moves/resizes the seat, name or
    // neighbours), Alignment.center puts it exactly on the DP
    // centre for every seat/screen size, and as the last child
    // it draws above the DP and its frame. The key carries the
    // tap timestamp, so a new tap replaces the old emoji and
    // restarts its 3 seconds.
    if (user != null &&
        EmojiReactions.activeEmoji(
          emoji: user.reactionEmoji,
          at: user.reactionAt,
        ).isNotEmpty) {
      avatarCore = Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          avatarCore,
          Positioned.fill(
            child: Center(
              child: _ReactionBubble(
                key: ValueKey(
                  '${user.uid}_${user.reactionEmoji}_'
                  '${user.reactionAt?.millisecondsSinceEpoch}',
                ),
                emoji: user.reactionEmoji,
                at: user.reactionAt!,
                size: circleD,
              ),
            ),
          ),
        ],
      );
    }
    final framedSeat = hasFrame;
    Widget decorated = SizedBox(
      width: seatBoxW,
      height: seatBoxH,
      child: Center(
        child: framedSeat
            // The premium frame is wider than the seat cell;
            // without the OverflowBox the cell constraints
            // squeezed/clipped the wings and banner. No inward
            // shift on edge seats: the 1.46x seat window already
            // clears the screen edge, and the old 7px shift
            // pushed seat 11 into seat 12 (1px gap, frames
            // overlapped when both wore VIP frames).
            ? OverflowBox(
                maxWidth: seatBoxW * 2.25,
                maxHeight: seatBoxH + 76,
                child: avatarCore,
              )
            : avatarCore,
      ),
    );
    // Mic wave rings replace the generic speaking ring — not both.
    // A framed seat gets NO extra glow layers: host glow + a
    // seat-wide speaking ring + the frame's own glow stacked into
    // a solid golden disc that swallowed the frame wings/banner
    // and left the DP looking offset inside a plain ring. The
    // frame art itself is the seat decoration; speaking still
    // shows on the mic badge and the equipped mic wave.
    if (isHostSeat && !hasFrame) {
      decorated = _HostGlow(child: decorated);
    }
    if (speaking && !showWave && !showTierWave) {
      decorated = _SpeakingRing(
        level: speakingLevel,
        // Framed seat: ring hugs the DP hole, never the whole
        // seat, so it cannot cover the frame wings/banner.
        size: hasFrame ? circleD * 1.52 : seatBoxW,
        child: decorated,
      );
    }
    return Builder(
      builder: (seatContext) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showInput
            ? _closeInput()
            : user == null
            ? _emptySeatPopup(seatContext, state, i)
            : _seatSheet(context, state, i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (showTierWave)
                  Positioned.fill(
                    child: OverflowBox(
                      maxWidth: circleD * 1.7,
                      maxHeight: circleD * 1.7,
                      child: TierMicWaveEffect(
                        vipTier: user.vipTier,
                        svipTier: user.svipTier,
                        speaking: speaking,
                        muted: user.muted,
                        level: speakingLevel,
                        size: circleD,
                      ),
                    ),
                  ),
                decorated,
                // Equipped mic wave runs ABOVE the frame (it was
                // hidden behind the frame art) with expanding rings
                // plus equalizer bars, so speaking is clearly seen.
                if (showWave) ...[
                  Positioned(
                    left: -7,
                    right: -7,
                    top: -7,
                    bottom: -7,
                    child: IgnorePointer(
                      child: MicWaveRings(
                        micWaveId: user.equippedMicWaveId,
                        speaking: speaking,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: -3,
                    child: IgnorePointer(
                      child: MicWaveDecoration(
                        micWaveId: user.equippedMicWaveId,
                        speaking: speaking,
                        width: 46,
                        height: 15,
                      ),
                    ),
                  ),
                ],
                // CP heart nishan: both partners seated together
                // but an equipped frame is showing, so the CP
                // identity still reads on the seat. When the CP
                // matching frame itself is on, its own heart art
                // already shows and no badge is stacked.
                if (user != null &&
                    AvatarWidget.showCpHeart(
                      equippedFrameId: user.equippedFrameId,
                      equippedSeatFrameId: user.equippedSeatFrameId,
                      cpTogether: cpTogether,
                    ))
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 19,
                      height: 19,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF5E8A), Color(0xFFD81B60)],
                        ),
                        border: Border.all(
                          color: const Color(0xFFFFD66B),
                          width: 1.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFFF5E8A,
                            ).withValues(alpha: 0.55),
                            blurRadius: 7,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.favorite,
                        size: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
                if (user != null)
                  Positioned(
                    left: 2,
                    bottom: 0,
                    child: Container(
                      width: 19,
                      height: 19,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: user.muted
                            ? Colors.white
                            : const Color(0xFF00BFA5),
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                      child: Icon(
                        user.muted ? Icons.mic_off : Icons.mic,
                        size: 11,
                        color: user.muted
                            ? const Color(0xFFE53935)
                            : Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            if (user == null)
              Text(
                'No.${i + 1}',
                maxLines: 1,
                style: AppTheme.body(
                  12.5,
                  weight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              )
            else
              SizedBox(
                width: cellW + 10,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF38BDF8), Color(0xFF2563EB)],
                          ),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: _liveSenderLevelText(
                          state,
                          uid: user.uid,
                          style: AppTheme.body(
                            8.5,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        user.name,
                        maxLines: 1,
                        softWrap: false,
                        textAlign: TextAlign.center,
                        textScaler: TextScaler.noScaling,
                        style:
                            AppTheme.body(
                              11.5,
                              weight: FontWeight.w700,
                              color: Colors.white,
                            ).copyWith(
                              shadows: const [
                                Shadow(
                                  color: Color(0x99000000),
                                  offset: Offset(0, 1),
                                  blurRadius: 3,
                                ),
                              ],
                            ),
                      ),
                      // No VIP/SVIP badge by the seat name: the
                      // frame banner already reads VIP 8 / SVIP 5,
                      // showing it again looked duplicated.
                      if (isHostSeat) ...[
                        const SizedBox(width: 1),
                        const Icon(
                          Icons.workspace_premium,
                          size: 11,
                          color: Color(0xFFFFC107),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            // No tag under a mic seat: name and gift total only. Tags
            // show on the profile (and in chat), not under the seat.
            if (user != null && showSending)
              _GiftSeatBadge(
                key: ValueKey('giftseat_${user.uid}_$seatGiftTotal'),
                totalCoins: seatGiftTotal,
                maxWidth: cellW + 24,
              ),
          ],
        ),
      ),
    );
  }

  void _send(AppState state) {
    if (_chatCtrl.text.trim().isEmpty) return;
    state.sendRoomChat(_chatCtrl.text, replyTo: _replyTo);
    _chatCtrl.clear();
    _closeInput();
  }

  Future<void> _sendRoomImage(AppState state) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        imageQuality: 82,
      );
      if (picked == null || !mounted) return;
      final url = await CloudinaryService().uploadImage(
        picked,
        'zomeo/room-chat/${state.authUid ?? ''}',
      );
      state.sendRoomChatImage(url);
      _closeInput();
    } catch (error) {
      if (!mounted) return;
      AppPopup.show(context, friendlyErrorText('Image could not send', error));
    }
  }

  /// Chat gift line with the real gift artwork inline: the word
  /// "sent", then the gift itself (Lion shows the Lion, a rose
  /// shows the rose, a heart shows the heart), then its name,
  /// quantity, recipient and coins in text.
  /// Gift art source for a gift line: live gift list first
  /// (custom gifts included), then the media snapshot saved
  /// with the line (history after hide/delete), then catalog.
  GiftModel? _giftForMessage(AppState state, ChatMessage m, String giftName) {
    final live = state.gifts
        .where(
          (g) =>
              (m.giftId.isNotEmpty && g.id == m.giftId) ||
              g.name.toLowerCase() == giftName.toLowerCase(),
        )
        .firstOrNull;
    if (live != null) return live;
    if (m.giftMediaUrl.isNotEmpty) {
      return GiftModel(
        id: m.giftId,
        name: giftName,
        icon: 'gift',
        price: 0,
        category: 'New',
        mediaUrl: m.giftMediaUrl,
        mediaType: m.giftMediaType,
        animation: m.giftAnimation,
        isCustom: true,
      );
    }
    return EconomyCatalog.gifts
        .where((g) => g.name.toLowerCase() == giftName.toLowerCase())
        .firstOrNull;
  }

  Widget _giftChatLine(ChatMessage m) {
    final match = RegExp(
      r'^sent (.+) x(\d+) to (.+) \((\d+) coins\)(?: rebate (\d+))?$',
    ).firstMatch(m.text.trim());
    final giftName = m.giftName.isNotEmpty
        ? m.giftName
        : (match?.group(1) ?? 'Gift');
    final qty = m.giftQuantity > 0
        ? m.giftQuantity
        : (int.tryParse(match?.group(2) ?? '') ?? 1);
    final recipient = m.recipientName.isNotEmpty
        ? m.recipientName
        : (match?.group(3) ?? '');
    final coins = match?.group(4) ?? '';
    final rebate = match?.group(5);
    final item = _giftForMessage(context.read<AppState>(), m, giftName);
    final tail = StringBuffer();
    if (recipient.isNotEmpty) tail.write(' to $recipient');
    if (coins.isNotEmpty) tail.write(' ($coins coins)');
    if (rebate != null) tail.write(' rebate $rebate');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text('sent', style: AppTheme.body(13.5, color: Colors.white)),
        const SizedBox(width: 5),
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              colors: [Color(0x66FFE082), Color(0x1AFF8F00)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFFD54F), width: 1.2),
          ),
          child: item == null
              ? const Icon(
                  Icons.card_giftcard,
                  size: 24,
                  color: Color(0xFFFFD54F),
                )
              : GiftArt(gift: item, size: 34),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text.rich(
            TextSpan(
              style: AppTheme.body(13.5, color: Colors.white),
              children: [
                TextSpan(
                  text: qty > 1 ? '$giftName x$qty' : '$giftName x1',
                  style: AppTheme.body(
                    13.5,
                    weight: FontWeight.w900,
                    color: const Color(0xFFFFE082),
                  ),
                ),
                TextSpan(text: tail.toString()),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _giftBannerRow(ChatMessage gift) {
    final match = RegExp(
      r'^sent (.+) x(\d+) to (.+) \((\d+) coins\)(?: rebate (\d+))?$',
    ).firstMatch(gift.text.trim());
    final giftName = match?.group(1) ?? 'Gift';
    final qty = match?.group(2) ?? '1';
    final receiver = match?.group(3) ?? '';
    final giftItem = _giftForMessage(
      context.read<AppState>(),
      gift,
      giftName,
    );
    return Row(
      children: [
        const Icon(Icons.workspace_premium, size: 20, color: Color(0xFFFFD54F)),
        const SizedBox(width: 2),
        const Text(
          'WIN',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            color: Color(0xFFD32F2F),
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFFFD54F), width: 1.6),
            gradient: LinearGradient(
              colors:
                  AppTheme.roomGradients[gift.sender.hashCode.abs() %
                      AppTheme.roomGradients.length],
            ),
            image: CloudinaryService.isValidAvatarUrl(gift.avatarUrl)
                ? DecorationImage(
                    image: NetworkImage(gift.avatarUrl),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
          child: CloudinaryService.isValidAvatarUrl(gift.avatarUrl)
              ? null
              : Text(
                  gift.sender.isEmpty
                      ? '?'
                      : gift.sender.characters.first.toUpperCase(),
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                gift.sender,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w800,
                  color: const Color(0xFFFFE082),
                ),
              ),
              Text(
                match?.group(5) == null
                    ? receiver
                    : '$receiver • Rebate 80% +${match!.group(5)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(
                  12,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Got',
              style: AppTheme.body(
                12,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CoinIcon(size: 18),
                Text(
                  '${match?.group(4) ?? ''} x$qty',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w900,
                    color: const Color(0xFFFFD54F),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(width: 8),
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFE082), Color(0xFFFF8F00)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFFFF3C4), width: 1.4),
          ),
          child: giftItem == null
              ? const Icon(
                  Icons.card_giftcard,
                  size: 24,
                  color: Color(0xFF6D3B00),
                )
              : GiftArt(gift: giftItem, size: 38),
        ),
        const SizedBox(width: 2),
        const Icon(
          Icons.local_fire_department,
          size: 20,
          color: Color(0xFFFFD54F),
        ),
      ],
    );
  }

  Widget _inlineChatPanel(
    AppState state,
    List<ChatMessage> chat,
    String broadcastText,
  ) {
    if (_lastChatCount >= 0 && chat.length > _lastChatCount) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollCtrl.hasClients) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }
    _lastChatCount = chat.length;
    return Container(
      margin: const EdgeInsets.fromLTRB(6, 2, 6, 4),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            child: Row(
              children: [
                _chatTabBtn('All'),
                const SizedBox(width: 20),
                _chatTabBtn('Chat'),
              ],
            ),
          ),
          Expanded(child: _chatList(state, chat, broadcastText)),
        ],
      ),
    );
  }

  Widget _chatInputBar(AppState state) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: MediaQuery.viewInsetsOf(context).bottom,
      child: Container(
        color: AppTheme.card,
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_replyTo != null) _replyQuoteBar(),
            Row(
              children: [
                IconButton(
                  tooltip: 'Send image',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 28,
                    color: Color(0xFFFF8F00),
                  ),
                  onPressed: () => _sendRoomImage(state),
                ),
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.card2,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: TextField(
                      controller: _chatCtrl,
                      focusNode: _inputFocus,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: _replyTo == null
                            ? 'Say hi~'
                            : 'Write a reply~',
                        hintStyle: AppTheme.body(15, color: AppTheme.muted),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(state),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: AppTheme.card2,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _send(state),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(Icons.send, size: 20, color: AppTheme.gold2),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _replyQuoteBar() {
    final reply = _replyTo!;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 7, 4, 7),
      decoration: BoxDecoration(
        color: AppTheme.card2,
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          left: BorderSide(color: Color(0xFFFF8F00), width: 3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.reply, size: 17, color: Color(0xFFFF8F00)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Replying to ${reply.sender}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    12,
                    weight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                Text(
                  reply.imageUrl.isNotEmpty ? 'Photo' : reply.text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Cancel reply',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() => _replyTo = null),
          ),
        ],
      ),
    );
  }

  Widget _chatList(
    AppState state,
    List<ChatMessage> chat,
    String broadcastText, {
    bool overlay = false,
  }) {
    return ListView.builder(
      controller: overlay ? null : _scrollCtrl,
      padding: EdgeInsets.fromLTRB(
        16,
        6,
        16,
        _showInput ? MediaQuery.viewInsetsOf(context).bottom + 70 : 6,
      ),
      itemCount: chat.length + 2,
      itemBuilder: (_, i) {
        if (i == 0) return _welcomeCard(broadcastText);
        if (i == 1) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () {
                  state.sendRoomChat('Welcome everyone!');
                  _closeInput();
                },
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFB4001E), Color(0xFF5C0E18)],
                    ),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: const Color(0xFFFFC107),
                      width: 1.4,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.campaign,
                        size: 16,
                        color: Color(0xFFFFD54F),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Welcome everyone!',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            13,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final m = chat[i - 2];
        if (m.isSystem || m.isEntrance) return _systemLine(m);
        return _chatCard(state, m);
      },
    );
  }

  Widget _welcomeCard(String broadcastText) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.86,
        ),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF8E1220), Color(0xFF4A060D)],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: const Color(0xFFFFC107), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF8F00).withValues(alpha: 0.30),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          broadcastText,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(13, color: Colors.white),
        ),
      ),
    );
  }

  String _systemSuffix(ChatMessage m) {
    if (m.isEntrance && m.equippedVehicleId.isNotEmpty) {
      final vehicle = EconomyCatalog.storeItemById(m.equippedVehicleId);
      if (vehicle != null) {
        return 'entered the room driving ${vehicle.name}';
      }
    }
    final suffix = m.text.startsWith(m.sender)
        ? m.text.substring(m.sender.length).trimLeft()
        : m.text;
    if (m.isEntrance && suffix.toLowerCase().startsWith('entered')) {
      return suffix.replaceFirst(
        RegExp('entered', caseSensitive: false),
        'enter',
      );
    }
    return suffix;
  }

  Widget _systemLine(ChatMessage m) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFD92323), Color(0xFF7A0E18)],
              ),
              shape: BoxShape.circle,
            ),
            child: Icon(
              m.isEntrance && m.equippedVehicleId.isNotEmpty
                  ? Icons.directions_car
                  : Icons.campaign,
              size: 13,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: RichText(
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              text: TextSpan(
                style: AppTheme.body(13, color: Colors.white),
                children: [
                  TextSpan(
                    text: '${m.sender} ',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w800,
                      color: const Color(0xFFFFD54F),
                    ),
                  ),
                  TextSpan(text: _systemSuffix(m)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _inboxSheet(BuildContext context, AppState state) {
    final profile = state.myProfile;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Message', style: AppTheme.display(20)),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    'Z',
                    style: AppTheme.display(
                      20,
                    ).copyWith(color: AppTheme.darkText),
                  ),
                ),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Mini Voice Party Team',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(15, weight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldGradient,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Official',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  state.unreadNotifications > 0
                      ? '${state.unreadNotifications} unread notifications'
                      : 'Notifications and account updates',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  );
                },
              ),
              if (profile == null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Sign in to see private chats.',
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                )
              else
                StreamBuilder<List<PrivateChat>>(
                  stream: state.phase2Service.privateChatsStream(profile.uid),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'Chats could not load.',
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      );
                    }
                    if (!snapshot.hasData) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppTheme.gold,
                          ),
                        ),
                      );
                    }
                    final chats = snapshot.data!
                        .where(
                          (chat) => !state.blockedUids.contains(chat.otherUid),
                        )
                        .take(5)
                        .toList();
                    if (chats.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No private chats yet.',
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      );
                    }
                    return Column(
                      children: chats.map((chat) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor: AppTheme.champagne,
                            child: Text(
                              chat.otherName.isEmpty
                                  ? 'Z'
                                  : chat.otherName
                                        .substring(0, 1)
                                        .toUpperCase(),
                              style: AppTheme.display(
                                18,
                              ).copyWith(color: AppTheme.darkGold),
                            ),
                          ),
                          title: Text(
                            chat.otherName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(15, weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            chat.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(12, color: AppTheme.muted),
                          ),
                          trailing: chat.unreadCount > 0
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.err,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${chat.unreadCount}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              : null,
                          onTap: () {
                            Navigator.of(context).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ChatScreen(
                                  profile: UserProfile(
                                    uid: chat.otherUid,
                                    email: '',
                                    nickname: chat.otherName,
                                    gender: '',
                                    country: 'PK',
                                    level: 1,
                                    bio: '',
                                    isAnonymous: false,
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }).toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _toolsSheet(BuildContext context, AppState state) {
    // Exact supplied 3D preview: Games / Room / Settings, four
    // large icons per section on deep red with a gold border.
    final sections = <(String, List<(String, String)>)>[
      (
        'Games',
        [
          ('assets/icons/tools-lucky_bag.webp', 'Lucky bag'),
          ('assets/icons/tools-777.webp', '777'),
          ('assets/icons/tools-dice.webp', 'Dice'),
          ('assets/icons/tools-mora.webp', 'Mora'),
        ],
      ),
      (
        'Room',
        [
          ('assets/icons/tools-gift_record.webp', 'Gift record'),
          ('assets/icons/tools-host_data.webp', 'Host data'),
          ('assets/icons/tools-share_room.webp', 'Share room'),
          if (state.canClearRoomChat)
            ('assets/icons/tools-clear_chat.webp', 'Clear chat'),
        ],
      ),
      (
        'Settings',
        [
          ('assets/icons/tools-mute.webp', 'Mute'),
          ('assets/icons/tools-play_music.webp', 'Play music'),
          ('assets/icons/tools-gift_effect.webp', 'Gift effect'),
          ('assets/icons/tools-entry_effect.webp', 'Entry effect'),
        ],
      ),
    ];
    bool toolOn(String label) => switch (label) {
      'Mute' => state.micIndex >= 0 && state.muted,
      'Gift effect' => state.giftEffectOn,
      'Entry effect' => state.entryEffectOn,
      _ => false,
    };
    bool hasToggle(String label) =>
        label == 'Mute' || label == 'Gift effect' || label == 'Entry effect';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF8E0E1E), Color(0xFF4A0208)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFFE8B84B), width: 1.6),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8B84B),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                for (final (title, tools) in sections) ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Expanded(
                        child: Divider(color: Color(0xFFB98A2E), thickness: 1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        child: Text(
                          title,
                          style: AppTheme.display(
                            19,
                          ).copyWith(color: const Color(0xFFFFD54F)),
                        ),
                      ),
                      const Expanded(
                        child: Divider(color: Color(0xFFB98A2E), thickness: 1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (asset, label) in tools)
                        Expanded(
                          child: InkWell(
                            onTap: () => _toolAction(context, state, label),
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              children: [
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      colors: [
                                        Color(0x66FF8A3D),
                                        Color(0x00FF8A3D),
                                      ],
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(7),
                                    child: Image.asset(
                                      asset,
                                      fit: BoxFit.contain,
                                      filterQuality: FilterQuality.high,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    12.5,
                                    weight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (hasToggle(label)) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    width: 34,
                                    height: 19,
                                    padding: const EdgeInsets.all(2.5),
                                    alignment: toolOn(label)
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    decoration: BoxDecoration(
                                      color: toolOn(label)
                                          ? const Color(0xFFFFD54F)
                                          : const Color(0xFF8A7A7E),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        color: toolOn(label)
                                            ? const Color(0xFF4A0208)
                                            : Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      // Keep the Room row aligned when Clear chat is
                      // host-only and hidden for regular members.
                      if (tools.length < 4)
                        for (var i = tools.length; i < 4; i++)
                          const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                  if (title == 'Room' && state.canChangeRoomMode) ...[
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () => _toolAction(context, state, 'Room Mode'),
                      icon: const Icon(
                        Icons.event_seat,
                        size: 18,
                        color: Color(0xFFFFD54F),
                      ),
                      label: const Text(
                        'Room Mode',
                        style: TextStyle(color: Color(0xFFFFD54F)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE8B84B)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Host-and-above only (the option is hidden for everyone else and
  /// rules enforce it). Clears the chat on every member's screen.
  Future<void> _confirmClearChat(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear room chat?'),
        content: const Text(
          'All messages in this room chat will be cleared for everyone '
          'in the room. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear chat'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final cleared = await state.clearRoomChat();
    if (!context.mounted) return;
    AppPopup.show(
      context,
      cleared
          ? 'Chat cleared for everyone in the room'
          : 'Only the host or a moderator can clear the chat',
    );
  }

  void _toolAction(BuildContext context, AppState state, String label) {
    Navigator.of(context).pop();
    switch (label) {
      case 'Lucky bag':
        final claimed = state.claimLuckyBag();
        AppPopup.show(
          context,
          claimed
              ? 'Lucky Bag opened'
              : 'Lucky Bag already opened in this room',
        );
      case 'Host data':
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const HostCenterScreen()));
      case 'Share room':
        if (state.currentRoom != null)
          _shareRoom(context, state.currentRoom!.id);
      case 'Clear chat':
        _confirmClearChat(context, state);
      case 'Room Mode':
        _roomModeSheet(context, state);
      case 'Mute':
        if (state.micIndex < 0) {
          AppPopup.show(context, 'Take a mic seat first, then mute works.');
        } else {
          state.toggleMic();
          AppPopup.show(context, state.muted ? 'Muted' : 'Unmuted');
        }
      case 'Play music':
        _playMusicSheet(context, state);
      case 'Speaker':
        state.toggleSpeaker();
        AppPopup.show(
          context,
          state.voiceSpeakerOn ? 'Speaker on' : 'Earpiece on',
        );
      case 'Gift record':
        _giftRecordSheet(context, state);
      case '777':
      case 'Dice':
      case 'Mora':
        _miniGameSheet(context, state, label);
      case 'Gift effect':
        state.setToggle('giftEffect', !state.giftEffectOn);
        AppPopup.show(
          context,
          state.giftEffectOn ? 'Gift effects on' : 'Gift effects off',
        );
      case 'Entry effect':
        state.setToggle('entryEffect', !state.entryEffectOn);
        AppPopup.show(
          context,
          state.entryEffectOn ? 'Entry effects on' : 'Entry effects off',
        );
    }
  }

  void _playMusicSheet(BuildContext context, AppState state) {
    showRoomMusicSheet(context);
  }

  Future<void> _shareRoom(BuildContext context, String roomId) async {
    await Clipboard.setData(ClipboardData(text: 'https://zomeo.app/r/$roomId'));
    if (!context.mounted) return;
    AppPopup.show(context, 'Room link copied');
  }

  void _giftRecordSheet(BuildContext context, AppState state) {
    final gifts = state.transactions
        .where((t) => t.label.startsWith('Gift:'))
        .toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gift record', style: AppTheme.display(20)),
              const SizedBox(height: 12),
              if (gifts.isEmpty)
                Text(
                  'No gifts sent yet. Gifts you send will appear here.',
                  style: AppTheme.body(14, color: AppTheme.muted),
                )
              else
                for (final gift in gifts.take(8))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      backgroundColor: AppTheme.champagne,
                      child: Icon(
                        Icons.card_giftcard,
                        color: AppTheme.darkGold,
                      ),
                    ),
                    title: Text(
                      gift.label,
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      gift.date,
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                    trailing: Text(
                      '${gift.amount} coins',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: AppTheme.err,
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  void _miniGameSheet(BuildContext context, AppState state, String label) {
    final random = Random();
    var result = label == 'Mora'
        ? 'Choose Rock, Paper or Scissors.'
        : 'Tap play to start.';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          void play([String? choice]) {
            setSheetState(() {
              if (label == '777') {
                final digits = List.generate(3, (_) => random.nextInt(10));
                final won = digits[0] == digits[1] && digits[1] == digits[2];
                result = '${digits.join('  ')}${won ? '  •  Jackpot!' : ''}';
              } else if (label == 'Dice') {
                final roll = random.nextInt(6) + 1;
                result =
                    'You rolled $roll${roll == 6 ? '  •  Lucky six!' : ''}';
              } else {
                const options = ['Rock', 'Paper', 'Scissors'];
                final opponent = options[random.nextInt(options.length)];
                final wins =
                    (choice == 'Rock' && opponent == 'Scissors') ||
                    (choice == 'Paper' && opponent == 'Rock') ||
                    (choice == 'Scissors' && opponent == 'Paper');
                result =
                    'You: $choice  •  Opponent: $opponent  •  ${choice == opponent
                        ? 'Draw'
                        : wins
                        ? 'You win!'
                        : 'You lose'}';
              }
            });
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    label == '777'
                        ? Icons.casino
                        : label == 'Dice'
                        ? Icons.grid_4x4
                        : Icons.front_hand,
                    size: 48,
                    color: AppTheme.gold,
                  ),
                  const SizedBox(height: 10),
                  Text(label, style: AppTheme.display(22)),
                  const SizedBox(height: 8),
                  Text(
                    result,
                    textAlign: TextAlign.center,
                    style: AppTheme.body(15, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 18),
                  if (label == 'Mora')
                    Row(
                      children: [
                        for (final choice in ['Rock', 'Paper', 'Scissors']) ...[
                          Expanded(
                            child: GoldButton(
                              label: choice,
                              small: true,
                              ghost: true,
                              onPressed: () => play(choice),
                            ),
                          ),
                          if (choice != 'Scissors') const SizedBox(width: 8),
                        ],
                      ],
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: GoldButton(
                        label: label == '777' ? 'Spin' : 'Roll dice',
                        onPressed: play,
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _contributorsSheet(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Top contributors', style: AppTheme.display(18)),
              const SizedBox(height: 4),
              Text(
                'Gift points in this room session.',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 10),
              if (state.topContributors.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(18),
                  child: Center(child: Text('No gifts yet in this room')),
                )
              else
                ...state.topContributors.asMap().entries.map((entry) {
                  final member = state.roomMembers
                      .where((item) => item.uid == entry.value.key)
                      .firstOrNull;
                  final user = member == null
                      ? state.me
                      : AppUser(
                          id: int.tryParse(member.zomeoId) ?? 0,
                          uid: member.uid,
                          name: member.nickname,
                          level: member.level,
                          country: member.country,
                          bio: '',
                          avatarUrl: member.avatarUrl,
                          avatarPreset: member.avatarPreset,
                          equippedFrameId: member.equippedFrameId,
                          equippedSeatFrameId: member.equippedSeatFrameId,
                          vipTier: member.vipTier,
                          svipTier: member.svipTier,
                          goldenId: member.goldenId,
                          zomeoId: member.zomeoId,
                          tags: member.tags,
                        );
                  return ListTile(
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '#${entry.key + 1}',
                            style: AppTheme.body(
                              13,
                              weight: FontWeight.w800,
                              color: AppTheme.darkGold,
                            ),
                          ),
                        ),
                        LiveProfileAvatar(
                          uid: user.uid,
                          fallback: user,
                          size: 38,
                          framed: true,
                        ),
                      ],
                    ),
                    title: Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    trailing: Text(
                      state.formatNumber(entry.value.value),
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: AppTheme.darkGold,
                      ),
                    ),
                  );
                }),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _pkSheet(BuildContext context, AppState state) {
    final room = state.currentRoom;
    if (room == null) return;
    final isHost = room.isReal && room.hostUid == state.authUid;
    final seated = state.roomMembers
        .where((member) => member.seatIndex >= 0)
        .toList();
    final selected = <String>{};
    var durationSeconds = 180;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final chosen = seated
              .where((member) => selected.contains(member.uid))
              .toList();
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PK Battle', style: AppTheme.display(18)),
                  const SizedBox(height: 6),
                  Text(
                    state.pkActive
                        ? 'PK is live: ${state.pkAName} ${state.pkScoreA} vs ${state.pkScoreB} ${state.pkBName}. Gift coins to a PK user add to their score.'
                        : !isHost
                        ? 'Only the host can start a PK battle between two seated users.'
                        : seated.length < 2
                        ? 'PK needs two seated users. Invite listeners to seats first.'
                        : 'Pick two seated users. Gift coins sent to each during PK count as their score.',
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 14),
                  if (isHost && !state.pkActive) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: seated.map((member) {
                        final isSelected = selected.contains(member.uid);
                        return ChoiceChip(
                          label: Text(
                            '${member.nickname} (seat ${member.seatIndex + 1})',
                          ),
                          selected: isSelected,
                          onSelected: (_) {
                            setSheetState(() {
                              if (isSelected) {
                                selected.remove(member.uid);
                              } else if (selected.length < 2) {
                                selected.add(member.uid);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      children: [60, 180, 300].map((seconds) {
                        return ChoiceChip(
                          label: Text('${seconds ~/ 60} min'),
                          selected: durationSeconds == seconds,
                          onSelected: (_) {
                            setSheetState(() => durationSeconds = seconds);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: chosen.length == 2
                            ? () async {
                                final ok = await state.startPk(
                                  chosen[0],
                                  chosen[1],
                                  durationSeconds: durationSeconds,
                                );
                                if (sheetContext.mounted) {
                                  Navigator.of(sheetContext).pop();
                                }
                                if (context.mounted) {
                                  AppPopup.show(
                                    context,
                                    ok
                                        ? 'PK started'
                                        : state.backendError ??
                                              'PK could not start',
                                  );
                                }
                              }
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.pink,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          chosen.length == 2
                              ? 'Start PK'
                              : 'Pick two seated users',
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (isHost && state.pkActive)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          await state.endPk();
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.pink,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('End PK now'),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _emptySeatPopup(BuildContext seatContext, AppState state, int i) {
    final renderBox = seatContext.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) {
      _seatSheet(seatContext, state, i);
      return;
    }
    final seatTopLeft = renderBox.localToGlobal(Offset.zero);
    final seatRect = seatTopLeft & renderBox.size;
    final isHost = state.currentRoom?.isReal == true
        ? state.currentRoom!.hostUid == state.authUid
        : state.currentRoom?.hostId == 0;
    final locked = i < state.seatLocked.length && state.seatLocked[i];
    final allLocked = state.allEmptySeatsLocked;

    Future<void> runAction(
      BuildContext popupContext,
      Future<void> Function() action,
    ) async {
      Navigator.of(popupContext).pop();
      await action();
    }

    showGeneralDialog<void>(
      context: seatContext,
      barrierDismissible: true,
      barrierLabel: 'Close seat menu',
      barrierColor: Colors.black.withValues(alpha: 0.08),
      transitionDuration: const Duration(milliseconds: 140),
      pageBuilder: (popupContext, animation, secondaryAnimation) {
        final screen = MediaQuery.sizeOf(popupContext);
        const popupWidth = 184.0;
        final rowCount = isHost ? 4 : (state.micIndex < 0 ? 2 : 1);
        final popupHeight = rowCount * 44.0;
        var left = seatRect.center.dx - popupWidth / 2;
        left = left.clamp(10.0, screen.width - popupWidth - 10);
        var top = seatRect.bottom + 6;
        if (top + popupHeight > screen.height - 12) {
          top = seatRect.top - popupHeight - 6;
        }
        top = top.clamp(10.0, screen.height - popupHeight - 10);

        Widget row({
          required String label,
          required IconData icon,
          required bool enabled,
          required Future<void> Function() action,
          bool divider = true,
        }) {
          final color = enabled
              ? AppTheme.text
              : AppTheme.muted.withValues(alpha: 0.55);
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: enabled ? () => runAction(popupContext, action) : null,
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  border: divider
                      ? const Border(bottom: BorderSide(color: AppTheme.line))
                      : null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(
                          14,
                          weight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                    Icon(icon, size: 18, color: color),
                  ],
                ),
              ),
            ),
          );
        }

        return Stack(
          children: [
            Positioned(
              left: left,
              top: top,
              width: popupWidth,
              child: Material(
                color: AppTheme.card2,
                elevation: 14,
                shadowColor: Colors.black.withValues(alpha: 0.35),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: AppTheme.gold.withValues(alpha: 0.75),
                    width: 1.2,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    row(
                      label: locked
                          ? 'Locked by host'
                          : state.micIndex >= 0
                          ? 'Move here'
                          : 'Take the mic',
                      icon: locked ? Icons.lock : Icons.mic,
                      enabled: !locked,
                      action: () async {
                        state.takeSeat(i);
                        if (seatContext.mounted) {
                          AppPopup.show(
                            seatContext,
                            'Taking the mic - allow microphone if asked',
                          );
                        }
                      },
                    ),
                    if (isHost) ...[
                      row(
                        label: locked ? 'Unlock' : 'Lock',
                        icon: locked ? Icons.lock_open : Icons.lock,
                        enabled: true,
                        action: () async => state.toggleSeatLock(i),
                      ),
                      row(
                        label: allLocked ? 'Unlock all mic' : 'Lock all mic',
                        icon: allLocked ? Icons.lock_open : Icons.lock,
                        enabled: true,
                        action: () async =>
                            state.setAllEmptySeatsLocked(!allLocked),
                      ),
                      row(
                        label: 'Invite',
                        icon: Icons.shortcut,
                        enabled: !locked,
                        divider: false,
                        action: () async {
                          if (seatContext.mounted) {
                            _inviteSheet(seatContext, state, i);
                          }
                        },
                      ),
                    ] else if (state.micIndex < 0)
                      row(
                        label: state.mySeatRequestIndex == i
                            ? 'Cancel request'
                            : 'Request seat',
                        icon: Icons.front_hand,
                        enabled: true,
                        divider: false,
                        action: () async {
                          if (state.mySeatRequestIndex == i) {
                            await state.cancelSeatRequest();
                          } else {
                            await state.requestSeat(i);
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOut),
            ),
            alignment: Alignment.topCenter,
            child: child,
          ),
        );
      },
    );
  }

  int _roleRank(String role) => RoomModeration.rankForRole(role);

  Widget _modBtn(
    BuildContext context,
    String iconAsset,
    String label,
    bool enabled,
    String reason,
    VoidCallback? onTap, {
    bool divider = true,
    bool active = false,
  }) {
    return Expanded(
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: enabled ? onTap : () => AppPopup.show(context, reason),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: divider
                  ? Border(
                      right: BorderSide(
                        color: const Color(0xFFB8860B).withValues(alpha: 0.35),
                      ),
                    )
                  : null,
            ),
            child: Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: active
                        ? const [Color(0xFF8F1220), Color(0xFF4A0E16)]
                        : const [Color(0xFF4A0E16), Color(0xFF2B0B10)],
                  ),
                  border: Border.all(
                    color: enabled
                        ? const Color(
                            0xFFD9A514,
                          ).withValues(alpha: active ? 1 : 0.85)
                        : AppTheme.muted.withValues(alpha: 0.35),
                    width: active ? 1.5 : 1.2,
                  ),
                  boxShadow: enabled
                      ? [
                          BoxShadow(
                            color: const Color(
                              0xFFB4001E,
                            ).withValues(alpha: active ? 0.55 : 0.4),
                            blurRadius: active ? 10 : 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Opacity(
                  opacity: enabled ? 1 : 0.38,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Image.asset(
                      iconAsset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sideCircleBtn(IconData icon, String tooltip, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: const Color(0xFF4A0E16),
        shape: const CircleBorder(
          side: BorderSide(color: Color(0xFFD9A514), width: 1.2),
        ),
        elevation: 4,
        shadowColor: const Color(0xFFB4001E).withValues(alpha: 0.5),
        child: IconButton(
          tooltip: tooltip,
          visualDensity: VisualDensity.compact,
          icon: Icon(icon, size: 21, color: const Color(0xFFFFD76A)),
          onPressed: onTap,
        ),
      ),
    );
  }

  void _reportBlockSheet(BuildContext context, AppState state, AppUser user) {
    final me = state.myProfile;
    final target = UserProfile(
      uid: user.uid,
      email: '',
      nickname: user.name,
      gender: '',
      country: user.country,
      level: user.level,
      bio: user.bio,
      isAnonymous: false,
      avatarUrl: user.avatarUrl,
      vipTier: user.vipTier,
      svipTier: user.svipTier,
    );
    final blocked = state.blockedUids.contains(user.uid);
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.flag, color: AppTheme.err),
                title: Text('Report ${user.name}', style: AppTheme.body(14)),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  if (me == null || user.uid.isEmpty) {
                    AppPopup.show(
                      context,
                      'Open a real user profile to report.',
                    );
                    return;
                  }
                  try {
                    await state.phase2Service.report(
                      reporter: me,
                      targetType: 'user',
                      targetUid: user.uid,
                      targetId: user.uid,
                      reason: 'Inappropriate behavior',
                    );
                    if (context.mounted) {
                      AppPopup.show(
                        context,
                        'Report sent. Thanks for keeping Mini Voice Party safe.',
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      AppPopup.show(
                        context,
                        friendlyErrorText('Report could not send', error),
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.shield, color: AppTheme.err),
                title: Text(
                  blocked ? 'Unblock ${user.name}' : 'Block ${user.name}',
                  style: AppTheme.body(14),
                ),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  if (me == null || user.uid.isEmpty) {
                    AppPopup.show(
                      context,
                      'Open a real user profile to block.',
                    );
                    return;
                  }
                  try {
                    if (blocked) {
                      await state.phase2Service.unblockUser(me.uid, user.uid);
                    } else {
                      await state.phase2Service.blockUser(me, target);
                    }
                    if (context.mounted) {
                      AppPopup.show(
                        context,
                        blocked
                            ? '${user.name} unblocked'
                            : '${user.name} blocked',
                      );
                    }
                  } catch (_) {
                    if (context.mounted) {
                      AppPopup.show(context, 'Block update failed.');
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _popupAction(
    String iconAsset,
    String label,
    VoidCallback? onTap, {
    bool highlighted = false,
  }) {
    final enabled = onTap != null;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Opacity(
          opacity: enabled ? 1 : 0.38,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: highlighted
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF9B1424), Color(0xFF570B14)],
                          )
                        : const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE51B23), Color(0xFF7A0E18)],
                          ),
                    border: Border.all(
                      color: const Color(0xFFFFD76A),
                      width: 1.6,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color:
                            (highlighted
                                    ? const Color(0xFFD9A514)
                                    : const Color(0xFFB4001E))
                                .withValues(alpha: 0.55),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(11),
                    child: Image.asset(
                      iconAsset,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTheme.body(
                      11.5,
                      weight: FontWeight.w800,
                      color: highlighted
                          ? const Color(0xFFFFD76A)
                          : AppTheme.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _profilePopup(
    BuildContext context,
    AppState state,
    AppUser user, {
    int? seatIndex,
  }) {
    final foundSeat =
        seatIndex ??
        state.seats.indexWhere(
          (u) => u != null && user.uid.isNotEmpty && u.uid == user.uid,
        );
    final seat = foundSeat < 0 ? null : foundSeat;
    final member = state.roomMembers
        .where((e) => e.uid == user.uid && user.uid.isNotEmpty)
        .firstOrNull;
    final isSelf = user.uid.isNotEmpty
        ? user.uid == state.authUid
        : user.id == 0;
    final isHost = state.currentRoom?.isReal == true
        ? state.currentRoom!.hostUid == state.authUid
        : state.currentRoom?.hostId == 0;
    final isRoomHost =
        user.uid.isNotEmpty && user.uid == state.currentRoom?.hostUid;
    final memberRole = member?.role.trim() ?? '';
    final roleTags = <String>[
      if (isRoomHost) 'Host',
      if (memberRole.isNotEmpty &&
          memberRole.toLowerCase() != 'member' &&
          memberRole.toLowerCase() != 'host')
        memberRole.toLowerCase() == 'admin' ? 'Room Admin' : memberRole,
    ];
    final myRank = state.myRoomRank;
    var targetRank = _roleRank(member?.role ?? '');
    if (isRoomHost && targetRank < 50) targetRank = 50;
    final displayId = (member?.zomeoId ?? '').isNotEmpty
        ? member!.zomeoId
        : user.zomeoId.isNotEmpty
        ? user.zomeoId
        : (user.id > 0 ? '${user.id}' : '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final following = state.followingUids.contains(user.uid);
          return StreamBuilder<UserProfile?>(
            stream: user.uid.isEmpty || Firebase.apps.isEmpty
                ? null
                : RelationshipService().profileStream(user.uid),
            builder: (context, profileSnapshot) {
              final profile = profileSnapshot.data;
              final liveMember =
                  state.roomMembers
                      .where((e) => e.uid == user.uid && user.uid.isNotEmpty)
                      .firstOrNull ??
                  member;
              final liveTargetRank =
                  targetRank >
                      RoomModeration.rankForTags(profile?.tags ?? const [])
                  ? targetRank
                  : RoomModeration.rankForTags(profile?.tags ?? const []);
              final liveCanModerate =
                  !isSelf &&
                  !isRoomHost &&
                  myRank >= 50 &&
                  myRank > liveTargetRank;
              final liveCanVoiceMute =
                  seat != null && (liveCanModerate || isSelf);
              final liveModReason = isSelf
                  ? 'You cannot moderate yourself'
                  : myRank < 50
                  ? 'Only a Host/Admin/Supervisor can moderate'
                  : 'You cannot kick/mute someone with a higher or equal role';
              final chatMuted = liveMember?.chatMuted ?? false;
              // Sender may have left the room: fall back to the live
              // profile document so name/ID/tags still show.
              final liveDisplayId = displayId.isNotEmpty
                  ? displayId
                  : (profile?.zomeoId ?? '');
              final liveName = (profile?.nickname ?? '').isNotEmpty
                  ? profile!.nickname
                  : user.name;
              final liveCountry = (profile?.country ?? '').isNotEmpty
                  ? profile!.country
                  : user.country;
              // Live profile wins exactly, including a tier or
              // frame removed back to 0/empty: picking the seat
              // snapshot when it was non-zero kept removed
              // VIP/SVIP/frames on the popup forever. Own tiers
              // keep the inventory floor right after a purchase.
              final liveVipTier = isSelf
                  ? state.vipTier
                  : profile != null
                  ? profile.vipTier.clamp(0, 8)
                  : user.vipTier;
              final liveSvipTier = isSelf
                  ? state.svipTier
                  : profile != null
                  ? profile.svipTier.clamp(0, 5)
                  : user.svipTier;
              final liveUser = profile == null
                  ? user
                  : LiveProfileAvatar.userForProfile(
                      profile,
                      user,
                      vipTierFloor: isSelf ? state.vipTier : 0,
                      svipTierFloor: isSelf ? state.svipTier : 0,
                    );
              final familyName = profile?.familyId == 'sweet-family'
                  ? 'Sweet Family'
                  : '';
              return SafeArea(
                top: false,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.topCenter,
                  children: [
                    GlowingGoldCard(
                      margin: const EdgeInsets.only(top: 148),
                      padding: const EdgeInsets.fromLTRB(16, 66, 16, 8),
                      topRadius: 20,
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3A2403),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: const Color(0xFFFFD76A),
                                  width: 1.2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x55000000),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: DecoratedName(
                                      name: liveName,
                                      size: 21,
                                      color: const Color(0xFFFFE9A8),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  FlagChip(country: liveCountry),
                                ],
                              ),
                            ),
                            if (liveDisplayId.isNotEmpty) ...[
                              const SizedBox(height: 7),
                              // New royal red/gold ID chip (same exact
                              // supplied plate as Me / public profile)
                              // with the real dynamic ID; tap copies.
                              Semantics(
                                button: true,
                                label: 'ID $liveDisplayId, tap to copy',
                                child: InkWell(
                                  onTap: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: liveDisplayId),
                                    );
                                    if (sheetContext.mounted) {
                                      AppPopup.show(sheetContext, 'ID copied');
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(999),
                                  child: RoyalIdBadge(
                                    id: liveDisplayId,
                                    width: 196,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 9),
                            _GlowPulse(
                              child: _liveProfileTags(
                                state,
                                uid: user.uid,
                                vipTier: liveVipTier,
                                svipTier: liveSvipTier,
                                familyName: familyName,
                                tags: [
                                  ...roleTags,
                                  ...(profile?.tags ?? const <String>[]),
                                ],
                                agencyId: profile?.agencyId ?? '',
                                bdId: profile?.bdId ?? '',
                                hostAgencyId: profile?.hostAgencyId ?? '',
                                showTierTag: false,
                                showMedals: false,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _popupAction(
                                  'assets/icons/profile-follow.webp',
                                  following ? 'Followed' : 'Follow',
                                  isSelf || user.uid.isEmpty
                                      ? null
                                      : () async {
                                          await state.toggleFollowUid(user.uid);
                                          if (sheetContext.mounted) {
                                            setSheetState(() {});
                                          }
                                        },
                                  highlighted: following,
                                ),
                                _popupAction(
                                  'assets/icons/profile-mention.webp',
                                  'Mention',
                                  () {
                                    Navigator.of(sheetContext).pop();
                                    setState(() {
                                      _showInput = true;
                                      _replyTo = null;
                                    });
                                    _chatCtrl.text = '@${user.name} ';
                                    _chatCtrl.selection =
                                        TextSelection.fromPosition(
                                          TextPosition(
                                            offset: _chatCtrl.text.length,
                                          ),
                                        );
                                    _inputFocus.requestFocus();
                                  },
                                ),
                                _popupAction(
                                  'assets/icons/profile-chat.webp',
                                  'Chat',
                                  isSelf || user.uid.isEmpty
                                      ? null
                                      : () {
                                          Navigator.of(sheetContext).pop();
                                          Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) => ChatScreen(
                                                profile: UserProfile(
                                                  uid: user.uid,
                                                  email: '',
                                                  nickname: user.name,
                                                  gender: '',
                                                  country: user.country,
                                                  level: user.level,
                                                  bio: user.bio,
                                                  isAnonymous: false,
                                                  avatarUrl: user.avatarUrl,
                                                  equippedFrameId:
                                                      user.equippedFrameId,
                                                  vipTier: user.vipTier,
                                                  svipTier: user.svipTier,
                                                  goldenId: user.goldenId,
                                                  zomeoId: user.zomeoId,
                                                  tags: user.tags,
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                ),
                                _popupAction(
                                  'assets/icons/profile-profile.webp',
                                  'Profile',
                                  () {
                                    Navigator.of(sheetContext).pop();
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => UserProfileScreen(
                                          userId: user.id,
                                          profile: user.uid.isEmpty
                                              ? null
                                              : profile ??
                                                    UserProfile(
                                                      uid: user.uid,
                                                      email: '',
                                                      nickname: user.name,
                                                      gender: '',
                                                      country: user.country,
                                                      level: user.level,
                                                      bio: user.bio,
                                                      isAnonymous: false,
                                                      avatarUrl: user.avatarUrl,
                                                      equippedFrameId:
                                                          user.equippedFrameId,
                                                      vipTier: user.vipTier,
                                                      svipTier: user.svipTier,
                                                      goldenId: user.goldenId,
                                                      zomeoId: user.zomeoId,
                                                      tags: user.tags,
                                                    ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                _popupAction(
                                  'assets/icons/profile-gift.webp',
                                  'Gift',
                                  user.uid.isEmpty
                                      ? null
                                      : () {
                                          Navigator.of(sheetContext).pop();
                                          showModalBottomSheet(
                                            context: context,
                                            isScrollControlled: true,
                                            backgroundColor: Colors.transparent,
                                            builder: (_) => GiftSheet(
                                              targetUid: user.uid,
                                              targetName: user.name,
                                              targetAvatarUrl: user.avatarUrl,
                                              targetAvatarPreset:
                                                  user.avatarPreset,
                                              personal: true,
                                            ),
                                          );
                                        },
                                  highlighted: true,
                                ),
                              ],
                            ),
                            const Divider(color: Color(0x33B8860B), height: 14),
                            Row(
                              children: [
                                _modBtn(
                                  context,
                                  'assets/icons/profile-lock.webp',
                                  seat != null &&
                                          seat < state.seatLocked.length &&
                                          state.seatLocked[seat]
                                      ? 'Unlock seat'
                                      : 'Lock seat',
                                  isHost &&
                                      seat != null &&
                                      (isSelf || liveCanModerate),
                                  seat == null
                                      ? 'User is not on a seat'
                                      : liveModReason,
                                  () {
                                    state.toggleSeatLock(seat!);
                                    Navigator.of(sheetContext).pop();
                                  },
                                  active:
                                      seat != null &&
                                      seat < state.seatLocked.length &&
                                      state.seatLocked[seat],
                                ),
                                _modBtn(
                                  context,
                                  'assets/icons/profile-mic-off.webp',
                                  'Remove from seat',
                                  liveCanModerate && seat != null,
                                  seat == null
                                      ? 'User is not on a seat'
                                      : liveModReason,
                                  () {
                                    state.kickFromSeat(seat!);
                                    Navigator.of(sheetContext).pop();
                                  },
                                ),
                                _modBtn(
                                  context,
                                  'assets/icons/profile-mute.webp',
                                  isSelf
                                      ? (user.muted
                                            ? 'Unmute voice'
                                            : 'Mute voice')
                                      : (liveMember?.mutedByHost == true
                                            ? 'Remove host mute'
                                            : 'Mute voice'),
                                  liveCanVoiceMute,
                                  seat == null
                                      ? 'User is not on a seat'
                                      : liveModReason,
                                  () {
                                    if (isSelf) {
                                      state.toggleMic();
                                    } else {
                                      state.toggleMuteUser(seat!);
                                    }
                                    setSheetState(() {});
                                  },
                                  active: user.muted,
                                ),
                                _modBtn(
                                  context,
                                  'assets/icons/profile-no-chat.webp',
                                  chatMuted ? 'Unmute chat' : 'Mute chat',
                                  liveCanModerate && liveMember != null,
                                  liveMember == null
                                      ? 'User is not in this room'
                                      : liveModReason,
                                  () async {
                                    final error = await state.setRoomChatMuted(
                                      user.uid,
                                      !chatMuted,
                                      targetTags: profile?.tags ?? const [],
                                    );
                                    if (!sheetContext.mounted) return;
                                    AppPopup.show(
                                      sheetContext,
                                      error ??
                                          (chatMuted
                                              ? '${user.name} can chat again.'
                                              : '${user.name} is muted in room chat.'),
                                    );
                                    setSheetState(() {});
                                  },
                                  active: chatMuted,
                                ),
                                _modBtn(
                                  context,
                                  'assets/icons/profile-kick.webp',
                                  'Kick',
                                  liveCanModerate && liveMember != null,
                                  liveMember == null
                                      ? 'User is not in this room'
                                      : liveModReason,
                                  () async {
                                    final confirmed = await showDialog<bool>(
                                      context: sheetContext,
                                      builder: (dialogContext) => AlertDialog(
                                        title: const Text('Remove from room?'),
                                        content: Text(
                                          '${user.name} will be removed '
                                          'from this room and cannot '
                                          'join again for 10 minutes.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(
                                              dialogContext,
                                            ).pop(false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.of(
                                              dialogContext,
                                            ).pop(true),
                                            child: const Text('Remove'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed != true ||
                                        !sheetContext.mounted) {
                                      return;
                                    }
                                    final error = await state.kickRoomMember(
                                      user.uid,
                                      targetTags: profile?.tags ?? const [],
                                    );
                                    if (!sheetContext.mounted) return;
                                    if (error == null) {
                                      Navigator.of(sheetContext).pop();
                                    }
                                    AppPopup.show(
                                      context,
                                      error ??
                                          '${user.name} has been removed from the room.',
                                    );
                                  },
                                  divider: false,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 34,
                      // One frame only around the DP (equipped > SVIP
                      // > VIP), never stacked; no added wings backdrop.
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFFFB300,
                              ).withValues(alpha: 0.65),
                              blurRadius: 28,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: AvatarWidget(
                          user: liveUser,
                          frameId: liveUser.equippedFrameId,
                          size: 100,
                          framed: true,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 166,
                      right: 12,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _sideCircleBtn(
                            state.voiceSpeakerOn
                                ? Icons.volume_up
                                : Icons.volume_off,
                            state.voiceSpeakerOn
                                ? 'Speaker on - tap for earpiece'
                                : 'Earpiece on - tap for speaker',
                            () {
                              state.toggleSpeaker();
                              setSheetState(() {});
                            },
                          ),
                          if (!isSelf)
                            _sideCircleBtn(
                              Icons.notifications_outlined,
                              'Report or block',
                              () => _reportBlockSheet(context, state, user),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _seatSheet(BuildContext context, AppState state, int i) {
    final user = i < state.seats.length ? state.seats[i] : null;
    if (user != null) {
      _profilePopup(context, state, user, seatIndex: i);
      return;
    }
    final locked = i < state.seatLocked.length && state.seatLocked[i];
    final isHost = state.currentRoom?.isReal == true
        ? state.currentRoom!.hostUid == state.authUid
        : state.currentRoom?.hostId == 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                locked
                    ? 'Seat ${i + 1}'
                    : user == null
                    ? 'Seat ${i + 1}'
                    : user.name,
                style: AppTheme.display(16),
              ),
              const SizedBox(height: 12),
              if (locked && isHost)
                ListTile(
                  leading: const Icon(Icons.lock, color: AppTheme.gold),
                  title: Text('Unlock seat', style: AppTheme.body(14)),
                  onTap: () {
                    state.toggleSeatLock(i);
                    Navigator.of(context).pop();
                  },
                ),
              if (locked && !isHost) ...[
                ListTile(
                  leading: const Icon(Icons.lock, color: AppTheme.gold),
                  title: Text(
                    'Locked by host',
                    style: AppTheme.body(14, color: AppTheme.muted),
                  ),
                ),
                if (state.micIndex < 0)
                  ListTile(
                    leading: const Icon(Icons.front_hand, color: AppTheme.gold),
                    title: Text(
                      state.mySeatRequestIndex == i
                          ? 'Cancel seat request'
                          : 'Request this seat',
                      style: AppTheme.body(14),
                    ),
                    onTap: () async {
                      if (state.mySeatRequestIndex == i) {
                        await state.cancelSeatRequest();
                      } else {
                        await state.requestSeat(i);
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
              if (!locked && user == null) ...[
                ListTile(
                  leading: const Icon(Icons.mic, color: AppTheme.gold),
                  title: Text(
                    state.micIndex >= 0 ? 'Move here' : 'Take the mic',
                    style: AppTheme.body(14),
                  ),
                  onTap: () {
                    state.takeSeat(i);
                    Navigator.of(context).pop();
                    AppPopup.show(
                      context,
                      'Taking the mic - allow microphone if asked',
                    );
                  },
                ),
                if (isHost)
                  ListTile(
                    leading: const Icon(Icons.lock, color: AppTheme.gold),
                    title: Text('Lock seat', style: AppTheme.body(14)),
                    onTap: () {
                      state.toggleSeatLock(i);
                      Navigator.of(context).pop();
                    },
                  ),
                if (isHost)
                  ListTile(
                    leading: const Icon(Icons.people, color: AppTheme.gold),
                    title: Text(
                      'Invite a listener to this seat',
                      style: AppTheme.body(14),
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      _inviteSheet(context, state, i);
                    },
                  ),
                if (!isHost && state.micIndex < 0)
                  ListTile(
                    leading: const Icon(Icons.front_hand, color: AppTheme.gold),
                    title: Text(
                      state.mySeatRequestIndex == i
                          ? 'Cancel seat request'
                          : 'Request this seat',
                      style: AppTheme.body(14),
                    ),
                    onTap: () async {
                      if (state.mySeatRequestIndex == i) {
                        await state.cancelSeatRequest();
                      } else {
                        await state.requestSeat(i);
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                  ),
              ],
              if (user != null &&
                  (user.uid.isNotEmpty
                      ? user.uid == state.authUid
                      : user.id == 0)) ...[
                ListTile(
                  leading: const Icon(Icons.mic_off, color: AppTheme.gold),
                  title: Text('Mute or unmute', style: AppTheme.body(14)),
                  onTap: () {
                    state.toggleMic();
                    Navigator.of(context).pop();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.close, color: AppTheme.gold),
                  title: Text('Leave the mic', style: AppTheme.body(14)),
                  onTap: () {
                    state.leaveMic();
                    Navigator.of(context).pop();
                  },
                ),
              ],
              if (user != null &&
                  (user.uid.isNotEmpty
                      ? user.uid != state.authUid
                      : user.id != 0)) ...[
                ListTile(
                  leading: const Icon(Icons.person, color: AppTheme.gold),
                  title: Text('View profile', style: AppTheme.body(14)),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(
                          userId: user.id,
                          profile: user.uid.isEmpty
                              ? null
                              : UserProfile(
                                  uid: user.uid,
                                  email: '',
                                  nickname: user.name,
                                  gender: '',
                                  country: user.country,
                                  level: user.level,
                                  bio: user.bio,
                                  isAnonymous: false,
                                  avatarUrl: user.avatarUrl,
                                  avatarPreset: user.avatarPreset,
                                  equippedFrameId: user.equippedFrameId,
                                  vipTier: user.vipTier,
                                  svipTier: user.svipTier,
                                  goldenId: user.goldenId,
                                  zomeoId: user.zomeoId,
                                  tags: user.tags,
                                ),
                        ),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(
                    Icons.card_giftcard,
                    color: AppTheme.gold,
                  ),
                  title: Text('Send Gift', style: AppTheme.body(14)),
                  subtitle: Text(
                    user.name,
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => GiftSheet(
                        targetUid: user.uid,
                        targetName: user.name,
                        targetAvatarUrl: user.avatarUrl,
                        targetAvatarPreset: user.avatarPreset,
                      ),
                    );
                  },
                ),
                if (isHost)
                  ListTile(
                    leading: const Icon(Icons.mic_off, color: AppTheme.gold),
                    title: Text(
                      state.roomMembers
                                  .where((m) => m.uid == user.uid)
                                  .firstOrNull
                                  ?.mutedByHost ==
                              true
                          ? 'Remove host mute'
                          : 'Mute speaker',
                      style: AppTheme.body(14),
                    ),
                    onTap: () {
                      state.toggleMuteUser(i);
                      Navigator.of(context).pop();
                    },
                  ),
                if (isHost)
                  ListTile(
                    leading: const Icon(Icons.close, color: AppTheme.err),
                    title: Text(
                      'Remove from mic',
                      style: AppTheme.body(14, color: AppTheme.err),
                    ),
                    onTap: () {
                      state.kickFromSeat(i);
                      Navigator.of(context).pop();
                      AppPopup.show(context, 'Removed from mic');
                    },
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _roomMenu(BuildContext context, AppState state, bool isHost) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.sports_mma, color: AppTheme.pink),
                title: Text('PK battle', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  _pkSheet(context, state);
                },
              ),
              if (isHost && state.seatRequests.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.front_hand, color: AppTheme.gold),
                  title: Text(
                    'Seat requests (${state.seatRequests.length})',
                    style: AppTheme.body(14),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _seatRequestsSheet(context, state);
                  },
                ),
              ListTile(
                leading: Icon(
                  state.voiceSpeakerOn ? Icons.volume_up : Icons.headphones,
                  color: AppTheme.gold,
                ),
                title: Text(
                  state.voiceSpeakerOn
                      ? 'Speaker on - tap for earpiece'
                      : 'Earpiece - tap for speaker',
                  style: AppTheme.body(14),
                ),
                onTap: () {
                  state.toggleSpeaker();
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.emoji_events, color: AppTheme.gold),
                title: Text('Top contributors', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  _contributorsSheet(context, state);
                },
              ),
              if (isHost)
                ListTile(
                  leading: const Icon(Icons.edit, color: AppTheme.gold),
                  title: Text(
                    'Edit room (DP & background)',
                    style: AppTheme.body(14),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EditRoomScreen()),
                    );
                  },
                ),
              ListTile(
                leading: const Icon(Icons.image, color: AppTheme.gold),
                title: Text('Upload room theme', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => isHost
                          ? const EditRoomScreen()
                          : const UploadRoomThemeScreen(),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppTheme.gold,
                ),
                title: Text('Minimise room', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  state.minimiseRoom();
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.people, color: AppTheme.gold),
                title: Text('Members', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  _members(context, state);
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications, color: AppTheme.gold),
                title: Text('Announcement', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  _announcement(context, state, isHost);
                },
              ),
              ListTile(
                leading: const Icon(Icons.star, color: AppTheme.gold),
                title: Text('Room background', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  if (isHost) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EditRoomScreen()),
                    );
                  } else {
                    _background(context, state);
                  }
                },
              ),
              if (isHost)
                ListTile(
                  leading: const Icon(Icons.lock, color: AppTheme.gold),
                  title: Text(
                    state.roomLocked ? 'Unlock room' : 'Lock room',
                    style: AppTheme.body(14),
                  ),
                  onTap: () {
                    state.toggleRoomLock();
                    Navigator.of(context).pop();
                    AppPopup.show(
                      context,
                      state.roomLocked ? 'Room locked' : 'Room unlocked',
                    );
                  },
                ),
              ListTile(
                leading: const Icon(Icons.share, color: AppTheme.gold),
                title: Text('Share room', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  _shareRoom(context, state.currentRoom!.id);
                },
              ),
              if (state.canClearRoomChat)
                ListTile(
                  leading: const Icon(
                    Icons.cleaning_services,
                    color: AppTheme.gold,
                  ),
                  title: Text('Clear chat', style: AppTheme.body(14)),
                  subtitle: Text(
                    'Clear the room chat for everyone',
                    style: AppTheme.body(12),
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _confirmClearChat(context, state);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.flag, color: AppTheme.err),
                title: Text(
                  'Report room',
                  style: AppTheme.body(14, color: AppTheme.err),
                ),
                onTap: () async {
                  Navigator.of(context).pop();
                  final me = state.myProfile;
                  final room = state.currentRoom;
                  if (me == null || room == null) return;
                  try {
                    await state.phase2Service.report(
                      reporter: me,
                      targetType: 'room',
                      targetUid: room.hostUid,
                      targetId: room.id,
                      reason: 'Inappropriate room behavior',
                    );
                    if (context.mounted) {
                      AppPopup.show(
                        context,
                        'Report sent. Thanks for keeping Mini Voice Party safe.',
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      AppPopup.show(
                        context,
                        friendlyErrorText('Report could not send', error),
                      );
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.close, color: AppTheme.err),
                title: Text(
                  'Leave room',
                  style: AppTheme.body(14, color: AppTheme.err),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  state.leaveRoom();
                  Navigator.of(context).pop();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _members(BuildContext context, AppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Consumer<AppState>(
        builder: (_, liveState, _) {
          final now = DateTime.now();
          final members =
              liveState.roomMembers.where((m) => !m.isStaleAt(now)).toList()
                ..sort((a, b) {
                  int rank(dynamic m) =>
                      m.role == 'host' ? 0 : (m.seatIndex >= 0 ? 1 : 2);
                  final byRank = rank(a).compareTo(rank(b));
                  if (byRank != 0) return byRank;
                  if (a.seatIndex >= 0 && b.seatIndex >= 0) {
                    return a.seatIndex.compareTo(b.seatIndex);
                  }
                  return a.nickname.toLowerCase().compareTo(
                    b.nickname.toLowerCase(),
                  );
                });
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.75,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Row(
                      children: [
                        const Icon(Icons.people, color: AppTheme.darkGold),
                        const SizedBox(width: 8),
                        Text(
                          'Members (${members.length})',
                          style: AppTheme.display(17),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                        ),
                      ],
                    ),
                  ),
                  if (members.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: Text(
                        'No one is online yet.',
                        style: AppTheme.body(13, color: AppTheme.muted),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: members.length,
                        itemBuilder: (_, index) {
                          final member = members[index];
                          final isHost = member.role == 'host';
                          final isMe = member.uid == liveState.authUid;
                          final requested =
                              liveState.seatRequestByUid[member.uid] ?? -1;
                          final status = isHost
                              ? 'Host'
                              : member.seatIndex >= 0
                              ? 'Seat ${member.seatIndex + 1}'
                              : requested >= 0
                              ? 'Requested seat ${requested + 1}'
                              : 'Listening';
                          final user = AppUser(
                            id: int.tryParse(member.zomeoId) ?? 0,
                            uid: member.uid,
                            name: member.nickname,
                            level: member.level,
                            country: member.country,
                            bio: '',
                            muted: member.muted,
                            equippedFrameId: member.equippedFrameId,
                            equippedSeatFrameId: member.equippedSeatFrameId,
                            equippedMicWaveId: member.equippedMicWaveId,
                            equippedVehicleId: member.equippedVehicleId,
                            equippedEntryId: member.equippedEntryId,
                            vipTier: member.vipTier,
                            svipTier: member.svipTier,
                            goldenId: member.goldenId,
                            zomeoId: member.zomeoId,
                            tags: member.tags,
                            avatarUrl: member.avatarUrl,
                            avatarPreset: member.avatarPreset,
                          );
                          return ListTile(
                            leading: AvatarWidget(
                              user: user,
                              size: 42,
                              framed: true,
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    member.nickname,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (isMe)
                                  Text(
                                    '  (You)',
                                    style: AppTheme.body(
                                      12,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                if (isHost) ...[
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.workspace_premium,
                                    size: 17,
                                    color: AppTheme.darkGold,
                                  ),
                                ],
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _liveSenderLevelText(
                                  liveState,
                                  uid: member.uid,
                                  prefix: 'Lv.',
                                  suffix:
                                      '${member.country.isEmpty ? '' : ' · ${member.country}'}'
                                      ' · Online',
                                  style: AppTheme.body(
                                    12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                                if (member.goldenId)
                                  GoldenIdBadge(
                                    id: member.zomeoId,
                                    scale: 0.62,
                                  ),
                              ],
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isHost
                                    ? AppTheme.card2
                                    : member.seatIndex >= 0
                                    ? AppTheme.card2
                                    : AppTheme.card2,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    member.seatIndex >= 0
                                        ? (member.muted
                                              ? Icons.mic_off
                                              : Icons.mic)
                                        : Icons.headphones,
                                    size: 14,
                                    color: isHost
                                        ? AppTheme.gold2
                                        : AppTheme.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    status,
                                    style: AppTheme.body(
                                      12,
                                      weight: FontWeight.w700,
                                      color: isHost
                                          ? AppTheme.gold2
                                          : AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => UserProfileScreen(
                                    userId: user.id,
                                    profile: UserProfile(
                                      uid: member.uid,
                                      email: '',
                                      nickname: member.nickname,
                                      gender: '',
                                      country: member.country,
                                      level: member.level,
                                      bio: '',
                                      isAnonymous: false,
                                      avatarUrl: member.avatarUrl,
                                      avatarPreset: member.avatarPreset,
                                      equippedFrameId: member.equippedFrameId,
                                      equippedSeatFrameId:
                                          member.equippedSeatFrameId,
                                      equippedMicWaveId:
                                          member.equippedMicWaveId,
                                      equippedVehicleId:
                                          member.equippedVehicleId,
                                      equippedEntryId: member.equippedEntryId,
                                      zomeoId: member.zomeoId,
                                      vipTier: member.vipTier,
                                      svipTier: member.svipTier,
                                      goldenId: member.goldenId,
                                      tags: member.tags,
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _announcement(BuildContext context, AppState state, bool isHost) {
    final ctrl = TextEditingController(
      text: state.currentRoom?.announcement.isNotEmpty == true
          ? state.currentRoom!.announcement
          : state.announcement,
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Announcement', style: AppTheme.display(16)),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                enabled: isHost,
                maxLength: 120,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: isHost
                      ? 'Announcement'
                      : 'No announcement from the host yet.',
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (isHost && ctrl.text.trim().isNotEmpty) {
                      state.announcement = ctrl.text.trim();
                      final room = state.currentRoom;
                      if (room != null && room.isReal) {
                        state.roomService.updateRoomSettings(
                          room.id,
                          announcement: ctrl.text.trim(),
                        );
                      }
                      AppPopup.show(context, 'Announcement updated');
                    }
                    Navigator.of(context).pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.gold,
                    foregroundColor: AppTheme.darkText,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isHost ? 'Save' : 'Close',
                    style: AppTheme.body(
                      14,
                      weight: FontWeight.w800,
                      color: AppTheme.darkText,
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

  void _background(BuildContext context, AppState state) {
    const names = [
      'Purple Stage',
      'Midnight Blue',
      'Rose Night',
      'Emerald Night',
      'Golden Palace',
      'Lavender Dream',
      'Mini Voice Party',
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Room background', style: AppTheme.display(16)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: names.asMap().entries.map((e) {
                  final selected =
                      (state.currentRoom?.themeIndex ?? state.roomBg) == e.key;
                  return ChoiceChip(
                    label: Text(
                      e.value,
                      style: AppTheme.body(
                        13,
                        color: selected ? AppTheme.darkText : AppTheme.muted,
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppTheme.selection,
                    backgroundColor: AppTheme.card2,
                    side: BorderSide(
                      color: selected ? AppTheme.selection : AppTheme.line,
                    ),
                    onSelected: (_) {
                      state.roomBg = e.key;
                      final room = state.currentRoom;
                      if (room != null && room.isReal) {
                        state.roomService.updateRoomSettings(
                          room.id,
                          themeIndex: e.key,
                          themeImageUrl: '',
                        );
                      }
                      Navigator.of(context).pop();
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeatMicBadge extends StatefulWidget {
  final bool muted;
  final bool speaking;
  final double level;
  const _SeatMicBadge({
    required this.muted,
    required this.speaking,
    required this.level,
  });

  @override
  State<_SeatMicBadge> createState() => _SeatMicBadgeState();
}

class _SeatMicBadgeState extends State<_SeatMicBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _sync();
  }

  @override
  void didUpdateWidget(_SeatMicBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (widget.speaking && !widget.muted) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final speaking = widget.speaking && !widget.muted;
    return Container(
      height: 18,
      margin: const EdgeInsets.only(top: 1, bottom: 1),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: widget.muted
            ? const Color(0xFFDC2626)
            : speaking
            ? const Color(0xFF16A34A)
            : Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.85)),
        boxShadow: speaking
            ? [
                BoxShadow(
                  color: const Color(0xFF22C55E).withValues(alpha: 0.75),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            widget.muted ? Icons.mic_off : Icons.mic,
            size: 11,
            color: Colors.white,
          ),
          if (speaking) ...[
            const SizedBox(width: 3),
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final level = widget.level <= 0
                    ? 0.55
                    : widget.level.clamp(0.15, 1.0);
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(4, (i) {
                    final phase = (_controller.value + i * 0.18) % 1;
                    final wave = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
                    final height = 3 + (wave * 8 * level) + i;
                    return Container(
                      width: 2.4,
                      height: height.clamp(3, 13),
                      margin: const EdgeInsets.only(right: 1.6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    );
                  }),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _RoyalCrown extends StatelessWidget {
  final double width;
  final double height;
  const _RoyalCrown({required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(width, height), painter: _CrownPainter());
  }
}

class _CrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.04, h * 0.92)
      ..lineTo(w * 0.10, h * 0.30)
      ..lineTo(w * 0.30, h * 0.62)
      ..lineTo(w * 0.50, h * 0.08)
      ..lineTo(w * 0.70, h * 0.62)
      ..lineTo(w * 0.90, h * 0.30)
      ..lineTo(w * 0.96, h * 0.92)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF59D), Color(0xFFFFC107), Color(0xFFB8860B)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFFFFE082),
    );
    for (final x in [0.10, 0.50, 0.90]) {
      canvas.drawCircle(
        Offset(w * x, h * (x == 0.50 ? 0.08 : 0.28)),
        w * 0.045,
        Paint()..color = const Color(0xFFFFD54F),
      );
    }
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.72),
      w * 0.055,
      Paint()..color = const Color(0xFFD92323),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoyalHexSeat extends StatelessWidget {
  final bool locked;
  final bool birthday;
  final double width;
  final double height;
  const _RoyalHexSeat({
    required this.locked,
    this.birthday = false,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            top: 7,
            child: CustomPaint(painter: _HexSeatPainter()),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Icon(
              locked
                  ? Icons.lock
                  : birthday
                  ? Icons.cake
                  : Icons.mic,
              size: 27,
              color: const Color(0xFFFFC107),
              shadows: const [Shadow(color: Color(0xFFFF8F00), blurRadius: 9)],
            ),
          ),
          const Positioned(top: -3, child: _RoyalCrown(width: 30, height: 16)),
        ],
      ),
    );
  }
}

class _HexSeatPainter extends CustomPainter {
  Path _hex(Size size, double inset) {
    final w = size.width - inset * 2;
    final h = size.height - inset * 2;
    final x = inset;
    final y = inset;
    return Path()
      ..moveTo(x + w * 0.50, y)
      ..lineTo(x + w * 0.96, y + h * 0.24)
      ..lineTo(x + w * 0.96, y + h * 0.76)
      ..lineTo(x + w * 0.50, y + h)
      ..lineTo(x + w * 0.04, y + h * 0.76)
      ..lineTo(x + w * 0.04, y + h * 0.24)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _hex(size, 1);
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.25),
          colors: [Color(0xFF8E1220), Color(0xFF2B0508)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFF59D),
            Color(0xFFFF8F00),
            Color(0xFFFFD54F),
            Color(0xFFB8860B),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      _hex(size, 5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFFFFE082).withValues(alpha: 0.85),
    );
    // Corner sparkles like the reference seat art.
    for (final point in [
      Offset(size.width * 0.08, size.height * 0.28),
      Offset(size.width * 0.92, size.height * 0.28),
      Offset(size.width * 0.50, size.height * 0.96),
    ]) {
      canvas.drawCircle(point, 1.8, Paint()..color = const Color(0xFFFFF59D));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StageBackdrop extends StatelessWidget {
  const _StageBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: const _StagePainter(0.5), size: Size.infinite);
  }
}

class _StagePainter extends CustomPainter {
  final double t;
  const _StagePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // blue spotlight cones from both top corners, Ayome stage style
    for (final (x, flip) in [(0.02, 1.0), (0.98, -1.0)]) {
      final path = Path()
        ..moveTo(w * x, 70)
        ..lineTo(w * x + flip * w * (0.28 + 0.12 * t), h * 0.52)
        ..lineTo(w * x + flip * w * 0.08, h * 0.52)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFFF8F00).withValues(alpha: 0.16 + 0.10 * t),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, 70, w, h * 0.5)),
      );
    }
    // centre glow
    canvas.drawCircle(
      Offset(w / 2, h * 0.3),
      w * 0.55,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFE51B23).withValues(alpha: 0.26),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCircle(center: Offset(w / 2, h * 0.3), radius: w * 0.55),
            ),
    );
    // glowing stage floor ellipse under the seats
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.47),
        width: w * 1.15,
        height: h * 0.16,
      ),
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                const Color(0xFFFF8F00).withValues(alpha: 0.22),
                Colors.transparent,
              ],
            ).createShader(
              Rect.fromCenter(
                center: Offset(w / 2, h * 0.47),
                width: w * 1.15,
                height: h * 0.16,
              ),
            ),
    );
    // geometric floor lines
    final line = Paint()
      ..color = const Color(0xFFFF6F00).withValues(alpha: 0.38)
      ..strokeWidth = 1.2;
    final horizon = h * 0.54;
    for (var i = -4; i <= 4; i++) {
      canvas.drawLine(
        Offset(w / 2 + i * w * 0.05, horizon),
        Offset(w / 2 + i * w * 0.34, h),
        line,
      );
    }
    for (var i = 0; i < 5; i++) {
      final y = horizon + (h - horizon) * (i * i) / 20;
      canvas.drawLine(Offset(0, y), Offset(w, y), line);
    }
    // sparkles
    const spots = [
      (0.14, 0.12),
      (0.82, 0.1),
      (0.66, 0.2),
      (0.3, 0.24),
      (0.9, 0.3),
      (0.08, 0.36),
      (0.52, 0.08),
      (0.42, 0.4),
    ];
    var si = 0;
    for (final (fx, fy) in spots) {
      final tw = 0.5 + 0.5 * ((t * 2 + si * 0.37) % 1);
      canvas.drawCircle(
        Offset(w * fx, h * fy),
        1.2 + 1.4 * tw,
        Paint()..color = Colors.white.withValues(alpha: 0.35 + 0.5 * tw),
      );
      si++;
    }
  }

  @override
  bool shouldRepaint(covariant _StagePainter oldDelegate) => oldDelegate.t != t;
}

/// Top WIN gift banner motion: slides in from behind (left),
/// stays readable for a comfortable moment, then slides away
/// forward (right) and collapses. It never stays stuck at the
/// top; the next gift replays it through a new key.
class _SlidingGiftBanner extends StatefulWidget {
  final Widget child;
  const _SlidingGiftBanner({super.key, required this.child});

  @override
  State<_SlidingGiftBanner> createState() => _SlidingGiftBannerState();
}

class _SlidingGiftBannerState extends State<_SlidingGiftBanner>
    with SingleTickerProviderStateMixin {
  bool _done = false;
  late final AnimationController _ctrl =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 3400),
        )
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed && mounted) {
            setState(() => _done = true);
          }
        })
        ..forward();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  double get _slideX {
    final t = _ctrl.value;
    // In from behind: 0-500ms. Hold: 500-2850ms (readable,
    // comfortable). Out forward: 2850-3400ms.
    if (t < 0.147) {
      final p = Curves.easeOutCubic.transform(t / 0.147);
      return -1.15 * (1 - p);
    }
    if (t > 0.838) {
      final p = Curves.easeInCubic.transform((t - 0.838) / 0.162);
      return 1.15 * p;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    // Overlay only: hiding never changes any layout height.
    return _done
        ? const SizedBox.shrink()
        : ClipRect(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, child) => FractionalTranslation(
                translation: Offset(_slideX, 0),
                child: Opacity(
                  opacity: (1 - _slideX.abs() / 1.15).clamp(0.0, 1.0),
                  child: child,
                ),
              ),
              child: widget.child,
            ),
          );
  }
}

class _WinBannerShine extends StatefulWidget {
  final Widget child;
  const _WinBannerShine({required this.child});

  @override
  State<_WinBannerShine> createState() => _WinBannerShineState();
}

class _WinBannerShineState extends State<_WinBannerShine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Stack(
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) => LayoutBuilder(
                  builder: (_, c) => Stack(
                    children: [
                      Positioned(
                        left: -70 + (c.maxWidth + 140) * _ctrl.value,
                        top: -10,
                        bottom: -10,
                        width: 46,
                        child: Transform.rotate(
                          angle: 0.35,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  const Color(
                                    0xFFFFE082,
                                  ).withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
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
}

/// Short, thick premium mic for the bottom bar (Ayome-style):
/// wide capsule head, thick U arc, thick stem and base.
class _ThickMicPainter extends CustomPainter {
  final bool muted;
  final Color color;
  const _ThickMicPainter({required this.muted, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final w = size.width;
    final h = size.height;
    // Wide capsule head.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.30, h * 0.04, w * 0.40, h * 0.52),
        Radius.circular(w * 0.20),
      ),
      paint,
    );
    // Thick U arc around the head.
    canvas.drawArc(
      Rect.fromLTWH(w * 0.14, h * 0.16, w * 0.72, h * 0.62),
      0,
      3.14159,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.13
        ..strokeCap = StrokeCap.round,
    );
    // Thick stem + base.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.435, h * 0.72, w * 0.13, h * 0.16),
        Radius.circular(w * 0.06),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.26, h * 0.88, w * 0.48, h * 0.10),
        Radius.circular(w * 0.05),
      ),
      paint,
    );
    if (muted) {
      canvas.drawLine(
        Offset(w * 0.16, h * 0.10),
        Offset(w * 0.84, h * 0.90),
        Paint()
          ..color = color
          ..strokeWidth = w * 0.14
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ThickMicPainter old) =>
      old.muted != muted || old.color != color;
}

class _SpeakingRing extends StatefulWidget {
  final Widget child;
  final double level;
  final double size;
  const _SpeakingRing({required this.child, this.level = 0.5, this.size = 64});

  @override
  State<_SpeakingRing> createState() => _SpeakingRingState();
}

class _SpeakingRingState extends State<_SpeakingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Fixed seat-sized box: the glow pulses inside the seat and
    // never changes layout, covers the name, or overlaps neighbours.
    // This widget only exists while real voice is detected.
    return Stack(
      alignment: Alignment.center,
      // Glow ring sits OUTSIDE the frame border, Ayome-style,
      // so it must paint past the seat box while speaking.
      // Positioned + OverflowBox: the ring is paint-only and
      // never sizes the seat column (a layout-sized ring pushed
      // the name down and overflowed the seat cell).
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: OverflowBox(
            maxWidth: widget.size * 1.2,
            maxHeight: widget.size * 1.2,
            child: Center(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, _) {
                  final level = widget.level.clamp(0.0, 1.0);
                  final t = (_ctrl.value * 0.45 + level * 0.55).clamp(0.0, 1.0);
                  final size = widget.size * (0.92 + t * 0.14);
                  return Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Color.lerp(
                          const Color(0xFFFFC107),
                          const Color(0xFFFFE082),
                          t,
                        )!.withValues(alpha: 0.75 + t * 0.25),
                        width: 3.2 + t * 1.4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(
                            0xFFFFB300,
                          ).withValues(alpha: 0.55 + t * 0.35),
                          blurRadius: 14 + t * 10,
                          spreadRadius: 1.5 + t * 1.5,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Ayome emoji panel: dark sheet with emoji / heart tabs, a
/// Recently row and an All Emojis grid of big animated emojis.
/// Picking keeps the panel open (Ayome behaviour): every tap
/// shows the emoji big on the seat frame and as a big emoji
/// chat card for everyone in the room.
class _EmojiPanel extends StatefulWidget {
  final AppState state;
  const _EmojiPanel({required this.state});

  @override
  State<_EmojiPanel> createState() => _EmojiPanelState();
}

class _EmojiPanelState extends State<_EmojiPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobble;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _wobble = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  void _pick(String emoji) {
    HapticFeedback.selectionClick();
    final future = widget.state.sendEmojiReaction(emoji);
    // Recently row refreshes at once; the panel stays open.
    setState(() {});
    future.then((error) {
      if (error != null && mounted) {
        AppPopup.show(context, error);
      }
    });
  }

  Widget _tabButton(String emoji, int tab) {
    final selected = _tab == tab;
    return GestureDetector(
      onTap: () => setState(() => _tab = tab),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 7),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? AppTheme.selection : Colors.transparent,
              width: 2.5,
            ),
          ),
        ),
        child: Opacity(
          opacity: selected ? 1 : 0.55,
          child: Text(emoji, style: const TextStyle(fontSize: 26)),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 8),
    child: Text(
      text,
      style: AppTheme.body(
        14,
        weight: FontWeight.w600,
        color: Colors.white.withValues(alpha: 0.75),
      ),
    ),
  );

  Widget _grid(List<String> emojis) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        childAspectRatio: 1.05,
      ),
      itemCount: emojis.length,
      itemBuilder: (_, i) => InkWell(
        onTap: () => _pick(emojis[i]),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedBuilder(
          animation: _wobble,
          builder: (_, child) {
            // Each emoji gently bounces and tilts on its own
            // phase, like the animated Ayome panel emojis.
            final phase = (_wobble.value + i * 0.13) % 1.0;
            final wave = sin(phase * pi * 2);
            return Transform.translate(
              offset: Offset(0, wave * 2.5),
              child: Transform.rotate(
                angle: wave * 0.07,
                child: Transform.scale(scale: 1 + wave * 0.06, child: child),
              ),
            );
          },
          child: Center(
            child: Text(
              emojis[i],
              style: const TextStyle(
                fontSize: 52,
                height: 1.1,
                shadows: [
                  Shadow(
                    color: Color(0x66000000),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final recent = EmojiReactions.recentlyUsed;
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.54,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D22),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Row(
                children: [
                  _tabButton('😀', 0),
                  _tabButton('❤️', 1),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.keyboard_arrow_down,
                      color: Colors.white.withValues(alpha: 0.7),
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: _tab == 1
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label('Love'),
                          _grid(EmojiReactions.categories['Love']!),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (recent.isNotEmpty) ...[
                            _label('Recently'),
                            _grid(recent),
                          ],
                          _label('All Emojis'),
                          _grid(EmojiReactions.all),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Big emoji inside a room chat card (Ayome): the picked emoji
/// pops in large under the sender name and tags.
class _BigChatEmoji extends StatelessWidget {
  final String emoji;
  const _BigChatEmoji({required this.emoji});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 480),
      curve: Curves.elasticOut,
      builder: (_, scale, child) => Transform.scale(
        scale: scale,
        alignment: Alignment.centerLeft,
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          emoji,
          style: const TextStyle(
            fontSize: 48,
            height: 1.1,
            shadows: [
              Shadow(
                color: Color(0x66000000),
                offset: Offset(0, 3),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Seat emoji: the picked emoji fills the DP inside the seat
/// frame, big and animated, Ayome-style. No white circle behind
/// it, so the frame ring stays visible around the emoji face.
class _ReactionBubble extends StatefulWidget {
  final String emoji;
  final DateTime at;
  final double size;
  const _ReactionBubble({
    super.key,
    required this.emoji,
    required this.at,
    required this.size,
  });

  @override
  State<_ReactionBubble> createState() => _ReactionBubbleState();
}

class _ReactionBubbleState extends State<_ReactionBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final DateTime _shownAt;
  Timer? _hideTimer;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _shownAt = DateTime.now();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    final remaining =
        EmojiReactions.visibleFor - DateTime.now().difference(widget.at);
    if (remaining <= Duration.zero) {
      _hidden = true;
    } else {
      _hideTimer = Timer(remaining, () {
        if (mounted) setState(() => _hidden = true);
      });
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    // widget.size is the DP circle diameter (not the crown
    // frame). The emoji box is a square at 110% of the DP --
    // the glyph ink is ~0.85-0.95em, so the face itself lands
    // at ~100% of the DP -- centred on the DP by the parent
    // Stack. OverflowBox keeps that exact size even when the
    // seat box is shorter (gift total showing), and transforms
    // never affect layout, so seat/name/neighbours stay put.
    return IgnorePointer(
      child: OverflowBox(
        maxWidth: widget.size * 1.10,
        maxHeight: widget.size * 1.10,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final popT =
                (DateTime.now().difference(_shownAt).inMilliseconds / 520)
                    .clamp(0.0, 1.0);
            final pop = Curves.elasticOut.transform(popT);
            final wave = sin(_controller.value * pi * 2);
            // Rotate/scale about the centre only -- no translate,
            // so the emoji never drifts off the DP centre.
            return Transform.rotate(
              angle: wave * 0.05,
              child: Transform.scale(
                // Cap at 1.0 so the elastic pop never grows the
                // emoji past its 110%-of-DP box.
                scale: min(1.0, (0.3 + 0.7 * pop) * (1 + wave * 0.03)),
                child: child,
              ),
            );
          },
          child: SizedBox(
            width: widget.size * 1.10,
            height: widget.size * 1.10,
            child: Center(
              child: Text(
                widget.emoji,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontSize: widget.size * 1.10,
                  height: 1.0,
                  shadows: const [
                    Shadow(
                      color: Color(0x80000000),
                      offset: Offset(0, 3),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlowPulse extends StatefulWidget {
  final Widget child;
  const _GlowPulse({required this.child});
  @override
  State<_GlowPulse> createState() => _GlowPulseState();
}

class _GlowPulseState extends State<_GlowPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: 0.82 + Curves.easeInOut.transform(_ctrl.value) * 0.18,
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _HostGlow extends StatelessWidget {
  final Widget child;
  const _HostGlow({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC107).withValues(alpha: 0.55),
            blurRadius: 16,
            spreadRadius: 2,
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Ayome-style swipe-to-reply: drag a chat card left-to-right, the
/// card moves with the finger revealing a reply icon, and releasing
/// past the threshold opens the reply composer. Horizontal drags
/// only, so vertical chat scrolling and card taps still work.
class _SwipeToReply extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;
  const _SwipeToReply({required this.child, required this.onReply});

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply>
    with SingleTickerProviderStateMixin {
  static const double _threshold = 56;
  static const double _maxDrag = 84;
  double _dx = 0;
  late final AnimationController _back = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Animation<double>? _backAnim;

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _animateBack() {
    _backAnim = Tween<double>(
      begin: _dx,
      end: 0,
    ).animate(CurvedAnimation(parent: _back, curve: Curves.easeOutCubic));
    _backAnim!.addListener(() {
      if (mounted) setState(() => _dx = _backAnim!.value);
    });
    _back.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_dx / _threshold).clamp(0.0, 1.0);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (details) {
        _back.stop();
        setState(() {
          _dx = (_dx + details.delta.dx).clamp(0.0, _maxDrag);
        });
      },
      onHorizontalDragEnd: (details) {
        final fling = details.primaryVelocity ?? 0;
        if (_dx >= _threshold || (fling > 500 && _dx > 24)) {
          widget.onReply();
        }
        _animateBack();
      },
      onHorizontalDragCancel: _animateBack,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (_dx > 2)
            Positioned(
              left: 2,
              top: 0,
              bottom: 6,
              child: Center(
                child: Opacity(
                  opacity: progress,
                  child: Transform.scale(
                    scale: 0.7 + 0.3 * progress,
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFC107), Color(0xFFFF8F00)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(
                              0xFFFF8F00,
                            ).withValues(alpha: 0.45 * progress),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.reply,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Transform.translate(offset: Offset(_dx, 0), child: widget.child),
        ],
      ),
    );
  }
}

/// Ayome gift total under the recipient's seat: a gift box icon
/// and the running total for this room session (600, then 1.6k
/// after another 1000). No "Sending" word. It stays while the
/// recipient stays in the room; leaving and re-entering starts
/// again from the next gift.
class _GiftSeatBadge extends StatefulWidget {
  final int totalCoins;
  final double maxWidth;
  const _GiftSeatBadge({
    super.key,
    required this.totalCoins,
    required this.maxWidth,
  });

  @override
  State<_GiftSeatBadge> createState() => _GiftSeatBadgeState();
}

class _GiftSeatBadgeState extends State<_GiftSeatBadge>
    with SingleTickerProviderStateMixin {
  Timer? _settle;
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    _settle = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      _pulse.stop();
      _pulse.value = 0.5;
    });
  }

  @override
  void dispose() {
    _settle?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.72, end: 1),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutBack,
        builder: (_, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (_, child) {
            final t = Curves.easeInOut.transform(_pulse.value);
            return Container(
              constraints: BoxConstraints(maxWidth: widget.maxWidth),
              height: 21,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xE63B1030), Color(0xE65C2A08)],
                ),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFFFC107), width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: const Color(
                      0xFFEC4899,
                    ).withValues(alpha: 0.45 + 0.35 * t),
                    blurRadius: 10 + 8 * t,
                    spreadRadius: 1 + t,
                  ),
                ],
              ),
              child: child,
            );
          },
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.card_giftcard,
                  size: 15,
                  color: Color(0xFFFFD54F),
                ),
                const SizedBox(width: 3),
                Text(
                  AppState.formatGiftAmount(widget.totalCoins),
                  maxLines: 1,
                  style: AppTheme.body(
                    11,
                    weight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Centre popup when a gift is sent: only the gift itself
/// (Lion gift shows the Lion, flower shows flower, heart shows
/// heart) with no card, chip or background behind it. Sender and
/// amount stay as one small clean line under the gift. A new gift
/// replaces the old popup (counter key), never stacks chips.
class _GiftCentrePopup extends StatefulWidget {
  final ChatMessage gift;
  const _GiftCentrePopup({super.key, required this.gift});

  @override
  State<_GiftCentrePopup> createState() => _GiftCentrePopupState();
}

class _GiftCentrePopupState extends State<_GiftCentrePopup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gift = widget.gift;
    var giftName = gift.giftName;
    var quantity = gift.giftQuantity;
    if (giftName.isEmpty) {
      final match = RegExp(
        r'^sent (.+) x(\d+) to ',
      ).firstMatch(gift.text.trim());
      giftName = match?.group(1) ?? 'Gift';
      quantity = int.tryParse(match?.group(2) ?? '') ?? 1;
    }
    if (quantity < 1) quantity = 1;
    final state = context.watch<AppState>();
    final live = state.gifts
        .where(
          (g) =>
              (gift.giftId.isNotEmpty && g.id == gift.giftId) ||
              g.name.toLowerCase() == giftName.toLowerCase(),
        )
        .firstOrNull;
    final item =
        live ??
        (gift.giftMediaUrl.isNotEmpty
            ? GiftModel(
                id: gift.giftId,
                name: giftName,
                icon: 'gift',
                price: 0,
                category: 'New',
                mediaUrl: gift.giftMediaUrl,
                mediaType: gift.giftMediaType,
                animation: gift.giftAnimation,
                isCustom: true,
              )
            : EconomyCatalog.gifts
                  .where(
                    (g) => g.name.toLowerCase() == giftName.toLowerCase(),
                  )
                  .firstOrNull);
    final coins = AppState.giftCoinsOf(gift);
    final who = gift.recipientName.isEmpty
        ? gift.sender
        : '${gift.sender} sent to ${gift.recipientName}';
    final detail = [
      who,
      if (quantity > 1) 'x$quantity',
      if (coins > 0) '${AppState.formatGiftAmount(coins)} coins',
    ].join('  \u2022  ');
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(
        scale: scale,
        child: Opacity(opacity: scale.clamp(0.0, 1.0), child: child),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, _) {
              final t = Curves.easeInOut.transform(_pulse.value);
              final animation = item?.animation ?? 'none';
              // Panel-chosen animation: pop scales, float rises,
              // sparkle adds star sparkles around the gift.
              final scale = animation == 'pop'
                  ? 1 + 0.16 * t
                  : 1 + 0.045 * t;
              final dy = animation == 'float' ? -14 * t : 0.0;
              return Transform.translate(
                offset: Offset(0, dy),
                child: Transform.scale(
                  scale: scale,
                  // Only the actual gift art, never a generic
                  // gift-box icon (Haroon photo 24 Dec). A video
                  // gift plays its video here.
                  child: item == null
                      ? const SizedBox.shrink()
                      : Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            item.isVideo
                                ? _CustomGiftVideo(
                                    key: ValueKey('giftvideo_${item.id}'),
                                    url: item.mediaUrl,
                                    size: 190,
                                  )
                                : GiftArt(gift: item, size: 190),
                            if (animation == 'sparkle') ...[
                              Positioned(
                                left: -8,
                                top: 12,
                                child: Icon(
                                  Icons.auto_awesome,
                                  size: 26 + 8 * t,
                                  color: const Color(0xFFFFD54F),
                                ),
                              ),
                              Positioned(
                                right: -8,
                                bottom: 18,
                                child: Icon(
                                  Icons.auto_awesome,
                                  size: 22 + 8 * (1 - t),
                                  color: const Color(0xFFFF8FAB),
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style:
                  AppTheme.body(
                    13,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ).copyWith(
                    shadows: const [
                      Shadow(color: Colors.black87, blurRadius: 6),
                      Shadow(color: Colors.black54, blurRadius: 12),
                    ],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Global big-gift marquee at the top of every room: sender DP and
/// name, gift art, recipient name/ID and the room it happened in.
/// The text runs across (marquee), tap joins that room, and it
/// hides itself after a few seconds.
class _GlobalGiftMarquee extends StatefulWidget {
  final GlobalGiftBanner banner;
  final VoidCallback onTap;
  const _GlobalGiftMarquee({
    super.key,
    required this.banner,
    required this.onTap,
  });

  @override
  State<_GlobalGiftMarquee> createState() => _GlobalGiftMarqueeState();
}

class _GlobalGiftMarqueeState extends State<_GlobalGiftMarquee>
    with SingleTickerProviderStateMixin {
  bool _visible = true;
  Timer? _hide;
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..forward();

  @override
  void initState() {
    super.initState();
    _hide = Timer(const Duration(seconds: 8), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final b = widget.banner;
    final gift =
        context
            .watch<AppState>()
            .gifts
            .where((g) => g.id == b.giftId || g.name == b.giftName)
            .firstOrNull ??
        EconomyCatalog.gifts
            .where((g) => g.id == b.giftId || g.name == b.giftName)
            .firstOrNull;
    final recipient = b.recipientZomeoId.isEmpty
        ? b.recipientName
        : '${b.recipientName} (ID ${b.recipientZomeoId})';
    final roomLabel = b.roomNumber.isEmpty
        ? b.roomName
        : '${b.roomName} • Room ${b.roomNumber}';
    final text =
        '${b.senderName} sent ${b.giftName} x${b.quantity} '
        '(${b.coins} coins) to $recipient in $roomLabel   •   '
        '${b.senderName} sent ${b.giftName} x${b.quantity} '
        '(${b.coins} coins) to $recipient in $roomLabel';
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7A1030), Color(0xFF2A0652), Color(0xFF7A1030)],
            ),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFFFC107), width: 1.8),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFC107).withValues(alpha: 0.45),
                blurRadius: 14,
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFFFD54F),
                    width: 1.6,
                  ),
                  image: CloudinaryService.isValidAvatarUrl(b.senderAvatarUrl)
                      ? DecorationImage(
                          image: NetworkImage(b.senderAvatarUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: CloudinaryService.isValidAvatarUrl(b.senderAvatarUrl)
                    ? null
                    : Text(
                        b.senderName.isEmpty
                            ? '?'
                            : b.senderName.characters.first.toUpperCase(),
                        style: AppTheme.body(
                          14,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
              ),
              const SizedBox(width: 6),
              if (gift != null)
                GiftArt(gift: gift, size: 34)
              else
                const Icon(
                  Icons.card_giftcard,
                  size: 28,
                  color: Color(0xFFFFD54F),
                ),
              const SizedBox(width: 6),
              Expanded(
                child: ClipRect(
                  child: AnimatedBuilder(
                    animation: _run,
                    builder: (_, child) {
                      final t = Curves.easeInOut.transform(_run.value);
                      return Transform.translate(
                        offset: Offset(60 - 420 * t, 0),
                        child: child,
                      );
                    },
                    child: Text(
                      text,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w800,
                        color: const Color(0xFFFFE082),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.arrow_forward_ios,
                size: 14,
                color: Color(0xFFFFD54F),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gift flying from the sender's mic to the recipient's mic on
/// every combo tap: curved path, wiggling as it goes, growing
/// then settling on the recipient seat.
class _GiftComboFly extends StatefulWidget {
  final GiftModel gift;
  final Offset start;
  final Offset end;
  final VoidCallback onDone;
  const _GiftComboFly({
    super.key,
    required this.gift,
    required this.start,
    required this.end,
    required this.onDone,
  });

  @override
  State<_GiftComboFly> createState() => _GiftComboFlyState();
}

class _GiftComboFlyState extends State<_GiftComboFly>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_done) {
        _done = true;
        widget.onDone();
      }
    });
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = Curves.easeInOut.transform(_c.value);
        final pos = Offset.lerp(widget.start, widget.end, t)!;
        final arc = -72 * sin(pi * t);
        final wiggle = sin(t * pi * 6) * 11 * (1 - t);
        final scale = 0.65 + 0.75 * sin(pi * (0.15 + 0.7 * t));
        return Positioned(
          left: pos.dx + wiggle - 30,
          top: pos.dy + arc - 30,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: sin(t * pi * 5) * 0.32,
              child: Transform.scale(
                scale: scale,
                child: GiftArt(gift: widget.gift, size: 60),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Big milestone number flashing centre-screen at combo x10
/// (green), x20 (gold), x30/x50 (blue), like the reference video.
class _ComboMilestone extends StatelessWidget {
  final int count;
  const _ComboMilestone({super.key, required this.count});

  @override
  Widget build(BuildContext context) {
    final color = switch (count) {
      10 => const Color(0xFF22C55E),
      20 => const Color(0xFFFFC107),
      _ => const Color(0xFF38BDF8),
    };
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.4, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: 110,
          fontWeight: FontWeight.w900,
          color: color,
          shadows: [
            Shadow(color: color.withValues(alpha: 0.8), blurRadius: 34),
            const Shadow(color: Colors.black87, blurRadius: 10),
          ],
        ),
      ),
    );
  }
}


/// Short custom-gift video in the centre popup: muted,
/// looping, exact uploaded media. Falls back to the poster
/// frame while loading or if playback fails.
class _CustomGiftVideo extends StatefulWidget {
  final String url;
  final double size;

  const _CustomGiftVideo({super.key, required this.url, required this.size});

  @override
  State<_CustomGiftVideo> createState() => _CustomGiftVideoState();
}

class _CustomGiftVideoState extends State<_CustomGiftVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
    );
    _controller = controller;
    controller
        .initialize()
        .then((_) async {
          if (!mounted) return;
          await controller.setLooping(true);
          await controller.setVolume(0);
          await controller.play();
          if (mounted) setState(() {});
        })
        .catchError((Object _) {
          if (mounted) setState(() => _failed = true);
        });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || controller == null || !controller.value.isInitialized) {
      return Image.network(
        CloudinaryService.videoPosterUrl(widget.url),
        width: widget.size,
        height: widget.size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.card_giftcard,
          size: widget.size * 0.6,
          color: const Color(0xFFFFD54F),
        ),
      );
    }
    final aspect = controller.value.aspectRatio <= 0
        ? 1.0
        : controller.value.aspectRatio;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Center(
        child: AspectRatio(
          aspectRatio: aspect,
          child: VideoPlayer(controller),
        ),
      ),
    );
  }
}
