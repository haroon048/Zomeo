import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/app_catalog.dart';
import '../../models/room_model.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/gold_button.dart';

/// Host-only room editing: room display picture (DP), room background
/// (built-in theme or uploaded photo), name and announcement. Everything
/// is saved on the room document, so all members see it live and it is
/// still there next time anyone opens the room.
class EditRoomScreen extends StatefulWidget {
  const EditRoomScreen({super.key});

  @override
  State<EditRoomScreen> createState() => _EditRoomScreenState();
}

class _EditRoomScreenState extends State<EditRoomScreen> {
  final _titleCtrl = TextEditingController();
  final _announcementCtrl = TextEditingController();
  bool _seeded = false;
  String? _busy;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _announcementCtrl.dispose();
    super.dispose();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<XFile?> _pick() async {
    try {
      return await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1280,
        imageQuality: 80,
      );
    } catch (error) {
      _snack(friendlyErrorText('Photo picker could not open', error));
      return null;
    }
  }

  Future<void> _uploadCover() async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    final profile = state.myProfile;
    if (room == null || profile == null) return;
    final picked = await _pick();
    if (picked == null || !mounted) return;
    setState(() => _busy = 'cover');
    try {
      final url = await CloudinaryService().uploadImage(
        picked,
        'zomeo/room-covers/${profile.uid}',
      );
      await state.roomService.updateRoomSettings(room.id, coverUrl: url);
      _snack('Room picture updated');
    } catch (error) {
      _snack(friendlyErrorText('Room picture upload failed', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _uploadBackground() async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    final profile = state.myProfile;
    if (room == null || profile == null) return;
    final picked = await _pick();
    if (picked == null || !mounted) return;
    setState(() => _busy = 'background');
    try {
      final url = await CloudinaryService().uploadImage(
        picked,
        'zomeo/room-themes/${profile.uid}',
      );
      await state.roomService.updateRoomSettings(room.id, themeImageUrl: url);
      _snack('Room background updated');
    } catch (error) {
      _snack(friendlyErrorText('Background upload failed', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _applyTheme(int index) async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    if (room == null) return;
    setState(() => _busy = 'theme');
    try {
      await state.roomService.updateRoomSettings(
        room.id,
        themeIndex: index,
        themeImageUrl: '',
      );
      state.roomBg = index;
      _snack('${AppCatalog.roomThemes[index].name} background applied');
    } catch (error) {
      _snack(friendlyErrorText('Background could not save', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _applyMode(String mode) async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    if (room == null || room.roomMode == mode) return;
    setState(() => _busy = 'mode');
    try {
      final error = await state.changeRoomMode(
        roomMode: mode,
        micSeatCount: mode == RoomModel.modeBirthday
            ? RoomModel.birthdaySeatCount
            : room.seatCount,
        bossSeat: false,
      );
      if (error != null) {
        _snack(error);
      } else {
        _snack(
          mode == RoomModel.modeBirthday
              ? 'Birthday mode applied'
              : 'Chat mode applied',
        );
      }
    } catch (error) {
      _snack(friendlyErrorText('Room mode could not save', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _remove({required bool cover}) async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    if (room == null) return;
    setState(() => _busy = cover ? 'cover' : 'background');
    try {
      await state.roomService.updateRoomSettings(
        room.id,
        coverUrl: cover ? '' : null,
        themeImageUrl: cover ? null : '',
      );
      _snack(cover ? 'Room picture removed' : 'Background photo removed');
    } catch (error) {
      _snack(friendlyErrorText('Could not remove photo', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _saveText() async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    if (room == null) return;
    final title = _titleCtrl.text.trim();
    if (title.length < 3) {
      _snack('Room name must be at least 3 characters.');
      return;
    }
    setState(() => _busy = 'text');
    try {
      await state.roomService.updateRoomSettings(
        room.id,
        title: title,
        announcement: _announcementCtrl.text.trim(),
      );
      state.announcement = _announcementCtrl.text.trim();
      _snack('Room details saved');
    } catch (error) {
      _snack(friendlyErrorText('Room details could not save', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _deleteRoom() async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    if (room == null || room.isPersonalRoom) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this room?'),
        content: Text(
          '"${room.title}" will be deleted for everyone. '
          'Use this for a duplicate or useless room. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete room'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = 'delete');
    try {
      await state.deleteCurrentRoom();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      _snack(friendlyErrorText('Room could not delete', error));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final room = state.currentRoom;
    final isHost = room != null && room.isReal && room.hostUid == state.authUid;
    if (room != null && !_seeded) {
      _seeded = true;
      _titleCtrl.text = room.title;
      _announcementCtrl.text = room.announcement;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Edit room')),
      body: ProBackground(
        child: room == null
            ? Center(child: Text('No room open', style: AppTheme.body(14)))
            : !isHost
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'Only the room host can change the room picture and '
                    'background.',
                    textAlign: TextAlign.center,
                    style: AppTheme.body(14, color: AppTheme.muted),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  _sectionTitle('Room picture (DP)'),
                  Text(
                    'This picture will appear on the room card on Home and at the top of the room.',
                    style: AppTheme.body(12.5, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 84,
                        height: 84,
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFD54F), Color(0xFFB8860B)],
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child:
                              CloudinaryService.isValidAvatarUrl(room.coverUrl)
                              ? Image.network(
                                  room.coverUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      _coverFallback(room.title),
                                )
                              : _coverFallback(room.title),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GoldButton(
                              label: _busy == 'cover'
                                  ? 'Uploading...'
                                  : room.coverUrl.isEmpty
                                  ? 'Upload room picture'
                                  : 'Change room picture',
                              onPressed: _busy == null ? _uploadCover : null,
                            ),
                            if (room.coverUrl.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              OutlinedButton(
                                onPressed: _busy == null
                                    ? () => _remove(cover: true)
                                    : null,
                                child: const Text('Remove picture'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  _sectionTitle('Room mode'),
                  Text(
                    'Change mic seats (5, 9, 15 or 20) or the Birthday Boss seat from Tools inside the room. '
                    'Video rooms are not available.',
                    style: AppTheme.body(12.5, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _modeButton(
                          room: room,
                          mode: RoomModel.modeChat,
                          icon: Icons.forum,
                          label: 'Chat',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _modeButton(
                          room: room,
                          mode: RoomModel.modeBirthday,
                          icon: Icons.cake,
                          label: 'Birthday',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  _sectionTitle('Room background'),
                  Text(
                    'The background appears behind the mic seats for all '
                    'members. Mini Voice Party is the same background as '
                    'Home. Your own photo is fitted to the full screen.',
                    style: AppTheme.body(12.5, color: AppTheme.muted),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 120,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: AppCatalog
                            .roomThemes[room.themeIndex %
                                AppCatalog.roomThemes.length]
                            .colors,
                      ),
                      image:
                          CloudinaryService.isValidAvatarUrl(room.themeImageUrl)
                          ? DecorationImage(
                              image: NetworkImage(room.themeImageUrl),
                              onError: (_, _) {},
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                              colorFilter: ColorFilter.mode(
                                Colors.black.withValues(alpha: 0.35),
                                BlendMode.darken,
                              ),
                            )
                          : room.themeIndex % AppCatalog.roomThemes.length ==
                                AppCatalog.defaultRoomThemeIndex
                          ? const DecorationImage(
                              image: AssetImage(AppTheme.royalBgAsset),
                              fit: BoxFit.cover,
                              alignment: Alignment.center,
                            )
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 5; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.2),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.4),
                              ),
                            ),
                            child: const Icon(
                              Icons.mic,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1.25,
                        ),
                    itemCount: AppCatalog.roomThemes.length,
                    itemBuilder: (_, i) {
                      final theme = AppCatalog.roomThemes[i];
                      final selected =
                          room.themeImageUrl.isEmpty &&
                          room.themeIndex % AppCatalog.roomThemes.length == i;
                      return InkWell(
                        onTap: _busy == null ? () => _applyTheme(i) : null,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: theme.colors,
                            ),
                            image: i == AppCatalog.defaultRoomThemeIndex
                                ? const DecorationImage(
                                    image: AssetImage(AppTheme.royalBgAsset),
                                    fit: BoxFit.cover,
                                    alignment: Alignment.center,
                                  )
                                : null,
                            border: Border.all(
                              color: selected
                                  ? AppTheme.gold
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                left: 8,
                                right: 8,
                                bottom: 7,
                                child: Text(
                                  theme.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    11,
                                    weight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (selected)
                                const Positioned(
                                  right: 6,
                                  top: 6,
                                  child: Icon(
                                    Icons.check_circle,
                                    size: 18,
                                    color: AppTheme.gold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  GoldButton(
                    label: _busy == 'background'
                        ? 'Uploading...'
                        : 'Upload background photo',
                    onPressed: _busy == null ? _uploadBackground : null,
                  ),
                  if (room.themeImageUrl.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _busy == null
                          ? () => _remove(cover: false)
                          : null,
                      child: const Text('Remove background photo'),
                    ),
                  ],
                  const SizedBox(height: 26),
                  _sectionTitle('Room name & announcement'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _titleCtrl,
                    maxLength: 60,
                    decoration: const InputDecoration(labelText: 'Room name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _announcementCtrl,
                    maxLength: 120,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Announcement',
                    ),
                  ),
                  const SizedBox(height: 12),
                  GoldButton(
                    label: _busy == 'text' ? 'Saving...' : 'Save details',
                    onPressed: _busy == null ? _saveText : null,
                  ),
                  const SizedBox(height: 26),
                  _sectionTitle('Delete room'),
                  Text(
                    room.isPersonalRoom
                        ? 'This is your personal room, so it cannot be '
                              'deleted. Duplicate or useless rooms you '
                              'created can be deleted from their Edit room '
                              'screen.'
                        : 'Delete this duplicate or useless room for '
                              'everyone. Home already shows each room only '
                              'once, even if a copy exists.',
                    style: AppTheme.body(12.5, color: AppTheme.muted),
                  ),
                  if (!room.isPersonalRoom) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('delete-room-button'),
                      onPressed: _busy == null ? _deleteRoom : null,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(
                        _busy == 'delete' ? 'Deleting...' : 'Delete room',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.err,
                        side: BorderSide(color: AppTheme.err),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }

  Widget _modeButton({
    required RoomModel room,
    required String mode,
    required IconData icon,
    required String label,
  }) {
    final selected = room.roomMode == mode;
    return OutlinedButton.icon(
      onPressed: _busy == null ? () => _applyMode(mode) : null,
      icon: Icon(icon, size: 19),
      label: Text(selected ? '$label ✓' : label),
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? AppTheme.darkText : AppTheme.text,
        backgroundColor: selected ? AppTheme.selection : AppTheme.card2,
        side: BorderSide(color: selected ? AppTheme.selection : AppTheme.line),
        padding: const EdgeInsets.symmetric(vertical: 13),
      ),
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: AppTheme.display(17)),
  );

  Widget _coverFallback(String title) {
    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6B3FA0), Color(0xFF2A1B4E)],
        ),
      ),
      child: Text(
        title.isEmpty ? 'Z' : title.characters.first.toUpperCase(),
        style: AppTheme.display(30, color: Colors.white),
      ),
    );
  }
}
