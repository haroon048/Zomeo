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

class ChatScreen extends StatefulWidget {
  final UserProfile profile;
  const ChatScreen({super.key, required this.profile});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  int _seenCount = -1;
  bool _sendingImage = false;

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProfile;
    final blocked = state.blockedUids.contains(widget.profile.uid);
    return Scaffold(
      backgroundColor: AppTheme.card,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            AvatarWidget(
              user: AppUser(
                id: 0,
                uid: widget.profile.uid,
                name: widget.profile.nickname,
                level: widget.profile.level,
                country: widget.profile.country,
                bio: widget.profile.bio,
                avatarUrl: widget.profile.avatarUrl,
                avatarPreset: widget.profile.avatarPreset,
              ),
              size: 34,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.profile.nickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) =>
                    UserProfileScreen(userId: 0, profile: widget.profile),
              ),
            ),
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
                Expanded(
                  child: StreamBuilder<List<ChatMessage>>(
                    stream: state.phase2Service.privateMessagesStream(
                      me.uid,
                      widget.profile.uid,
                    ),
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
                          child: CircularProgressIndicator(
                            color: AppTheme.gold,
                          ),
                        );
                      }
                      final messages = snapshot.data!;
                      if (messages.length != _seenCount) {
                        _seenCount = messages.length;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          state.phase2Service.markPrivateChatRead(
                            me.uid,
                            widget.profile.uid,
                          );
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
                                Icons.chat_bubble,
                                size: 56,
                                color: AppTheme.gold,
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
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: messages.length,
                        itemBuilder: (_, index) {
                          final message = messages[index];
                          final mine = message.isMe;
                          return Align(
                            alignment: mine
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.78,
                              ),
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                gradient: mine ? AppTheme.goldGradient : null,
                                color: mine ? null : Colors.white,
                                boxShadow: mine ? null : AppTheme.cardShadow,
                                border: mine
                                    ? null
                                    : Border.all(color: AppTheme.line),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(mine ? 16 : 4),
                                  bottomRight: Radius.circular(mine ? 4 : 16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (CloudinaryService.isValidAvatarUrl(
                                    message.imageUrl,
                                  ))
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        message.imageUrl,
                                        width: 220,
                                        height: 180,
                                        fit: BoxFit.cover,
                                        cacheWidth: 640,
                                        errorBuilder: (_, _, _) =>
                                            const SizedBox.shrink(),
                                      ),
                                    ),
                                  if (message.text.isNotEmpty &&
                                      message.imageUrl.isEmpty)
                                    Text(
                                      message.text,
                                      style: AppTheme.body(
                                        14,
                                        color: mine
                                            ? AppTheme.darkText
                                            : AppTheme.text,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
                if (blocked)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    color: AppTheme.card2,
                    child: Text(
                      'You blocked this user. Unblock them from Settings to message again.',
                      textAlign: TextAlign.center,
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppTheme.line)),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Send photo',
                          icon: _sendingImage
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.image_outlined),
                          onPressed: _sendingImage
                              ? null
                              : () => _sendImage(state, me),
                        ),
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            maxLength: 500,
                            decoration: InputDecoration(
                              hintText: 'Message',
                              counterText: '',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(21),
                                borderSide: const BorderSide(
                                  color: AppTheme.line,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => _send(state, me),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          decoration: const BoxDecoration(
                            gradient: AppTheme.goldGradient,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.send,
                              size: 18,
                              color: AppTheme.darkText,
                            ),
                            onPressed: () => _send(state, me),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }

  Future<void> _send(AppState state, UserProfile me) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    try {
      await state.phase2Service.sendPrivateMessage(
        sender: me,
        recipient: widget.profile,
        text: text,
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyErrorText('Message could not send', error)),
          ),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorText('Photo picker could not open', error),
            ),
          ),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyErrorText('Photo could not send', error)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingImage = false);
    }
  }
}
