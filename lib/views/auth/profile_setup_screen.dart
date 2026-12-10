import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../models/app_user.dart';
import '../../widgets/gold_button.dart';
import '../shell/app_shell.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nickCtrl = TextEditingController();
  String? _gender;
  String? _nickError;
  String? _genderError;
  bool _busy = false;
  @override
  void dispose() {
    _nickCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.card,
      body: SingleChildScrollView(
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
              child: AvatarWidget(
                user: AppUser(
                  id: 3,
                  name: _nickCtrl.text.isEmpty ? 'You' : _nickCtrl.text,
                  level: 6,
                  country: 'PK',
                  bio: '',
                ),
                size: 84,
                ring: true,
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
                  selectedColor: AppTheme.gold,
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
    );
  }

  Future<void> _finish() async {
    final nick = _nickCtrl.text.trim();
    setState(() {
      _nickError = nick.length < 2
          ? 'Nickname needs at least 2 characters.'
          : null;
      _genderError = _gender == null ? 'Pick one option.' : null;
    });
    if (_nickError != null || _genderError != null || _busy) return;
    setState(() => _busy = true);
    try {
      final profile = await AuthService().saveProfile(
        nickname: nick,
        gender: _gender!,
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
