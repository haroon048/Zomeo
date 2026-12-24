import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../data/app_catalog.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';

class UploadRoomThemeScreen extends StatefulWidget {
  const UploadRoomThemeScreen({super.key});
  @override
  State<UploadRoomThemeScreen> createState() => _UploadRoomThemeScreenState();
}

class _UploadRoomThemeScreenState extends State<UploadRoomThemeScreen> {
  int _selected = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final roomBg = context.read<AppState>().roomBg;
    _selected = roomBg.clamp(0, AppCatalog.roomThemes.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final themes = AppCatalog.roomThemes;
    return Scaffold(
      appBar: AppBar(title: const Text('Upload room theme')),
      body: ProBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                'Pick a theme for your room. Mini Voice Party is the same '
                'background as Home. A custom photo is fitted to the '
                'full screen behind the mic seats.',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                itemCount: themes.length,
                itemBuilder: (_, i) {
                  final t = themes[i];
                  final selected = _selected == i;
                  final colors = t.colors;
                  return InkWell(
                    onTap: () => setState(() => _selected = i),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 96,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: colors,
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
                              ? AppTheme.selection
                              : Colors.transparent,
                          width: 2.5,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            left: 16,
                            bottom: 14,
                            child: Text(
                              t.name,
                              style: AppTheme.display(
                                18,
                              ).copyWith(color: Colors.white),
                            ),
                          ),
                          if (selected)
                            Positioned(
                              right: 14,
                              top: 14,
                              child: Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: AppTheme.gold,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: AppTheme.darkText,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _busy ? null : () => _uploadCustom(context),
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    _busy ? 'Uploading...' : 'Upload custom theme photo',
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: 'Save theme',
                  onPressed: () async {
                    final state = context.read<AppState>();
                    final room = state.currentRoom;
                    state.roomBg = _selected;
                    if (room != null && room.isReal) {
                      try {
                        await state.roomService.updateRoomSettings(
                          room.id,
                          themeIndex: _selected,
                          themeImageUrl: '',
                        );
                      } catch (_) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Theme could not save. Only the room host can change it.',
                            ),
                          ),
                        );
                        return;
                      }
                    }
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${themes[_selected].name} theme saved'),
                      ),
                    );
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadCustom(BuildContext context) async {
    final state = context.read<AppState>();
    final room = state.currentRoom;
    final profile = state.myProfile;
    if (room == null || !room.isReal || profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Join your own room first, then upload a theme.'),
        ),
      );
      return;
    }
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
    setState(() => _busy = true);
    try {
      final url = await CloudinaryService().uploadImage(
        picked,
        'zomeo/room-themes/${profile.uid}',
      );
      await state.roomService.updateRoomSettings(room.id, themeImageUrl: url);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Custom room theme applied')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyErrorText('Theme upload failed', error)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
