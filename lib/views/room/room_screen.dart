import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/economy_catalog.dart';
import '../../models/app_user.dart';
import '../../models/private_chat.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../services/voice_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/decoration_frame.dart';
import '../../widgets/gold_button.dart';
import '../games/game_center_screen.dart';
import '../host/host_center_screen.dart';
import '../messages/chat_screen.dart';
import '../messages/notifications_screen.dart';
import '../profile/upload_room_theme_screen.dart';
import '../profile/user_profile_screen.dart';
import 'gift_sheet.dart';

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
  String _chatTab = 'All';
  String? _entranceName;
  String? _entranceVehicleId;
  String? _entranceMicWaveId;
  String? _entranceFrameId;
  String? _entranceAvatarUrl;
  int _lastChatLength = -1;
  int _seenEntranceCounter = 0;
  Timer? _entranceTimer;

  static const List<List<Color>> _bgGradients = [
    [Color(0xFF4A0E2E), Color(0xFF8E1B46), Color(0xFF2A0A3D)],
    [Color(0xFF0F1B3D), Color(0xFF1E3A7A), Color(0xFF0A1230)],
    [Color(0xFF3D0F24), Color(0xFF7A1E46), Color(0xFF240A18)],
    [Color(0xFF0A2E22), Color(0xFF1F6B4A), Color(0xFF06231A)],
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      _seenEntranceCounter = state.entranceCounter;
    });
  }

  void _showEntrance(
    String name, {
    String vehicleId = '',
    String micWaveId = '',
    String frameId = '',
    String avatarUrl = '',
  }) {
    _entranceTimer?.cancel();
    setState(() {
      _entranceName = name;
      _entranceVehicleId = vehicleId;
      _entranceMicWaveId = micWaveId;
      _entranceFrameId = frameId;
      _entranceAvatarUrl = avatarUrl;
    });
    _entranceTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _entranceName = null;
          _entranceVehicleId = null;
          _entranceMicWaveId = null;
          _entranceFrameId = null;
          _entranceAvatarUrl = null;
        });
      }
    });
  }

  void _leaveOrMinimiseSheet(BuildContext context, AppState state) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.keyboard_arrow_down,
                  color: AppTheme.gold,
                ),
                title: Text('Minimise room', style: AppTheme.body(15)),
                subtitle: Text(
                  'Voice keeps playing in the mini room bar',
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  state.minimiseRoom();
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: AppTheme.err),
                title: Text(
                  'Leave room',
                  style: AppTheme.body(15, color: AppTheme.err),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  state.leaveRoom();
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.close, color: AppTheme.muted),
                title: Text('Cancel', style: AppTheme.body(15)),
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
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
    final room = state.currentRoom;
    if (room == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: Text('No room open', style: AppTheme.display(16))),
      );
    }
    final host = room.isReal
        ? AppUser(
            id: room.hostUid.hashCode.abs() % 100000,
            uid: room.hostUid,
            name: room.hostName,
            level: room.hostLevel,
            country: room.hostCountry,
            bio: '',
          )
        : state.userById(room.hostId);
    final bg =
        _bgGradients[(room.isReal ? room.themeIndex : state.roomBg) %
            _bgGradients.length];
    final isHost = room.isReal
        ? room.hostUid == state.authUid
        : room.hostId == 0;
    final occupied = state.seats.where((s) => s != null).length;
    final isEmptyRoom = isHost && occupied == 0 && state.micIndex < 0;
    if (state.entranceCounter != _seenEntranceCounter) {
      _seenEntranceCounter = state.entranceCounter;
      final entranceName = state.lastEntranceName;
      if (entranceName != null && state.entryEffectOn) {
        final vehicle = state.lastEntranceVehicleId;
        final micWave = state.lastEntranceMicWaveId;
        final frame = state.lastEntranceFrameId;
        final avatar = state.lastEntranceAvatarUrl;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            _showEntrance(
              entranceName,
              vehicleId: vehicle,
              micWaveId: micWave,
              frameId: frame,
              avatarUrl: avatar,
            );
          }
        });
      }
    }
    final latestGift = state.giftEffectOn ? state.latestGiftMessage : null;
    final latestGiftParsed = latestGift == null
        ? null
        : AppState.parseGiftText(latestGift.text);
    final broadcastText = state.announcement.trim().isNotEmpty
        ? state.announcement.trim()
        : latestGift == null
        ? null
        : '${latestGift.sender} ${latestGift.text}';
    if (state.roomChat.length != _lastChatLength) {
      final firstLoad = _lastChatLength < 0;
      _lastChatLength = state.roomChat.length;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scrollCtrl.hasClients) return;
        final position = _scrollCtrl.position;
        final nearBottom = position.maxScrollExtent - position.pixels < 160;
        if (firstLoad || nearBottom) {
          _scrollCtrl.jumpTo(position.maxScrollExtent);
        }
      });
    }
    final chat = _chatTab == 'Chat'
        ? state.roomChat.where((m) => !m.isSystem).toList()
        : state.roomChat;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bg,
          ),
          image: CloudinaryService.isValidAvatarUrl(room.themeImageUrl)
              ? DecorationImage(
                  image: NetworkImage(room.themeImageUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.45),
                    BlendMode.darken,
                  ),
                )
              : null,
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 120,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 260,
                    height: 160,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF7B5CFF).withValues(alpha: 0.35),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -40,
                left: 24,
                child: Transform.rotate(
                  angle: 0.35,
                  child: Container(
                    width: 70,
                    height: 300,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.16),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: -40,
                right: 24,
                child: Transform.rotate(
                  angle: -0.35,
                  child: Container(
                    width: 70,
                    height: 300,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.16),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                          onPressed: () =>
                              _leaveOrMinimiseSheet(context, state),
                        ),
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors:
                                  AppTheme.roomGradients[host.id %
                                      AppTheme.roomGradients.length],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            host.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.display(
                                  15,
                                ).copyWith(color: Colors.white),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  children: [
                                    Text(
                                      'Room:${room.id.length > 8 ? room.id.substring(0, 8) : room.id}',
                                      style: AppTheme.body(
                                        11,
                                        weight: FontWeight.w600,
                                        color: AppTheme.gold2,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'Lv ${host.level}',
                                        style: AppTheme.body(
                                          10,
                                          weight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(
                                      Icons.monetization_on,
                                      size: 12,
                                      color: AppTheme.gold2,
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      state.formatCompact(room.coins),
                                      style: AppTheme.body(
                                        11,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.person,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${room.isReal ? (state.roomMembers.isEmpty ? room.online : state.roomMembers.length) : room.online + state.extraOnline}',
                                style: AppTheme.body(
                                  11,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.share_outlined,
                            color: Colors.white,
                          ),
                          onPressed: () => _shareRoom(context, room.id),
                        ),
                        IconButton(
                          tooltip: 'Room menu',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.white,
                          ),
                          onPressed: () => _roomMenu(context, state, isHost),
                        ),
                        IconButton(
                          tooltip: 'Leave room',
                          icon: const Icon(
                            Icons.power_settings_new,
                            color: Colors.white,
                          ),
                          onPressed: () =>
                              _leaveOrMinimiseSheet(context, state),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: state.voiceStatus == VoiceStatus.connected
                                ? AppTheme.ok
                                : state.voiceStatus ==
                                          VoiceStatus.permissionDenied ||
                                      state.voiceStatus == VoiceStatus.error ||
                                      state.voiceStatus == VoiceStatus.limit
                                ? AppTheme.err
                                : AppTheme.gold2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              state.voiceStatus == VoiceStatus.muted
                                  ? Icons.mic_off
                                  : Icons.graphic_eq,
                              size: 14,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                state.voiceError ??
                                    VoiceService.statusLabel(state.voiceStatus),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.body(
                                  11,
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: state.voiceSpeakerOn
                                  ? 'Speaker on. Tap for earpiece'
                                  : 'Earpiece. Tap for speaker',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              icon: Icon(
                                state.voiceSpeakerOn
                                    ? Icons.volume_up
                                    : Icons.headphones,
                                size: 16,
                                color: Colors.white,
                              ),
                              onPressed: () => state.toggleSpeaker(),
                            ),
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
                  if (!isEmptyRoom) ...[
                    if (latestGift != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFF3D2503),
                                Color(0xFF8A5A00),
                                Color(0xFF3D2503),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFFFD54F),
                              width: 2,
                            ),
                            boxShadow: AppTheme.cardShadow,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.emoji_events,
                                size: 16,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  latestGiftParsed == null
                                      ? '${latestGift.sender} ${latestGift.text}'
                                      : '${latestGift.sender} sent a gift to ${latestGiftParsed.$1}  ',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    12,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.monetization_on,
                                size: 14,
                                color: Colors.white,
                              ),
                              Text(
                                latestGiftParsed == null
                                    ? ''
                                    : ' ${latestGiftParsed.$2}',
                                style: AppTheme.body(
                                  12,
                                  weight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (_entranceName != null)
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
                                    backgroundColor: Colors.white,
                                    backgroundImage:
                                        (_entranceAvatarUrl ?? '').isEmpty
                                        ? null
                                        : NetworkImage(_entranceAvatarUrl!),
                                    child: (_entranceAvatarUrl ?? '').isEmpty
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
                              if ((_entranceMicWaveId ?? '').isNotEmpty) ...[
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
                    Flexible(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 5,
                                  mainAxisSpacing: 10,
                                  crossAxisSpacing: 2,
                                  childAspectRatio: 0.58,
                                ),
                            itemCount: 12,
                            itemBuilder: (_, i) => _seat(context, state, i),
                          ),
                        ),
                      ),
                    ),
                  ] else
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                                width: 2,
                              ),
                              gradient: RadialGradient(
                                colors: [
                                  const Color(
                                    0xFF7B5CFF,
                                  ).withValues(alpha: 0.4),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                            child: const Icon(
                              Icons.mic,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Room ID:${room.id.length > 8 ? room.id.substring(0, 8) : room.id}',
                            style: AppTheme.display(
                              16,
                            ).copyWith(color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${state.formatNumber(room.coins)} gift coins  •  Take a seat to start the show',
                            style: AppTheme.body(
                              13,
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () {
                              state.takeSeat(0);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Taking the mic - allow microphone if asked',
                                  ),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.gold,
                              foregroundColor: AppTheme.darkText,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            child: Text(
                              'Take the mic',
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w800,
                                color: AppTheme.darkText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!isEmptyRoom) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        children: [
                          _chatTabBtn('All'),
                          const SizedBox(width: 16),
                          _chatTabBtn('Chat'),
                          const Spacer(),
                          Flexible(
                            child: InkWell(
                              onTap: () {
                                state.sendRoomChat('Welcome everyone!');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Welcome message sent'),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF4A90E2),
                                      Color(0xFF2E5AAC),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.celebration,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Welcome everyone!',
                                        style: AppTheme.body(
                                          12,
                                          weight: FontWeight.w800,
                                          color: Colors.white,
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
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                        itemCount:
                            chat.length + (broadcastText == null ? 0 : 1),
                        itemBuilder: (_, i) {
                          if (broadcastText != null && i == 0) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      gradient: AppTheme.goldGradient,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      'Z',
                                      style: AppTheme.display(
                                        14,
                                      ).copyWith(color: AppTheme.darkText),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      broadcastText,
                                      style: AppTheme.body(
                                        12,
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final m = chat[broadcastText == null ? i : i - 1];
                          if (m.isSystem) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Center(
                                child: Text(
                                  m.text,
                                  style: AppTheme.body(
                                    12,
                                    color: Colors.white.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                            );
                          }
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: RichText(
                              text: TextSpan(
                                style: AppTheme.body(13, color: Colors.white),
                                children: [
                                  TextSpan(
                                    text: '${m.sender} ',
                                    style: AppTheme.body(
                                      13,
                                      weight: FontWeight.w800,
                                      color: m.isGift
                                          ? AppTheme.gold2
                                          : AppTheme.gold2,
                                    ),
                                  ),
                                  TextSpan(text: m.text),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  if (_showInput)
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        border: Border(
                          top: BorderSide(
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: TextField(
                                controller: _chatCtrl,
                                focusNode: _inputFocus,
                                decoration: InputDecoration(
                                  hintText: 'Say hi~',
                                  hintStyle: AppTheme.body(
                                    14,
                                    color: AppTheme.muted,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                ),
                                onSubmitted: (_) => _send(state),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: AppTheme.goldGradient,
                              shape: BoxShape.circle,
                            ),
                            child: IconButton(
                              icon: const Icon(
                                Icons.send,
                                size: 18,
                                color: AppTheme.darkText,
                              ),
                              onPressed: () => _send(state),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              state.micIndex >= 0 && !state.muted
                                  ? Icons.mic
                                  : Icons.mic_off,
                              size: 20,
                              color: state.micIndex >= 0 && !state.muted
                                  ? AppTheme.gold2
                                  : Colors.white.withValues(alpha: 0.7),
                            ),
                            onPressed: () {
                              state.toggleMic();
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    state.muted ? 'Muted' : 'Mic on',
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  if (!keyboardOpen)
                    Container(
                      padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
                      decoration: const BoxDecoration(
                        color: Colors.transparent,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _bottomAction(
                            Icons.chat_bubble_outline,
                            'Chat',
                            0,
                            () {
                              setState(() => _showInput = !_showInput);
                              if (_showInput) _inputFocus.requestFocus();
                            },
                          ),
                          _bottomAction(
                            state.micIndex >= 0 && !state.muted
                                ? Icons.mic
                                : Icons.mic_off,
                            state.micIndex < 0
                                ? 'Mute'
                                : state.muted
                                ? 'Unmute'
                                : 'Mute',
                            0,
                            () {
                              if (state.micIndex < 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Take a mic seat first to mute or unmute',
                                    ),
                                  ),
                                );
                                return;
                              }
                              state.toggleMic();
                            },
                            enabled: state.micIndex >= 0,
                            showLabel: true,
                            active: state.micIndex >= 0 && !state.muted,
                          ),
                          _bottomAction(
                            Icons.mail_outline,
                            'Inbox',
                            state.unreadNotifications,
                            () => _inboxSheet(context, state),
                          ),
                          InkWell(
                            onTap: () => _toolsSheet(context, state),
                            borderRadius: BorderRadius.circular(28),
                            child: Container(
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.grid_view_rounded,
                                size: 24,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          _bottomAction(
                            Icons.sports_esports,
                            'Games',
                            0,
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const GameCenterScreen(),
                              ),
                            ),
                          ),
                          _bottomAction(
                            Icons.card_giftcard,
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
              if (state.giftFlyText != null)
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: AppTheme.gold),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.card_giftcard,
                          size: 48,
                          color: AppTheme.gold,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          state.giftFlyText!,
                          style: AppTheme.display(
                            16,
                          ).copyWith(color: AppTheme.darkGold),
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
      backgroundColor: Colors.white,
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
      backgroundColor: Colors.white,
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
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Invite sent to ${member.nickname}',
                              ),
                            ),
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
              14,
              weight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 3),
          Container(
            width: 24,
            height: 3,
            decoration: BoxDecoration(
              color: selected ? AppTheme.gold2 : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomAction(
    IconData icon,
    String label,
    int badge,
    VoidCallback onTap, {
    bool enabled = true,
    bool showLabel = false,
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(
                          colors: [Color(0xFF22C55E), Color(0xFF15803D)],
                        )
                      : label == 'Gift'
                      ? const LinearGradient(
                          colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
                        )
                      : null,
                  color: active || label == 'Gift'
                      ? null
                      : Colors.black.withValues(alpha: enabled ? 0.35 : 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: Colors.white.withValues(alpha: enabled ? 1 : 0.45),
                ),
              ),
              if (badge > 0)
                Positioned(
                  right: -8,
                  top: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.err,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badge',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (label == 'Games' || showLabel) ...[
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: AppTheme.body(
                10,
                weight: FontWeight.w800,
                color: label == 'Games'
                    ? const Color(0xFFFFD54F)
                    : Colors.white.withValues(alpha: enabled ? 0.95 : 0.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _seat(BuildContext context, AppState state, int i) {
    final user = state.seats[i];
    final locked = state.seatLocked[i];
    final topSeat = i < 5;
    final speaking = user != null && state.speakingUids.contains(user.uid);
    final hasMicWave = user != null && user.equippedMicWaveId.isNotEmpty;
    final showWave = hasMicWave && speaking;
    Widget avatarCore;
    if (locked) {
      avatarCore = Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
        ),
        child: const Icon(Icons.lock, size: 18, color: Colors.white70),
      );
    } else if (user == null) {
      avatarCore = Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(
            color: topSeat
                ? AppTheme.gold2.withValues(alpha: 0.8)
                : Colors.white.withValues(alpha: 0.35),
            width: topSeat ? 2 : 1.5,
          ),
        ),
        child: const Icon(Icons.mic, size: 20, color: Colors.white70),
      );
    } else {
      avatarCore = AvatarWidget(user: user, size: 36, framed: true);
      if (user.equippedFrameId.isEmpty || speaking) {
        avatarCore = Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: speaking
                  ? AppTheme.ok
                  : topSeat
                  ? AppTheme.gold2
                  : Colors.white.withValues(alpha: 0.5),
              width: speaking || topSeat ? 2.5 : 1.5,
            ),
            boxShadow: speaking || topSeat
                ? [
                    BoxShadow(
                      color: (speaking ? AppTheme.ok : AppTheme.gold2)
                          .withValues(alpha: 0.6),
                      blurRadius: 10,
                    ),
                  ]
                : null,
          ),
          child: avatarCore,
        );
      }
    }
    final decorated = user != null && user.equippedSeatFrameId.isNotEmpty
        ? SeatDecoration(
            seatFrameId: user.equippedSeatFrameId,
            speaking: speaking,
            child: avatarCore,
          )
        : SizedBox(width: 56, height: 52, child: Center(child: avatarCore));
    return GestureDetector(
      onTap: () => _seatSheet(context, state, i),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (showWave)
                Positioned.fill(
                  child: MicWaveRings(
                    micWaveId: user.equippedMicWaveId,
                    speaking: speaking,
                  ),
                ),
              decorated,
              if (showWave)
                Positioned(
                  bottom: -1,
                  child: MicWaveDecoration(
                    micWaveId: user.equippedMicWaveId,
                    speaking: speaking,
                    width: 44,
                    height: 13,
                  ),
                ),
            ],
          ),
          if (user != null)
            _SeatMicBadge(
              muted: user.muted,
              speaking: speaking && !user.muted,
              level: state.speakingLevels[user.uid] ?? 0,
            )
          else
            const SizedBox(height: 18),
          Text(
            locked
                ? 'Locked'
                : user == null
                ? 'NO.${i + 1}'
                : user.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(
              11,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          if (user != null)
            Text(
              'Lv ${user.level}',
              maxLines: 1,
              style: AppTheme.body(9, color: AppTheme.gold2),
            ),
        ],
      ),
    );
  }

  void _send(AppState state) {
    state.sendRoomChat(_chatCtrl.text);
    _chatCtrl.clear();
  }

  void _inboxSheet(BuildContext context, AppState state) {
    final profile = state.myProfile;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                        'Zomeo Team',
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
    final tools = [
      {'icon': Icons.card_giftcard, 'label': 'Lucky bag'},
      {'icon': Icons.casino, 'label': '777'},
      {'icon': Icons.grid_4x4, 'label': 'Dice'},
      {'icon': Icons.front_hand, 'label': 'Mora'},
      {'icon': Icons.receipt_long, 'label': 'Gift record'},
      {'icon': Icons.bar_chart, 'label': 'Host data'},
      {'icon': Icons.video_call, 'label': 'Share Video'},
      {'icon': Icons.cleaning_services, 'label': 'Clear Chat'},
      {'icon': Icons.volume_up, 'label': 'Speaker'},
      {'icon': Icons.auto_awesome, 'label': 'Gift effect'},
      {'icon': Icons.login, 'label': 'Entry effect'},
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.build, size: 18, color: AppTheme.gold),
                const SizedBox(width: 8),
                Text('Tools', style: AppTheme.display(18)),
              ],
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 16,
                crossAxisSpacing: 8,
                childAspectRatio: 0.78,
              ),
              itemCount: tools.length,
              itemBuilder: (_, i) {
                final t = tools[i];
                return InkWell(
                  onTap: () =>
                      _toolAction(context, state, t['label'] as String),
                  borderRadius: BorderRadius.circular(12),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.card2,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          t['icon'] as IconData,
                          size: 26,
                          color: AppTheme.gold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        t['label'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.body(11, weight: FontWeight.w600),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _toolAction(BuildContext context, AppState state, String label) {
    Navigator.of(context).pop();
    switch (label) {
      case 'Lucky bag':
        final claimed = state.claimLuckyBag();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              claimed
                  ? 'Lucky Bag opened'
                  : 'Lucky Bag already opened in this room',
            ),
          ),
        );
      case 'Host data':
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const HostCenterScreen()));
      case 'Share Video':
        if (state.currentRoom != null)
          _shareRoom(context, state.currentRoom!.id);
      case 'Clear Chat':
        state.clearRoomChat();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Chat cleared')));
      case 'Speaker':
        state.toggleSpeaker();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.voiceSpeakerOn ? 'Speaker on' : 'Earpiece on'),
          ),
        );
      case 'Gift record':
        _giftRecordSheet(context, state);
      case '777':
      case 'Dice':
      case 'Mora':
        _miniGameSheet(context, state, label);
      case 'Gift effect':
        state.setToggle('giftEffect', !state.giftEffectOn);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.giftEffectOn ? 'Gift effects on' : 'Gift effects off',
            ),
          ),
        );
      case 'Entry effect':
        state.setToggle('entryEffect', !state.entryEffectOn);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              state.entryEffectOn ? 'Entry effects on' : 'Entry effects off',
            ),
          ),
        );
    }
  }

  Future<void> _shareRoom(BuildContext context, String roomId) async {
    await Clipboard.setData(ClipboardData(text: 'https://zomeo.app/r/$roomId'));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Room link copied')));
  }

  void _giftRecordSheet(BuildContext context, AppState state) {
    final gifts = state.transactions
        .where((t) => t.label.startsWith('Gift:'))
        .toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
      backgroundColor: Colors.white,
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
      backgroundColor: Colors.white,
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
                          id: 0,
                          uid: member.uid,
                          name: member.nickname,
                          level: member.level,
                          country: member.country,
                          bio: '',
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
                        AvatarWidget(user: user, size: 38),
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
      backgroundColor: Colors.white,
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
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        ok
                                            ? 'PK started'
                                            : state.backendError ??
                                                  'PK could not start',
                                      ),
                                    ),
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

  void _seatSheet(BuildContext context, AppState state, int i) {
    final user = state.seats[i];
    final locked = state.seatLocked[i];
    final isHost = state.currentRoom?.isReal == true
        ? state.currentRoom!.hostUid == state.authUid
        : state.currentRoom?.hostId == 0;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Taking the mic - allow microphone if asked',
                        ),
                      ),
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
                  title: Text('Send a gift', style: AppTheme.body(14)),
                  onTap: () {
                    Navigator.of(context).pop();
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) =>
                          GiftSheet(targetUid: user.uid, targetName: user.name),
                    );
                  },
                ),
                if (isHost)
                  ListTile(
                    leading: const Icon(Icons.mic_off, color: AppTheme.gold),
                    title: Text(
                      user.muted ? 'Unmute speaker' : 'Mute speaker',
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Removed from mic')),
                      );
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
      backgroundColor: Colors.white,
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
              ListTile(
                leading: const Icon(Icons.image, color: AppTheme.gold),
                title: Text('Upload room theme', style: AppTheme.body(14)),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const UploadRoomThemeScreen(),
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
                  _background(context, state);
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
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          state.roomLocked ? 'Room locked' : 'Room unlocked',
                        ),
                      ),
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Report sent. Thanks for keeping Zomeo safe.',
                          ),
                        ),
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            friendlyErrorText('Report could not send', error),
                          ),
                        ),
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
    final members = state.roomMembers;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
              Text('Members (${members.length})', style: AppTheme.display(16)),
              const SizedBox(height: 8),
              if (members.isEmpty)
                Text(
                  'Members are loading or nobody is online yet.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                )
              else
                ...members.map((member) {
                  final user = AppUser(
                    id: member.uid.hashCode.abs() % 100000,
                    uid: member.uid,
                    name: member.nickname,
                    level: member.level,
                    country: member.country,
                    bio: '',
                    muted: member.muted,
                  );
                  return ListTile(
                    leading: AvatarWidget(user: user, size: 36),
                    title: Text(member.nickname, style: AppTheme.body(14)),
                    trailing: Text(
                      member.role == 'host'
                          ? 'Host'
                          : member.seatIndex >= 0
                          ? 'On mic'
                          : (state.seatRequestByUid[member.uid] ?? -1) >= 0
                          ? 'Requested seat ${(state.seatRequestByUid[member.uid] ?? -1) + 1}'
                          : 'Listening',
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w700,
                        color: member.role == 'host'
                            ? AppTheme.darkGold
                            : AppTheme.muted,
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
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
      backgroundColor: Colors.white,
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
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Announcement updated')),
                      );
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
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
                    selectedColor: AppTheme.gold2,
                    backgroundColor: AppTheme.card2,
                    side: BorderSide(
                      color: selected ? AppTheme.gold : AppTheme.line,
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
