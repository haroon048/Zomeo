import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../auth/login_screen.dart';
import 'blocked_screen.dart';
import 'help_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()),
        title: const Text('Setting'),
        centerTitle: true,
      ),
      body: ListView(
        children: [
          _row(context, 'Apply to be agency', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Agency application coming soon')))),
          _row(context, 'Apply to be BD', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('BD application coming soon')))),
          _row(
            context,
            'Language',
            trailing: Text(state.language, style: AppTheme.body(13, color: AppTheme.muted)),
            onTap: () {
              state.setLanguage(state.language == 'English' ? 'Urdu' : 'English');
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Language set to ${state.language}')));
            },
          ),
          _row(context, 'Privacy Settings', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy settings coming soon')))),
          _row(context, 'Media & Playback', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Media and playback coming soon')))),
          _row(context, 'Admin of room', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Room admin coming soon')))),
          _row(context, 'Block List', onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BlockedScreen()))),
          _row(context, 'Clean Cache', trailing: Text('57.60 M', style: AppTheme.body(13, color: AppTheme.muted)), onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Cache cleaned')))),
          _row(
            context,
            'Destroy account',
            onTap: () => _confirm(context, 'Destroy account?', 'This removes your profile, coins and messages. It cannot be undone.', 'Destroy', () {
              state.logout();
              Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account destroyed')));
            }),
          ),
          _row(context, 'Privacy policy', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Privacy policy coming soon')))),
          _row(context, 'Upload sounds logs', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sound logs uploaded')))),
          _row(context, 'About us', onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Zomeo v1.0.0')))),
          _row(
            context,
            'Log out',
            red: true,
            onTap: () => _confirm(context, 'Log out?', 'You can log back in with your phone number.', 'Log out', () {
              state.logout();
              Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
            }),
          ),
          const SizedBox(height: 16),
          Center(child: TextButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HelpScreen())), child: const Text('Help and support', style: TextStyle(color: AppTheme.gold, fontWeight: FontWeight.w700)))),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String title, {Widget? trailing, required VoidCallback onTap, bool red = false}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppTheme.line))),
        child: Row(
          children: [
            Expanded(child: Text(title, style: AppTheme.body(15, weight: FontWeight.w600, color: red ? AppTheme.err : AppTheme.text))),
            if (trailing != null) ...[trailing, const SizedBox(width: 8)],
            const Icon(Icons.chevron_right, size: 18, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }

  void _confirm(BuildContext context, String title, String body, String yes, VoidCallback onYes) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: Text(title, style: AppTheme.display(17)),
        content: Text(body, style: AppTheme.body(14, color: AppTheme.muted)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel', style: TextStyle(color: AppTheme.muted))),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onYes();
            },
            child: Text(yes, style: const TextStyle(color: AppTheme.err)),
          ),
        ],
      ),
    );
  }
}
