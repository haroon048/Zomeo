import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _msgCtrl = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final faqs = [
      {'q': 'How do I get coins?', 'a': 'Open Wallet, choose Recharge, pick a pack and a payment method.'},
      {'q': 'How do withdrawals work?', 'a': 'Beans from gifts can be withdrawn once you reach 1,000. Requests are reviewed before payout.'},
      {'q': 'How do I report someone?', 'a': 'Open their profile, tap the menu, then Report. Our team reviews every report.'},
    ];
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Help and support')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ...faqs.map(
              (f) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                child: Material(color: Colors.transparent, child: ExpansionTile(
                  title: Text(f['q']!, style: AppTheme.body(14, weight: FontWeight.w700)),
                  children: [Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Text(f['a']!, style: AppTheme.body(13, color: AppTheme.muted)))],
                )),
              ),
            ),
            const SizedBox(height: 18),
            Text('Contact support', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            TextField(controller: _msgCtrl, maxLines: 4, decoration: InputDecoration(hintText: 'Describe the problem', errorText: _error)),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Send message',
                onPressed: () {
                  if (_msgCtrl.text.trim().length < 10) {
                    setState(() => _error = 'Tell us a bit more, at least 10 characters.');
                    return;
                  }
                  _msgCtrl.clear();
                  setState(() => _error = null);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message sent. We reply within 24 hours.')));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
