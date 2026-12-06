import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/gold_button.dart';
import 'otp_screen.dart';
import 'profile_setup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  String _cc = '+92';
  bool _terms = false;
  String? _phoneError;
  String? _termsError;
  @override
  void dispose() {
    _phoneCtrl.dispose();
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
            const AppLogo(size: 44),
            const SizedBox(height: 14),
            Text('Zomeo', style: AppTheme.display(30)),
            const SizedBox(height: 4),
            Text('Welcome to Zomeo', style: AppTheme.display(22)),
            const SizedBox(height: 6),
            Text('Log in with your phone number to join live voice rooms.', style: AppTheme.body(14, color: AppTheme.muted)),
            const SizedBox(height: 16),
            Text('Phone number', style: AppTheme.body(12, color: AppTheme.muted)),
            const SizedBox(height: 6),
            Row(
              children: [
                SizedBox(
                  width: 104,
                  child: DropdownButtonFormField<String>(
                    initialValue: _cc,
                    isExpanded: true,
                    iconSize: 18,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 6)),
                    items: ['+92', '+91', '+971', '+966', '+1', '+44'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (v) => setState(() => _cc = v ?? '+92'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(hintText: '300 1234567', errorText: _phoneError))),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(value: _terms, activeColor: AppTheme.gold, checkColor: AppTheme.darkText, onChanged: (v) => setState(() => _terms = v ?? false)),
                Expanded(child: Padding(padding: const EdgeInsets.only(top: 12), child: Text('I agree to the Terms of Service and Privacy Policy.', style: AppTheme.body(12, color: AppTheme.muted)))),
              ],
            ),
            if (_termsError != null) Text(_termsError!, style: AppTheme.body(12, color: AppTheme.err)),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: GoldButton(label: 'Continue', onPressed: _continue)),
            const SizedBox(height: 18),
            Center(child: Text('or continue with', style: AppTheme.body(12, color: AppTheme.muted))),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: GoldButton(label: 'Google', ghost: true, onPressed: _social)),
                const SizedBox(width: 10),
                Expanded(child: GoldButton(label: 'Facebook', ghost: true, onPressed: _social)),
              ],
            ),
          ],
        ),
      ),
    );
  }
  void _continue() {
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    setState(() {
      _phoneError = digits.length < 7 || digits.length > 12 ? 'Enter a valid phone number, 7 to 12 digits.' : null;
      _termsError = _terms ? null : 'Accept the terms to continue.';
    });
    if (_phoneError == null && _termsError == null) {
      context.read<AppState>();
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => OtpScreen(phone: '$_cc ${_phoneCtrl.text}')));
    }
  }
  void _social() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Signed in')));
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
  }
}
