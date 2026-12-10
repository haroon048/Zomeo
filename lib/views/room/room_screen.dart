import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/mock_data.dart';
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
import 'exit_room_screen.dart';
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
  int _winIndex = 0;
  bool _roomMuted = false;
  int _lastChatLength = -1;
  Timer? _winTimer;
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
      _showEntrance(state.me.name, vehicleId: state.me.equippedVehicleId);
    });
    _winTimer = Timer.periodic(const Duration(seconds: 7), (_) {
      if (mounted)
        setState(
          () => _winIndex = (_winIndex + 1) % MockData.winBanners.length,
        );
    });
  }

  void _showEntrance(String name, {String vehicleId = ''}) {
    _entranceTimer?.cancel();
    setState(() {
      _entranceName = name;
      _entranceVehicleId = vehicleId;
    });
    _entranceTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() {
          _entranceName = null;
          _entranceVehicleId = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _chatCtrl.dispose();
    _scrollCtrl.dispose();
    _inputFocus.dispose();
    _winTimer?.cancel();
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
    final win = MockData.winBanners[_winIndex];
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
                        const SizedBox(width: 8),
                        Container(
                          width: 44,
                          height: 44,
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
                                      'Room:${room.id}',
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
                          onPressed: () {
                            state.leaveRoom();
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => const ExitRoomScreen(),
                              ),
                            );
                          },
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
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (!isEmptyRoom) ...[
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
                                'WIN  ${win['name']}  Got ',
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
                              ' ${win['amount']}',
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
                              Flexible(
                                child: Text(
                                  EconomyCatalog.storeItemById(
                                            _entranceVehicleId ?? '',
                                          ) ==
                                          null
                                      ? '☆$_entranceName💕 is coming'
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
                                  childAspectRatio: 0.72,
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
                            'Room ID:${room.id}',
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
                                  content: Text('You are on the mic'),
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
                        itemCount: chat.length + 1,
                        itemBuilder: (_, i) {
                          if (i == 0) {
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
                                      MockData.broadcastMessage,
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
                          final m = chat[i - 1];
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
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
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
                            Icons.mail_outline,
                            'Inbox',
                            9,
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
                                Icons.add,
                                size: 26,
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
    VoidCallback onTap,
  ) {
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
                  gradient: label == 'Gift'
                      ? const LinearGradient(
                          colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
                        )
                      : null,
                  color: label == 'Gift'
                      ? null
                      : Colors.black.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: Colors.white),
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
          if (label == 'Games') ...[
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTheme.body(
                10,
                weight: FontWeight.w800,
                color: const Color(0xFFFFD54F),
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
    final showWave = hasMicWave && (speaking || !user.muted);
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
      if (user.equippedFrameId.isEmpty) {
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
      onTap: () {
        if (user != null) {
          _showEntrance(user.name, vehicleId: user.equippedVehicleId);
        }
        _seatSheet(context, state, i);
      },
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
              if (user != null && user.muted)
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 17,
                    height: 17,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: const Icon(
                      Icons.mic_off,
                      size: 10,
                      color: AppTheme.err,
                    ),
                  ),
                ),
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
          const SizedBox(height: 1),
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
      {'icon': Icons.volume_off, 'label': 'Mute'},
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
      case 'Mute':
        setState(() => _roomMuted = !_roomMuted);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_roomMuted ? 'Room muted' : 'Room unmuted')),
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
    final rival = state.users.firstWhere(
      (u) => u.id != room.hostId,
      orElse: () => state.users.first,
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
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('PK Battle', style: AppTheme.display(18)),
              const SizedBox(height: 6),
              Text(
                'Challenge another room to a gift battle.',
                style: AppTheme.body(13, color: AppTheme.muted),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      AvatarWidget(
                        user: state.userById(room.hostId),
                        size: 56,
                        ring: true,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        state.userById(room.hostId).name,
                        style: AppTheme.body(13, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'VS',
                      style: AppTheme.display(
                        14,
                      ).copyWith(color: AppTheme.darkText),
                    ),
                  ),
                  Column(
                    children: [
                      AvatarWidget(user: rival, size: 56),
                      const SizedBox(height: 6),
                      Text(
                        rival.name,
                        style: AppTheme.body(13, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('PK challenge sent to ${rival.name}'),
                      ),
                    );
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
                  child: Text(
                    'Start PK',
                    style: AppTheme.body(
                      14,
                      weight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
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
              if (locked)
                ListTile(
                  leading: const Icon(Icons.lock, color: AppTheme.gold),
                  title: Text('Unlock seat', style: AppTheme.body(14)),
                  onTap: () {
                    state.toggleSeatLock(i);
                    Navigator.of(context).pop();
                  },
                ),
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
                      const SnackBar(content: Text('You are on the mic')),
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
                ListTile(
                  leading: const Icon(Icons.people, color: AppTheme.gold),
                  title: Text('Invite a friend', style: AppTheme.body(14)),
                  onTap: () {
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Invite sent')),
                    );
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
                    (state.currentRoom?.locked ?? state.roomLocked)
                        ? 'Unlock room'
                        : 'Lock room',
                    style: AppTheme.body(14),
                  ),
                  onTap: () {
                    state.roomLocked =
                        !(state.currentRoom?.locked ?? state.roomLocked);
                    final room = state.currentRoom;
                    if (room != null && room.isReal) {
                      state.roomService.updateRoomSettings(
                        room.id,
                        isLocked: state.roomLocked,
                      );
                    }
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
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const ExitRoomScreen()),
                  );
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
                maxLength: 120,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Announcement'),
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
