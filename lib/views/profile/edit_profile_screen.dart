import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _bioCtrl;
  bool _saving = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    final me = context.read<AppState>().me;
    _nameCtrl = TextEditingController(text: me.name);
    _bioCtrl = TextEditingController(text: me.bio);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.me;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Edit profile'),
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    InkWell(
                      onTap: state.avatarUploading
                          ? null
                          : () => _pickPhoto(state),
                      customBorder: const CircleBorder(),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          AvatarWidget(
                            user: me,
                            size: 104,
                            ring: true,
                            framed: true,
                            profileMode: true,
                          ),
                          Positioned(
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: const BoxDecoration(
                                color: AppTheme.gold,
                                shape: BoxShape.circle,
                              ),
                              child: state.avatarUploading
                                  ? const Padding(
                                      padding: EdgeInsets.all(8),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.camera_alt,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: state.avatarUploading
                              ? null
                              : () => _pickPhoto(state),
                          icon: const Icon(Icons.photo_library_outlined),
                          label: Text(
                            me.avatarUrl.isEmpty
                                ? 'Upload profile photo'
                                : 'Change profile photo',
                          ),
                        ),
                        if (me.avatarUrl.isNotEmpty)
                          OutlinedButton.icon(
                            onPressed: state.avatarUploading
                                ? null
                                : () => _removePhoto(state),
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Remove photo'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Nickname', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _nameCtrl,
                maxLength: 40,
                decoration: InputDecoration(
                  counterText: '',
                  errorText: _nameError,
                  hintText: 'Your nickname',
                ),
              ),
              const SizedBox(height: 16),
              Text('Bio', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _bioCtrl,
                maxLength: 80,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'About you'),
              ),
              const SizedBox(height: 20),
              Text(
                'Profile details',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _detailRow(
                      Icons.person_outline,
                      'Gender',
                      state.myProfile?.gender.trim().isNotEmpty == true
                          ? state.myProfile!.gender.trim()
                          : 'Not set',
                    ),
                    const SizedBox(height: 10),
                    _detailRow(
                      Icons.cake_outlined,
                      'Date of birth',
                      state.myProfile?.birthdayLabel ?? 'Birthday not set',
                    ),
                    const SizedBox(height: 10),
                    _detailRow(
                      Icons.public_outlined,
                      'Country',
                      state.myProfile?.countryLabel ??
                          UserProfile.countryOptions[me.country] ??
                          me.country,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'These details are set once during profile setup.',
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: _saving ? 'Saving...' : 'Save profile',
                  onPressed: _saving ? () {} : () => _save(state),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 19, color: AppTheme.gold2),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: AppTheme.body(13, color: AppTheme.muted)),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: AppTheme.body(13.5, weight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.lock_outline, size: 15, color: AppTheme.muted),
      ],
    );
  }

  Future<void> _save(AppState state) async {
    if (_nameCtrl.text.trim().length < 2) {
      setState(() => _nameError = 'Nickname needs at least 2 characters.');
      return;
    }
    setState(() {
      _nameError = null;
      _saving = true;
    });
    try {
      await state.saveProfileDetails(_nameCtrl.text, _bioCtrl.text);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile updated')));
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile could not save. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _removePhoto(AppState state) async {
    try {
      await state.removeProfilePhoto();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile photo removed')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo could not be removed.')),
        );
      }
    }
  }

  Future<void> _pickPhoto(AppState state) async {
    XFile? picked;
    try {
      picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 95,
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
    final file = picked;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Use this profile photo?'),
        content: FutureBuilder(
          future: file.readAsBytes(),
          builder: (_, snapshot) => snapshot.hasData
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    snapshot.data!,
                    width: 220,
                    height: 220,
                    fit: BoxFit.cover,
                  ),
                )
              : const SizedBox(
                  width: 220,
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await state.uploadProfilePhoto(file);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Profile photo updated')));
      }
    } on CloudinaryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo could not save. Try again.'),
          ),
        );
      }
    }
  }
}
