import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/chat_message.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../profile/user_profile_screen.dart';
import '../room/room_screen.dart';

/// Ayome-style private chat: orange name title, Report/Block popup,
/// pinned profile card with Track, date stamps, avatar bubbles,
/// mic + "Say hi~" input with paged emoji panel, gallery + gift row.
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
    id: 0,
    uid: widget.profile.uid,
    name: widget.profile.nickname,
    level: widget.profile.level,
    country: widget.profile.country,
    bio: widget.profile.bio,
    avatarUrl: widget.profile.avatarUrl,
    avatarPreset: widget.profile.avatarPreset,
  );

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProfile;
    final blocked = state.blockedUids.contains(widget.profile.uid);
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppTheme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text(
          widget.profile.nickname,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.display(20).copyWith(color: const Color(0xFFFF9E2C)),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert, color: AppTheme.text),
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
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
      ),
      body: me == null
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
                    color: Colors.white,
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
    );
  }

  Widget _profileCard(BuildContext context, AppState state) {
    final shortId = widget.profile.uid.length > 8
        ? widget.profile.uid.substring(0, 8)
        : widget.profile.uid;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    UserProfileScreen(userId: 0, profile: widget.profile),
              ),
            ),
            child: AvatarWidget(user: _otherUser, size: 52),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _badge(
                      Icons.star,
                      '${widget.profile.level}',
                      const Color(0xFF20C4A8),
                    ),
                    _badge(
                      Icons.favorite,
                      widget.profile.country.isEmpty
                          ? 'PK'
                          : widget.profile.country,
                      const Color(0xFFF0A58A),
                    ),
                    if (widget.profile.familyId.isNotEmpty)
                      _badge(Icons.people, 'Family', const Color(0xFFF2B544)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Zomeo ID:$shortId',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(14, color: const Color(0xFF8A8578)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _tracking ? null : () => _track(state),
            icon: _tracking
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.door_front_door_outlined,
                    size: 18,
                    color: Color(0xFFF2A65A),
                  ),
            label: Text(
              'Track',
              style: AppTheme.body(
                15,
                weight: FontWeight.w700,
                color: const Color(0xFF8A8578),
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFFE8E2D8)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                12,
                weight: FontWeight.w800,
                color: Colors.white,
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
      final room = await state.roomService.findUserRoom(widget.profile.uid);
      if (!mounted) return;
      if (room == null) {
        _snack('${widget.profile.nickname} abhi kisi room mein nahi hai.');
        return;
      }
      if (room.locked && room.hostUid != state.authUid) {
        _snack('Ye room locked hai, host ki invite chahiye.');
        return;
      }
      state.enterRoomModel(room);
      if (!mounted) return;
      if (state.currentRoom?.id == room.id) {
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
      } else {
        _snack(state.backendError ?? 'Room open nahi ho saka.');
      }
    } catch (error) {
      if (mounted) {
        _snack(friendlyErrorText('Track nahi ho saka', error));
      }
    } finally {
      if (mounted) setState(() => _tracking = false);
    }
  }

  Widget _messageList(AppState state, UserProfile me) {
    // Cache the stream across rebuilds. A fresh stream on every build
    // (typing, sending, AppState notifications) resubscribes and the
    // loading indicator never clears.
    final key = '${me.uid}_${widget.profile.uid}';
    if (_messagesStream == null || _messagesKey != key) {
      _messagesKey = key;
      _messagesStream = state.phase2Service.privateMessagesStream(
        me.uid,
        widget.profile.uid,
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
                'Chat could not load. Check internet and Firestore rules.',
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
              state.phase2Service.markPrivateChatRead(
                me.uid,
                widget.profile.uid,
              );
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
                  'Start the conversation with ${widget.profile.nickname}.',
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
                      style: AppTheme.body(13, color: const Color(0xFFB8B2A6)),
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

  String _dateStamp(DateTime time) =>
      '${time.year}-${time.month}-${time.day} ${time.hour}:${time.minute.toString().padLeft(2, '0')}';

  Widget _bubble(AppState state, UserProfile me, ChatMessage message) {
    final mine = message.isMe;
    final avatar = AvatarWidget(
      user: mine
          ? AppUser(
              id: 0,
              uid: me.uid,
              name: me.nickname,
              level: me.level,
              country: me.country,
              bio: me.bio,
              avatarUrl: me.avatarUrl,
              avatarPreset: me.avatarPreset,
            )
          : _otherUser,
      size: 42,
    );
    final hasImage = CloudinaryService.isValidAvatarUrl(message.imageUrl);
    final content = Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.68,
      ),
      padding: hasImage
          ? EdgeInsets.zero
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: hasImage
          ? ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.network(
                message.imageUrl,
                width: 210,
                fit: BoxFit.cover,
                cacheWidth: 640,
                errorBuilder: (_, _, _) => const SizedBox(
                  width: 210,
                  height: 140,
                  child: Icon(Icons.broken_image_outlined),
                ),
              ),
            )
          : Text(message.text, style: AppTheme.body(16, color: AppTheme.text)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: mine
            ? [content, const SizedBox(width: 10), avatar]
            : [avatar, const SizedBox(width: 10), content],
      ),
    );
  }

  Widget _bottomBar(AppState state, UserProfile me) {
    final hasText = _ctrl.text.trim().isNotEmpty;
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 12, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Voice message',
                    icon: const Icon(Icons.mic_none, size: 28),
                    color: AppTheme.text,
                    onPressed: () => _snack('Voice message jald aa raha hai.'),
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2F2F7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _ctrl,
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
                                  color: const Color(0xFFB8B2A6),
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
                            icon: Icon(
                              _emojiOpen
                                  ? Icons.keyboard_outlined
                                  : Icons.emoji_emotions_outlined,
                              size: 28,
                            ),
                            color: AppTheme.text,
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
                  const SizedBox(width: 8),
                  Material(
                    color: hasText ? AppTheme.orange : const Color(0xFFF2F2F7),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Send',
                      icon: Icon(
                        Icons.send,
                        size: 22,
                        color: hasText ? Colors.white : const Color(0xFFD8D2C4),
                      ),
                      onPressed: hasText ? () => _send(state, me) : null,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 12),
              child: Row(
                children: [
                  _toolIcon(
                    icon: Icons.image,
                    color: const Color(0xFF35B6F2),
                    tooltip: 'Send photo',
                    busy: _sendingImage,
                    onTap: _sendingImage ? null : () => _sendImage(state, me),
                  ),
                  const SizedBox(width: 90),
                  _toolIcon(
                    icon: Icons.card_giftcard,
                    color: const Color(0xFFF24E9E),
                    tooltip: 'Send gift',
                    onTap: () => _giftSheet(state, me),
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
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback? onTap,
    bool busy = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 52,
            height: 52,
            child: busy
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(icon, size: 34, color: color),
          ),
        ),
      ),
    );
  }

  Widget _emojiPanel() {
    const perPage = 24;
    final pages = (_emojis.length / perPage).ceil();
    return Container(
      color: Colors.white,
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
                      : const Color(0xFFD8D2C4),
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
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Send a gift to ${widget.profile.nickname}',
                style: AppTheme.display(18),
              ),
              const SizedBox(height: 4),
              Text(
                'Gift room ke andar bheja jata hai. User jis room mein hoga, wahan le jayenge.',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                ),
                itemCount: state.gifts.length.clamp(0, 8),
                itemBuilder: (_, index) {
                  final gift = state.gifts[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      state.selectedGiftIndex = index;
                      state.giftQuantity = 1;
                      if (state.currentRoom != null) {
                        try {
                          await state.sendGiftTo(
                            recipientUid: widget.profile.uid,
                            recipientName: widget.profile.nickname,
                          );
                          if (mounted) _snack('${gift.name} gift bhej diya.');
                        } catch (error) {
                          if (mounted) {
                            _snack(friendlyErrorText('Gift nahi gaya', error));
                          }
                        }
                      } else {
                        await _track(state);
                      }
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6DC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF2D98C)),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.card_giftcard,
                            size: 34,
                            color: Color(0xFFF24E9E),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            gift.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(12, weight: FontWeight.w700),
                          ),
                          Text(
                            '${gift.price} coins',
                            style: AppTheme.body(11, color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _report(AppState state, UserProfile me) async {
    try {
      await state.phase2Service.report(
        reporter: me,
        targetType: 'user',
        targetUid: widget.profile.uid,
        targetId: widget.profile.uid,
        reason: 'Inappropriate behavior',
      );
      if (mounted) {
        _snack('Report sent. Thanks for keeping Zomeo safe.');
      }
    } catch (error) {
      if (mounted) _snack(friendlyErrorText('Report could not send', error));
    }
  }

  Future<void> _block(AppState state, UserProfile me) async {
    try {
      await state.phase2Service.blockUser(me, widget.profile);
      if (mounted) {
        _snack('${widget.profile.nickname} blocked');
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (mounted) _snack(friendlyErrorText('Block failed', error));
    }
  }

  void _snack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _send(AppState state, UserProfile me) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    setState(() {});
    try {
      await state.phase2Service.sendPrivateMessage(
        sender: me,
        recipient: widget.profile,
        text: text,
      );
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
        recipient: widget.profile,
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
