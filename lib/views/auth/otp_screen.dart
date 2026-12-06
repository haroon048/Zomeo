import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import 'profile_setup_screen.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _ctrls = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _nodes = List.generate(6, (_) => FocusNode());
  int _seconds = 30;
  String? _error;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _startTimer();
  }
  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_seconds <= 0) { t.cancel(); return; }
      if (mounted) setState(() => _seconds--);
    });
  }
  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) c.dispose();
    for (final n in _nodes) n.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.card,
      appBar: AppBar(backgroundColor: AppTheme.card, leading: IconButton(icon: const Icon(Icons.arrow_back, color: AppTheme.text), onPressed: () => Navigator.of(context).pop()), title: Text('Verify', style: AppTheme.display(18))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Enter the 6-digit code', style: AppTheme.display(28)),
            const SizedBox(height: 6),
            Text('We sent a code to ${widget.phone}. In this demo the code is 123456.', style: AppTheme.body(14, color: AppTheme.muted)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(6, (i) => SizedBox(
                width: 48,
                height: 54,
                child: TextField(
                  controller: _ctrls[i],
                  focusNode: _nodes[i],
                  keyboardType: TextInputType.number,
                  maxLength: 1,
                  textAlign: TextAlign.center,
                  style: AppTheme.body(22, weight: FontWeight.w700),
                  decoration: const InputDecoration(counterText: ''),
                  onChanged: (v) {
                    if (v.isNotEmpty && i < 5) _nodes[i + 1].requestFocus();
                    if (v.isEmpty && i > 0) _nodes[i - 1].requestFocus();
                  },
                ),
              )),
            ),
            if (_error != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(_error!, style: AppTheme.body(12, color: AppTheme.err))),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: GoldButton(label: 'Verify', onPressed: _verify)),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: GoldButton(label: _seconds > 0 ? 'Resend code in ${_seconds}s' : 'Resend code', ghost: true, onPressed: _resend)),
          ],
        ),
      ),
    );
  }
  void _verify() {
    final code = _ctrls.map((c) => c.text).join();
    if (code.length < 6) { setState(() => _error = 'Enter all 6 digits.'); return; }
    if (code != '123456') { setState(() => _error = 'That code is wrong. Use 123456 in this demo.'); return; }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileSetupScreen()));
  }
  void _resend() {
    if (_seconds > 0) return;
    setState(() => _seconds = 30);
    _startTimer();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('New code sent. Use 123456.')));
  }
}
