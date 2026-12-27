import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_config.dart';
import '../../models/app_user.dart';
import '../../models/chat_message.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../services/relationship_service.dart';
import '../../widgets/live_identity.dart';
import '../profile/user_profile_screen.dart';
import '../room/gift_sheet.dart';
import '../room/room_screen.dart';
import '../../widgets/app_popup.dart';
import '../../widgets/profile_badges.dart';

/// Private chat in the supplied Mini Voice Party gold design:
/// avatar header, pinned Track card, gold own bubbles, dark other
/// bubbles, and gallery/gift/music + "Say hi~" + mic bottom bar.
class ChatScreen extends StatefulWidget {
  final UserProfile profile;
  const ChatScreen({super.key, required this.profile});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  int _seenCount = -1;
  bool _sendingImage = false;
  bool _emojiOpen = false;
  bool _tracking = false;
  int _emojiPage = 0;
  Stream<List<ChatMessage>>? _messagesStream;
  Stream<UserProfile?>? _profileStream;
  String? _profileStreamUid;
  UserProfile? _liveProfile;

  /// Live other-user profile: frame/DP/tier/name follow the
  /// users document, so an equip/unequip or panel removal shows
  /// in this chat at once instead of the snapshot the chat was
  /// opened with.
  UserProfile get _profile => _liveProfile ?? widget.profile;
  String? _messagesKey;
  int _markedReadCount = -1;

  static const _emojis = <String>[
    '😊',
    '😃',
    '😍',
    '🤫',
    '😚',
    '😳',
    '😂',
    '😓',
    '😬',
    '😜',
    '😌',
    '🤭',
    '😉',
    '🥺',
    '😖',
    '😮',
    '😢',
    '🤗',
    '😭',
    '🤣',
    '😱',
    '😡',
    '😎',
    '🥰',
    '😘',
    '😋',
    '😴',
    '🤔',
    '🙄',
    '😏',
    '😇',
    '🥳',
    '😤',
    '😷',
    '🤯',
    '🥵',
    '🥶',
    '😈',
    '👍',
    '👎',
    '🙏',
    '👏',
    '💪',
    '🔥',
    '❤️',
    '💔',
    '💖',
    '🌹',
    '🎁',
    '🎉',
    '⭐',
    '🌙',
    '☀️',
    '🍀',
    '🎵',
    '💯',
    '😀',
    '😁',
    '🙂',
    '🙃',
    '😆',
    '😅',
    '😄',
    '😛',
    '😝',
    '🤑',
    '🤠',
    '🥸',
    '😺',
    '🙈',
    '🙉',
    '🙊',
    '💋',
    '👑',
    '💎',
    '🏆',
    '⚽',
    '🎤',
    '🎧',
    '📸',
    '🌸',
    '🌺',
    '🦋',
    '🐰',
    '🐱',
    '🐶',
    '🍓',
    '🍰',
    '☕',
    '🍕',
    '🚗',
    '✈️',
    '🏠',
    '💰',
    '🪙',
    '🔔',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  AppUser get _otherUser => AppUser(
    id: int.tryParse(_profile.zomeoId) ?? 0,
    uid: _profile.uid,
    name: _profile.nickname,
    level: _profile.level,
    country: _profile.country,
    bio: _profile.bio,
    avatarUrl: _profile.avatarUrl,
    avatarPreset: _profile.avatarPreset,
    equippedFrameId: _profile.equippedFrameId,
    equippedSeatFrameId: _profile.equippedSeatFrameId,
    vipTier: _profile.vipTier,
    svipTier: _profile.svipTier,
    goldenId: _profile.goldenId,
    zomeoId: _profile.zomeoId,
    tags: _profile.tags,
  );

  static const _gold = Color(0xFFFFD66B);
  static const _dark = Color(0xFF3A0A12);
  static const _panel = Color(0xFF3D0E18);

  Widget _goldIcon(String name, double size) => Image.asset(
    'assets/icons/chat-$name.webp',
    width: size,
    height: size,
    filterQuality: FilterQuality.high,
  );

  Widget _chatAvatar(double size) {
    // Equipped frame first, then SVIP, then VIP — whole frame
    // inside the header box, DP clear in its hole. The old
    // clipped plain circle hid every frame in private chat.
    return SizedBox(
      width: size + 16,
      height: size + 16,
      child: Center(
        child: LiveProfileAvatar(
          uid: _profile.uid,
          fallback: _otherUser,
          size: size - 8,
          framed: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.profile.uid;
    if (_profileStream == null || _profileStreamUid != uid) {
      _profileStreamUid = uid;
      _liveProfile = null;
      _profileStream = RelationshipService().profileStream(uid);
    }
    return StreamBuilder<UserProfile?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.data != null) _liveProfile = snapshot.data;
        return _buildWithLiveProfile(context);
      },
    );
  }

  Widget _buildWithLiveProfile(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProfile;
    final blocked = state.blockedUids.contains(_profile.uid);
    final subtitle = _profile.familyId == 'sweet-family'
        ? 'Sweet Family'
        : _profile.zomeoId.isNotEmpty
        ? 'ID: ${_profile.zomeoId}'
        : 'Mini Voice Party';
    return Scaffold(
      backgroundColor: const Color(0xFF200308),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2B050B),
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 72,
        leadingWidth: 52,
        leading: IconButton(
          icon: _goldIcon('caret-left', 26),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: GestureDetector(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => UserProfileScreen(userId: 0, profile: _profile),
            ),
          ),
          child: Row(
            children: [
              _chatAvatar(48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _profile.nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(21).copyWith(color: _gold),
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              13,
                              color: const Color(0xFFD9B8A6),
                            ),
                          ),
                        ),
                        if (_profile.tags.any(
                          (t) => t.trim().toLowerCase() == 'coin reseller',
                        )) ...[
                          const SizedBox(width: 8),
                          const RoleTagPill(
                            label: 'Coin Reseller',
                            height: 18,
                            compact: true,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: _goldIcon('dots-three-vertical', 26),
            color: _panel,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: _gold.withValues(alpha: 0.45)),
            ),
            onSelected: (value) {
              if (me == null) return;
              if (value == 'report') _report(state, me);
              if (value == 'block') _block(state, me);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'report', child: Text('Report')),
              PopupMenuItem(value: 'block', child: Text('Block')),
            ],
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _gold.withValues(alpha: 0.55)),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AppTheme.royalBgAsset,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
          ),
          me == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Sign in to use private chat.',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(14, color: AppTheme.muted),
                    ),
                  ),
                )
              : Column(
                  children: [
                    _profileCard(context, state),
                    Expanded(child: _messageList(state, me)),
                    if (blocked)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        color: const Color(0xFF200308).withValues(alpha: 0.92),
                        child: Text(
                          'You blocked this user. Unblock them from Settings to message again.',
                          textAlign: TextAlign.center,
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      )
                    else
                      _bottomBar(state, me),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _profileCard(BuildContext context, AppState state) {
    final shortId = _profile.zomeoId.isNotEmpty
        ? _profile.zomeoId
        : _profile.uid.length > 8
        ? _profile.uid.substring(0, 8)
        : _profile.uid;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        color: _panel.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _gold.withValues(alpha: 0.55)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF571423),
            ),
            child: Center(child: _goldIcon('microphone', 30)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mini Voice Party',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(19).copyWith(color: Colors.white),
                ),
                const SizedBox(height: 3),
                Text(
                  'ID: $shortId',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(14, color: const Color(0xFFD9B8A6)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: _tracking ? null : () => _track(state),
            style: FilledButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: _dark,
              disabledBackgroundColor: _gold.withValues(alpha: 0.55),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: _tracking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: _dark,
                    ),
                  )
                : Text(
                    'Track',
                    style: AppTheme.body(
                      16,
                      weight: FontWeight.w800,
                      color: _dark,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// Track: go straight into the room this user is currently sitting in.
  Future<void> _track(AppState state) async {
    setState(() => _tracking = true);
    try {
      final room = await state.roomService.findUserRoom(_profile.uid);
      if (!mounted) return;
      if (room == null) {
        _snack('${_profile.nickname} is not in any room right now.');
        return;
      }
      if (room.locked && room.hostUid != state.authUid) {
        _snack('This room is locked; you need an invite from the host.');
        return;
      }
      state.enterRoomModel(room);
      if (!mounted) return;
      if (state.currentRoom?.id == room.id) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
      } else {
        _snack(state.backendError ?? 'Could not open the room.');
      }
    } catch (error) {
      if (mounted) {
        _snack(friendlyErrorText('Could not track this user', error));
      }
    } finally {
      if (mounted) setState(() => _tracking = false);
    }
  }

  Widget _messageList(AppState state, UserProfile me) {
    // Cache the stream across rebuilds. A fresh stream on every build
    // (typing, sending, AppState notifications) resubscribes and the
    // loading indicator never clears.
    final key = '${me.uid}_${_profile.uid}';
    if (_messagesStream == null || _messagesKey != key) {
      _messagesKey = key;
      _messagesStream = state.phase2Service.privateMessagesStream(
        me.uid,
        _profile.uid,
      );
    }
    return StreamBuilder<List<ChatMessage>>(
      stream: _messagesStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Chat could not load. Please check your internet connection and try again.',
                textAlign: TextAlign.center,
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: AppTheme.orange),
          );
        }
        final messages = snapshot.data!;
        if (messages.length != _seenCount) {
          _seenCount = messages.length;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (_markedReadCount != messages.length &&
                messages.isNotEmpty &&
                !messages.last.isMe) {
              _markedReadCount = messages.length;
              state.phase2Service.markPrivateChatRead(me.uid, _profile.uid);
            }
            if (_scroll.hasClients) {
              _scroll.jumpTo(_scroll.position.maxScrollExtent);
            }
          });
        }
        if (messages.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.chat_bubble_outline,
                  size: 52,
                  color: Color(0xFFD8D2C4),
                ),
                const SizedBox(height: 12),
                Text('Say hello', style: AppTheme.display(16)),
                Text(
                  'Start the conversation with ${_profile.nickname}.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              ],
            ),
          );
        }
        return ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
          itemCount: messages.length,
          itemBuilder: (_, index) {
            final message = messages[index];
            final showDate =
                index == 0 ||
                _dayKey(messages[index - 1].createdAt) !=
                    _dayKey(message.createdAt);
            return Column(
              children: [
                if (showDate && message.createdAt != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _dateStamp(message.createdAt!),
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                  ),
                _bubble(state, me, message),
              ],
            );
          },
        );
      },
    );
  }

  String _dayKey(DateTime? time) =>
      time == null ? '' : '${time.year}-${time.month}-${time.day}';

  String _timeStamp(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  String _dateStamp(DateTime time) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${time.day} ${months[time.month - 1]}, ${_timeStamp(time)}';
  }

  Widget _bubble(AppState state, UserProfile me, ChatMessage message) {
    final mine = message.isMe;
    final hasImage = CloudinaryService.isValidAvatarUrl(message.imageUrl);
    // Live tier wins, including removal to 0: the snapshot saved
    // in an old message must not keep a removed VIP/SVIP bubble.
    final vipTier = mine ? state.vipTier : _profile.vipTier;
    final svipTier = mine ? state.svipTier : _profile.svipTier;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(24),
      topRight: const Radius.circular(24),
      bottomLeft: Radius.circular(mine ? 24 : 24),
      bottomRight: Radius.circular(mine ? 4 : 24),
    );
    final content = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * (mine ? 0.72 : 0.66),
      ),
      padding: hasImage
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: mine
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFFE29A), Color(0xFFF7B733)],
              )
            : null,
        color: mine ? null : const Color(0xFF45121F).withValues(alpha: 0.94),
        borderRadius: radius,
        border: mine ? null : Border.all(color: const Color(0xFF7A3040)),
      ),
      child: hasImage
          ? ClipRRect(
              borderRadius: radius,
              child: Image.network(
                message.imageUrl,
                width: 210,
                fit: BoxFit.cover,
                cacheWidth: 640,
                errorBuilder: (_, _, _) => const SizedBox(
                  width: 210,
                  height: 140,
                  child: Icon(Icons.broken_image_outlined, color: _gold),
                ),
              ),
            )
          : Text(
              message.text,
              style: AppTheme.body(16, color: mine ? _dark : Colors.white),
            ),
    );
    final meta = Padding(
      padding: EdgeInsets.only(top: 5, left: mine ? 0 : 56),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: [
          if (message.createdAt != null)
            Text(
              _timeStamp(message.createdAt!),
              style: AppTheme.body(12, color: const Color(0xFFD9B8A6)),
            ),
          if (mine) ...[
            const SizedBox(width: 5),
            Text('✓', style: AppTheme.body(12, color: const Color(0xFFD9B8A6))),
          ],
          if (svipTier > 0 || vipTier > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: _dark.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _gold, width: 1.4),
              ),
              child: Text(
                svipTier > 0 ? 'SVIP $svipTier' : 'VIP $vipTier',
                style: AppTheme.body(12, weight: FontWeight.w800, color: _gold),
              ),
            ),
          ],
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: mine
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: mine
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: mine
                ? [content]
                : [_chatAvatar(44), const SizedBox(width: 12), content],
          ),
          meta,
        ],
      ),
    );
  }

  Widget _bottomBar(AppState state, UserProfile me) {
    final hasText = _ctrl.text.trim().isNotEmpty;
    return Container(
      decoration: const BoxDecoration(color: Color(0xFF200308)),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _toolIcon(
                    asset: 'image',
                    tooltip: 'Send photo',
                    busy: _sendingImage,
                    onTap: _sendingImage ? null : () => _sendImage(state, me),
                  ),
                  _toolIcon(
                    asset: 'gift',
                    tooltip: 'Send gift',
                    onTap: () => _giftSheet(state, me),
                  ),
                  _toolIcon(
                    asset: 'music-note',
                    tooltip: 'Music',
                    onTap: () =>
                        _snack('Music sharing in private chat is coming soon.'),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: _panel,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _gold.withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
                              style: AppTheme.body(16, color: Colors.white),
                              focusNode: _focus,
                              maxLength: 500,
                              onChanged: (_) => setState(() {}),
                              onTap: () {
                                if (_emojiOpen) {
                                  setState(() => _emojiOpen = false);
                                }
                              },
                              decoration: InputDecoration(
                                hintText: 'Say hi~',
                                hintStyle: AppTheme.body(
                                  16,
                                  color: const Color(0xFFD9B8A6),
                                ),
                                counterText: '',
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                              ),
                              onSubmitted: (_) => _send(state, me),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Emoji',
                            icon: _goldIcon('smiley', 28),
                            onPressed: () {
                              setState(() => _emojiOpen = !_emojiOpen);
                              if (_emojiOpen) {
                                _focus.unfocus();
                              } else {
                                _focus.requestFocus();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: _gold,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: hasText
                          ? () => _send(state, me)
                          : () => _snack('Voice messages are coming soon.'),
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: Center(
                          child: _goldIcon(
                            hasText
                                ? 'paper-plane-right-dark'
                                : 'microphone-dark',
                            30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_emojiOpen) _emojiPanel(),
          ],
        ),
      ),
    );
  }

  Widget _toolIcon({
    required String asset,
    required String tooltip,
    required VoidCallback? onTap,
    bool busy = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 48,
          child: busy
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _gold,
                  ),
                )
              : Center(child: _goldIcon(asset, 30)),
        ),
      ),
    );
  }

  Widget _emojiPanel() {
    const perPage = 24;
    final pages = (_emojis.length / perPage).ceil();
    return Container(
      color: Colors.transparent,
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 196,
            child: PageView.builder(
              itemCount: pages,
              onPageChanged: (page) => setState(() => _emojiPage = page),
              itemBuilder: (_, page) {
                final start = page * perPage;
                final end = (start + perPage).clamp(0, _emojis.length);
                final items = _emojis.sublist(start, end);
                return GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 8,
                    mainAxisSpacing: 6,
                    crossAxisSpacing: 6,
                  ),
                  itemCount: items.length + (page == pages - 1 ? 1 : 0),
                  itemBuilder: (_, index) {
                    if (index == items.length) {
                      return IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.backspace_outlined),
                        onPressed: _backspace,
                      );
                    }
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        _ctrl.text = _ctrl.text + items[index];
                        _ctrl.selection = TextSelection.collapsed(
                          offset: _ctrl.text.length,
                        );
                        setState(() {});
                      },
                      child: Center(
                        child: Text(
                          items[index],
                          style: const TextStyle(fontSize: 30),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              pages,
              (index) => Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index == _emojiPage
                      ? const Color(0xFF6B6B6B)
                      : AppTheme.muted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _backspace() {
    final text = _ctrl.text;
    if (text.isEmpty) return;
    final runes = text.runes.toList()..removeLast();
    _ctrl.text = String.fromCharCodes(runes);
    _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
    setState(() {});
  }

  void _giftSheet(AppState state, UserProfile me) {
    // Personal gift: sent straight to this user, whether or not
    // they are seated or in a room.
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => GiftSheet(
        targetUid: _profile.uid,
        targetName: _profile.nickname,
        targetAvatarUrl: _profile.avatarUrl,
        targetAvatarPreset: _profile.avatarPreset,
        personal: true,
      ),
    );
  }

  Future<void> _report(AppState state, UserProfile me) async {
    try {
      await state.phase2Service.report(
        reporter: me,
        targetType: 'user',
        targetUid: _profile.uid,
        targetId: _profile.uid,
        reason: 'Inappropriate behavior',
      );
      if (mounted) {
        _snack('Report sent. Thanks for keeping Mini Voice Party safe.');
      }
    } catch (error) {
      if (mounted) _snack(friendlyErrorText('Report could not send', error));
    }
  }

  Future<void> _block(AppState state, UserProfile me) async {
    try {
      await state.phase2Service.blockUser(me, _profile);
      if (mounted) {
        _snack('${_profile.nickname} blocked');
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) _snack(friendlyErrorText('Block failed', error));
    }
  }

  void _snack(String text) {
    AppPopup.show(context, text);
  }

  Future<void> _send(AppState state, UserProfile me) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    if (state.isGloballyMuted) {
      _snack(state.globalMuteMessage);
      return;
    }
    final masked = state.appConfig.containsBadWord(text);
    _ctrl.clear();
    setState(() {});
    try {
      await state.phase2Service.sendPrivateMessage(
        sender: me,
        recipient: _profile,
        text: text,
      );
      if (masked && mounted) _snack(AppConfig.badWordNotice);
    } catch (error) {
      if (mounted) {
        _snack(friendlyErrorText('Message could not send', error));
      }
    }
  }

  Future<void> _sendImage(AppState state, UserProfile me) async {
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 78,
      );
    } catch (error) {
      if (mounted) {
        _snack(friendlyErrorText('Photo picker could not open', error));
      }
      return;
    }
    if (picked == null || !mounted) return;
    setState(() => _sendingImage = true);
    try {
      final url = await CloudinaryService().uploadImage(
        picked,
        'zomeo/chat/${me.uid}',
      );
      await state.phase2Service.sendPrivateMessage(
        sender: me,
        recipient: _profile,
        text: '',
        imageUrl: url,
      );
    } catch (error) {
      if (mounted) {
        _snack(friendlyErrorText('Photo could not send', error));
      }
    } finally {
      if (mounted) setState(() => _sendingImage = false);
    }
  }
}
