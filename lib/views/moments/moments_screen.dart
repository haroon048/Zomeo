import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/moment_comment.dart';
import '../../models/moment_model.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../community/community_screen.dart';
import '../profile/user_profile_screen.dart';

class MomentsScreen extends StatelessWidget {
  const MomentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moments'),
        actions: [
          IconButton(
            tooltip: 'Community',
            icon: const Icon(Icons.diversity_3),
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const CommunityScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.gold,
        foregroundColor: AppTheme.darkText,
        onPressed: profile == null
            ? null
            : () => _createMoment(context, state, profile),
        icon: const Icon(Icons.add),
        label: const Text(
          'New moment',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: profile == null
          ? _empty(
              'Sign in to see moments',
              'Real moments from Zomeo users will appear here.',
            )
          : StreamBuilder<List<MomentModel>>(
              stream: state.phase2Service.momentsStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _empty(
                    'Moments could not load',
                    'Check internet and Firestore rules, then try again.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.gold),
                  );
                }
                final moments = snapshot.data!
                    .where(
                      (moment) => !state.blockedUids.contains(moment.authorUid),
                    )
                    .toList();
                if (moments.isEmpty) {
                  return _empty(
                    'No moments yet',
                    'Share your first moment with the Zomeo community.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: moments.length,
                  itemBuilder: (context, index) =>
                      _momentCard(context, state, profile, moments[index]),
                );
              },
            ),
    );
  }

  Widget _empty(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.photo_library_outlined,
              size: 52,
              color: AppTheme.gold,
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTheme.display(18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTheme.body(13, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _momentCard(
    BuildContext context,
    AppState state,
    UserProfile profile,
    MomentModel moment,
  ) {
    final user = AppUser(
      id: 0,
      uid: moment.authorUid,
      name: moment.authorName,
      level: moment.authorLevel,
      country: moment.authorCountry,
      bio: '',
      avatarUrl: moment.authorAvatarUrl,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => UserProfileScreen(
                      userId: 0,
                      profile: UserProfile(
                        uid: moment.authorUid,
                        email: '',
                        nickname: moment.authorName,
                        gender: '',
                        country: moment.authorCountry,
                        level: moment.authorLevel,
                        bio: '',
                        isAnonymous: false,
                      ),
                    ),
                  ),
                ),
                borderRadius: BorderRadius.circular(999),
                child: AvatarWidget(user: user, size: 44),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            moment.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(15, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _pill('Lv ${moment.authorLevel}', AppTheme.ok),
                      ],
                    ),
                    Text(
                      _timeLabel(moment.createdAt),
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (moment.text.isNotEmpty)
            Text(moment.text, style: AppTheme.body(14)),
          if (CloudinaryService.isValidAvatarUrl(moment.imageUrl)) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                moment.imageUrl,
                width: double.infinity,
                height: 210,
                fit: BoxFit.cover,
                cacheWidth: 720,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              StreamBuilder<Set<String>>(
                stream: state.phase2Service.momentLikeIdsStream(moment.id),
                builder: (context, snapshot) {
                  final likes = snapshot.data ?? {};
                  final liked = likes.contains(profile.uid);
                  return _action(
                    liked ? Icons.favorite : Icons.favorite_border,
                    '${likes.length}',
                    liked ? AppTheme.err : AppTheme.muted,
                    () async {
                      try {
                        await state.phase2Service.toggleMomentLike(
                          moment,
                          profile,
                        );
                      } catch (_) {
                        if (context.mounted) {
                          _message(context, 'Like update failed.');
                        }
                      }
                    },
                  );
                },
              ),
              const SizedBox(width: 20),
              StreamBuilder<List<MomentComment>>(
                stream: state.phase2Service.momentCommentsStream(moment.id),
                builder: (context, snapshot) => _action(
                  Icons.chat_bubble_outline,
                  '${snapshot.data?.length ?? 0}',
                  AppTheme.muted,
                  () => _comments(context, state, profile, moment),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Share moment',
                icon: const Icon(Icons.share_outlined, color: AppTheme.muted),
                onPressed: () => _share(context, moment.id),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _timeLabel(DateTime? time) {
    if (time == null) return 'Just now';
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hrs ago';
    return '${time.day}/${time.month}/${time.year}';
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _action(IconData icon, String count, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 4),
            Text(count, style: AppTheme.body(13, color: AppTheme.muted)),
          ],
        ),
      ),
    );
  }

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _sheet(BuildContext context, Widget child) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  void _createMoment(
    BuildContext context,
    AppState state,
    UserProfile profile,
  ) {
    var text = '';
    String? error;
    var busy = false;
    XFile? pickedImage;
    _sheet(
      context,
      StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('New moment', style: AppTheme.display(20)),
              const SizedBox(height: 4),
              Text(
                'Share an update with Zomeo users.',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
              const SizedBox(height: 16),
              TextField(
                minLines: 3,
                maxLines: 6,
                maxLength: 280,
                decoration: InputDecoration(
                  hintText: 'What is happening?',
                  errorText: error,
                ),
                onChanged: (value) => text = value,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        try {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 1280,
                            imageQuality: 78,
                          );
                          if (picked != null) {
                            setSheetState(() => pickedImage = picked);
                          }
                        } catch (pickerError) {
                          setSheetState(
                            () => error = friendlyErrorText(
                              'Photo picker could not open',
                              pickerError,
                            ),
                          );
                        }
                      },
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  pickedImage == null ? 'Add photo' : 'Photo selected',
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: busy ? 'Posting...' : 'Post moment',
                  onPressed: busy
                      ? null
                      : () async {
                          if (text.trim().isEmpty && pickedImage == null) {
                            setSheetState(
                              () => error = 'Write something first.',
                            );
                            return;
                          }
                          setSheetState(() => busy = true);
                          try {
                            var imageUrl = '';
                            if (pickedImage != null) {
                              imageUrl = await CloudinaryService().uploadImage(
                                pickedImage!,
                                'zomeo/moments/${profile.uid}',
                              );
                            }
                            await state.phase2Service.createMoment(
                              profile,
                              text,
                              imageUrl: imageUrl,
                            );
                            if (!sheetContext.mounted) return;
                            Navigator.of(sheetContext).pop();
                            if (context.mounted) {
                              _message(context, 'Moment posted');
                            }
                          } catch (_) {
                            setSheetState(() {
                              busy = false;
                              error = 'Moment could not post. Try again.';
                            });
                          }
                        },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _comments(
    BuildContext context,
    AppState state,
    UserProfile profile,
    MomentModel moment,
  ) {
    final controller = TextEditingController();
    _sheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Comments', style: AppTheme.display(20)),
          const SizedBox(height: 14),
          StreamBuilder<List<MomentComment>>(
            stream: state.phase2Service.momentCommentsStream(moment.id),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Comments could not load.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(color: AppTheme.gold),
                );
              }
              final comments = snapshot.data!
                  .where(
                    (comment) => !state.blockedUids.contains(comment.authorUid),
                  )
                  .toList();
              if (comments.isEmpty) {
                return Text(
                  'No comments yet. Be the first to reply.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                );
              }
              return Column(
                children: comments
                    .map(
                      (comment) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const CircleAvatar(
                              radius: 18,
                              backgroundColor: AppTheme.champagne,
                              child: Icon(
                                Icons.person,
                                size: 18,
                                color: AppTheme.darkGold,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comment.authorName,
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    comment.text,
                                    style: AppTheme.body(
                                      13,
                                      color: AppTheme.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Add a comment'),
                  textInputAction: TextInputAction.send,
                  controller: controller,
                  maxLength: 300,
                  onSubmitted: (_) =>
                      _sendComment(context, state, profile, moment, controller),
                ),
              ),
              const SizedBox(width: 8),
              GoldButton(
                label: 'Send',
                small: true,
                onPressed: () =>
                    _sendComment(context, state, profile, moment, controller),
              ),
            ],
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
  }

  Future<void> _sendComment(
    BuildContext context,
    AppState state,
    UserProfile profile,
    MomentModel moment,
    TextEditingController controller,
  ) async {
    final text = controller.text.trim();
    if (text.isEmpty) return;
    controller.clear();
    try {
      await state.phase2Service.addMomentComment(moment, profile, text);
    } catch (error) {
      if (context.mounted) {
        _message(context, friendlyErrorText('Comment could not send', error));
      }
    }
  }

  void _share(BuildContext context, String momentId) {
    final link = 'https://zomeo.app/moments/$momentId';
    _sheet(
      context,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Share moment', style: AppTheme.display(20)),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.card2,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              link,
              style: AppTheme.body(14, weight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: GoldButton(
              label: 'Copy link',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (!context.mounted) return;
                Navigator.of(context).pop();
                _message(context, 'Moment link copied');
              },
            ),
          ),
        ],
      ),
    );
  }
}
