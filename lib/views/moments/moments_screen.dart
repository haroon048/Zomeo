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
import '../../widgets/live_identity.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/profile_badges.dart';
import '../../widgets/pro_widgets.dart';
import '../community/community_screen.dart';
import '../profile/user_profile_screen.dart';
import '../../widgets/app_popup.dart';

class MomentsScreen extends StatelessWidget {
  const MomentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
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
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        onPressed: profile == null
            ? null
            : () => _createMoment(context, state, profile),
        icon: const Icon(Icons.add),
        label: Text(
          'New moment',
          style: AppTheme.display(15, color: AppTheme.darkText),
        ),
      ),
      body: ProBackground(
        child: profile == null
            ? _empty(
                'Sign in to see moments',
                'Real moments from Mini Voice Party users will appear here.',
              )
            : StreamBuilder<List<MomentModel>>(
                stream: state.phase2Service.momentsStream(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _empty(
                      'Moments could not load',
                      'Please check your internet connection and try again.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const ProLoading();
                  }
                  final moments = snapshot.data!
                      .where(
                        (moment) =>
                            !state.blockedUids.contains(moment.authorUid),
                      )
                      .toList();
                  if (moments.isEmpty) {
                    return _empty(
                      'No moments yet',
                      'Share your first moment with the Mini Voice Party community.',
                    );
                  }
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final horizontal = constraints.maxWidth > 632
                          ? (constraints.maxWidth - 600) / 2
                          : AppTheme.pagePadding;
                      return ListView.builder(
                        padding: EdgeInsets.fromLTRB(
                          horizontal,
                          10,
                          horizontal,
                          96,
                        ),
                        itemCount: moments.length,
                        itemBuilder: (context, index) => _momentCard(
                          context,
                          state,
                          profile,
                          moments[index],
                        ),
                      );
                    },
                  );
                },
              ),
      ),
    );
  }

  Widget _empty(String title, String subtitle) {
    // Scroll-safe so the card can never overflow on short screens at
    // large text scales.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: ProEmptyState(
            icon: Icons.photo_library_outlined,
            title: title,
            subtitle: subtitle,
          ),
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
    return ProCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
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
                child: LiveProfileAvatar(
                  uid: moment.authorUid,
                  fallback: user,
                  size: 46,
                  ring: true,
                  framed: true,
                ),
              ),
              const SizedBox(width: 12),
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
                        if (moment.familyName.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: FamilyPill(
                              name: moment.familyName,
                              avatarUrl: moment.familyAvatarUrl,
                              compact: true,
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        LiveWalletLevels(
                          uid: moment.authorUid,
                          builder: (context, senderLevel, _, _) => ProPill(
                            label: 'Lv ${senderLevel ?? '--'}',
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [AppTheme.mint, AppTheme.ok],
                            ),
                            textColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: AppTheme.muted,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _timeLabel(moment.createdAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(
                              12,
                              weight: FontWeight.w600,
                              color: AppTheme.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (moment.text.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              moment.text,
              style: AppTheme.body(
                14.5,
                weight: FontWeight.w600,
              ).copyWith(height: 1.35),
            ),
          ],
          if (CloudinaryService.isValidAvatarUrl(moment.imageUrl)) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.network(
                  moment.imageUrl,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  cacheWidth: 720,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(
            children: [
              Flexible(
                child: StreamBuilder<Set<String>>(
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
              ),
              const SizedBox(width: 10),
              Flexible(
                child: StreamBuilder<List<MomentComment>>(
                  stream: state.phase2Service.momentCommentsStream(moment.id),
                  builder: (context, snapshot) => _action(
                    Icons.chat_bubble_outline,
                    '${snapshot.data?.length ?? 0}',
                    AppTheme.muted,
                    () => _comments(context, state, profile, moment),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.card2,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  tooltip: 'Share moment',
                  constraints: const BoxConstraints.tightFor(
                    width: 40,
                    height: 40,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(
                    Icons.share_outlined,
                    size: 20,
                    color: AppTheme.muted,
                  ),
                  onPressed: () => _share(context, moment.id),
                ),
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

  Widget _action(IconData icon, String count, Color color, VoidCallback onTap) {
    return Material(
      color: AppTheme.card2,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  count,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _message(BuildContext context, String text) {
    AppPopup.show(context, text);
  }

  Future<void> _sheet(BuildContext context, Widget child) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 4,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(child: child),
        ),
      ),
    );
  }

  Widget _sheetHeader(IconData icon, String title, [String? subtitle]) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ProIconBadge(icon: icon, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.display(20),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
            ],
          ),
        ),
      ],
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
              _sheetHeader(
                Icons.edit_outlined,
                'New moment',
                'Share an update with Mini Voice Party users.',
              ),
              const SizedBox(height: 18),
              TextField(
                minLines: 3,
                maxLines: 6,
                maxLength: 280,
                style: AppTheme.body(14.5, weight: FontWeight.w600),
                decoration: InputDecoration(
                  hintText: 'What is happening?',
                  errorText: error,
                  filled: true,
                  fillColor: AppTheme.card2,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    borderSide: const BorderSide(color: AppTheme.violet),
                  ),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
          _sheetHeader(Icons.chat_bubble_outline, 'Comments'),
          const SizedBox(height: 16),
          StreamBuilder<List<MomentComment>>(
            stream: state.phase2Service.momentCommentsStream(moment.id),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Comments could not load.',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: ProLoading(),
                );
              }
              final comments = snapshot.data!
                  .where(
                    (comment) => !state.blockedUids.contains(comment.authorUid),
                  )
                  .toList();
              if (comments.isEmpty) {
                return const ProEmptyState(
                  icon: Icons.chat_bubble_outline,
                  title: 'No comments yet. Be the first to reply.',
                  compact: true,
                );
              }
              return Column(
                children: comments
                    .map(
                      (comment) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.card2,
                          borderRadius: BorderRadius.circular(
                            AppTheme.radiusMd,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                gradient: AppTheme.brandGradient,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    comment.authorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTheme.body(
                                      14,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    comment.text,
                                    style: AppTheme.body(
                                      13,
                                      weight: FontWeight.w600,
                                      color: AppTheme.muted,
                                    ).copyWith(height: 1.3),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Add a comment',
                    filled: true,
                    fillColor: AppTheme.card2,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(999),
                      borderSide: const BorderSide(color: AppTheme.violet),
                    ),
                  ),
                  textInputAction: TextInputAction.send,
                  controller: controller,
                  maxLength: 300,
                  onSubmitted: (_) =>
                      _sendComment(context, state, profile, moment, controller),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: GoldButton(
                  label: 'Send',
                  small: true,
                  onPressed: () =>
                      _sendComment(context, state, profile, moment, controller),
                ),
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
          _sheetHeader(Icons.share_outlined, 'Share moment'),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            decoration: BoxDecoration(
              color: AppTheme.card2,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.line),
            ),
            child: Row(
              children: [
                const Icon(Icons.link, size: 18, color: AppTheme.violet),
                const SizedBox(width: 8),
                Expanded(
                  child: SelectableText(
                    link,
                    style: AppTheme.body(13.5, weight: FontWeight.w700),
                  ),
                ),
              ],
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
