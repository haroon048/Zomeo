import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/avatar_widget.dart';
import '../../models/app_user.dart';
import '../../models/user_profile.dart';
import '../../widgets/gold_button.dart';
import '../shell/app_shell.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nickCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  XFile? _photo;
  Uint8List? _photoBytes;
  bool _uploadingPhoto = false;
  String? _gender;
  String _country = 'PK';
  DateTime? _dateOfBirth;
  String? _nickError;
  String? _genderError;
  String? _dobError;
  bool _busy = false;
  @override
  void dispose() {
    _nickCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.card,
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              Text('Set up your profile', style: AppTheme.display(28)),
              const SizedBox(height: 4),
              Text(
                'Pick the name people will see in rooms.',
                style: AppTheme.body(14, color: AppTheme.muted),
              ),
              const SizedBox(height: 18),
              Center(
                child: InkWell(
                  onTap: _busy || _uploadingPhoto ? null : _pickPhoto,
                  customBorder: const CircleBorder(),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (_photoBytes != null)
                        CircleAvatar(
                          radius: 42,
                          backgroundImage: MemoryImage(_photoBytes!),
                        )
                      else
                        AvatarWidget(
                          user: AppUser(
                            id: 3,
                            name: _nickCtrl.text.isEmpty
                                ? 'You'
                                : _nickCtrl.text,
                            level: 6,
                            country: _country,
                            bio: '',
                          ),
                          size: 84,
                          ring: true,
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
                          child: _uploadingPhoto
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
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _photo == null
                      ? 'Tap camera to add profile photo'
                      : 'Photo selected — tap to change',
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 16),
              Text('Nickname', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _nickCtrl,
                maxLength: 16,
                decoration: InputDecoration(
                  hintText: 'Aria',
                  errorText: _nickError,
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              Text('Bio', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              TextField(
                controller: _bioCtrl,
                maxLength: 80,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Tell people about yourself',
                ),
              ),
              const SizedBox(height: 16),
              Text('Gender', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: ['Female', 'Male', 'Other'].map((g) {
                  final on = _gender == g;
                  return ChoiceChip(
                    label: Text(g),
                    selected: on,
                    showCheckmark: false,
                    selectedColor: AppTheme.selection,
                    backgroundColor: AppTheme.card,
                    labelStyle: AppTheme.body(
                      13,
                      weight: on ? FontWeight.w700 : FontWeight.w500,
                      color: on ? AppTheme.darkText : AppTheme.muted,
                    ),
                    side: BorderSide(color: on ? AppTheme.gold : AppTheme.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    onSelected: (_) => setState(() => _gender = g),
                  );
                }).toList(),
              ),
              if (_genderError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _genderError!,
                    style: AppTheme.body(12, color: AppTheme.err),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                'Date of birth',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: _busy ? null : _pickDateOfBirth,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _dobError == null ? AppTheme.line : AppTheme.err,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cake_outlined,
                        color: AppTheme.gold2,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _dateOfBirth == null
                              ? 'Select your date of birth'
                              : _formatDate(_dateOfBirth!),
                          style: AppTheme.body(
                            14,
                            weight: FontWeight.w600,
                            color: _dateOfBirth == null
                                ? AppTheme.muted
                                : AppTheme.text,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_month_outlined,
                        color: AppTheme.muted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
              if (_dobError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _dobError!,
                    style: AppTheme.body(12, color: AppTheme.err),
                  ),
                ),
              const SizedBox(height: 16),
              Text('Country', style: AppTheme.body(12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _country,
                isExpanded: true,
                dropdownColor: AppTheme.card,
                iconEnabledColor: AppTheme.gold2,
                style: AppTheme.body(14, weight: FontWeight.w600),
                decoration: const InputDecoration(
                  prefixIcon: Icon(
                    Icons.public_outlined,
                    color: AppTheme.gold2,
                  ),
                ),
                items: UserProfile.countryOptions.entries
                    .map(
                      (entry) => DropdownMenuItem<String>(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value != null) setState(() => _country = value);
                      },
              ),
              const SizedBox(height: 8),
              Text(
                'Gender, date of birth and country are set once and shown on your profile.',
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: _busy ? 'Saving...' : 'Start listening',
                  onPressed: _busy ? null : _finish,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Select date of birth',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateOfBirth = picked;
      _dobError = null;
    });
  }

  Future<void> _pickPhoto() async {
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
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _photo = picked;
      _photoBytes = bytes;
    });
  }

  Future<void> _finish() async {
    final nick = _nickCtrl.text.trim();
    setState(() {
      _nickError = nick.length < 2
          ? 'Nickname needs at least 2 characters.'
          : null;
      _genderError = _gender == null ? 'Pick one option.' : null;
      _dobError = _dateOfBirth == null ? 'Select your date of birth.' : null;
    });
    if (_nickError != null ||
        _genderError != null ||
        _dobError != null ||
        _busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      var avatarUrl = '';
      final photo = _photo;
      if (photo != null) {
        final uid = AuthService().currentUser?.uid ?? '';
        if (uid.isEmpty) {
          throw const CloudinaryException(
            'Sign in again to upload a profile photo.',
          );
        }
        setState(() => _uploadingPhoto = true);
        try {
          avatarUrl = await CloudinaryService().uploadProfileImage(photo, uid);
        } finally {
          if (mounted) setState(() => _uploadingPhoto = false);
        }
      }
      final profile = await AuthService().saveProfile(
        nickname: nick,
        gender: _gender!,
        country: _country,
        dateOfBirth: _dateOfBirth!,
        bio: _bioCtrl.text,
        avatarUrl: avatarUrl,
      );
      if (!mounted) return;
      context.read<AppState>().setAuthenticatedProfile(profile);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Welcome, $nick')));
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AppShell()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
