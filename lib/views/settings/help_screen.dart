import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/gold_button.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});
  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  final _msgCtrl = TextEditingController();
  String? _error;
  bool _sending = false;
  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final faqs = [
      {
        'q': 'How do I get coins?',
        'a':
            'Real-money recharge is not live yet. Wallet coins are testing coins for now; packs will open when payments launch.',
      },
      {
        'q': 'How do withdrawals work?',
        'a':
            'Payout is not live yet. From 1,000 beans you can submit a withdrawal request for review; no money is sent and beans are not deducted until payout setup is complete.',
      },
      {
        'q': 'How do I report someone?',
        'a':
            'Open their profile, tap the menu, then Report. Our team reviews every report.',
      },
    ];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Help and support'),
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...faqs.map(
                (f) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: ExpansionTile(
                      title: Text(
                        f['q']!,
                        style: AppTheme.body(14, weight: FontWeight.w700),
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Text(
                            f['a']!,
                            style: AppTheme.body(13, color: AppTheme.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('Contact support', style: AppTheme.display(16)),
              const SizedBox(height: 8),
              TextField(
                controller: _msgCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Describe the problem',
                  errorText: _error,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: GoldButton(
                  label: _sending ? 'Sending...' : 'Send message',
                  onPressed: _sending
                      ? null
                      : () async {
                          if (_msgCtrl.text.trim().length < 10) {
                            setState(
                              () => _error =
                                  'Tell us a bit more, at least 10 characters.',
                            );
                            return;
                          }
                          final state = context.read<AppState>();
                          final profile = state.myProfile;
                          if (profile == null) {
                            setState(
                              () => _error =
                                  'Sign in first so the team can reply to you.',
                            );
                            return;
                          }
                          setState(() {
                            _sending = true;
                            _error = null;
                          });
                          try {
                            await state.phase2Service.sendSupportMessage(
                              sender: profile,
                              team: 'Support',
                              category: 'Support',
                              message: _msgCtrl.text,
                            );
                            _msgCtrl.clear();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Message sent to the Mini Voice Party team.',
                                  ),
                                ),
                              );
                            }
                          } catch (error) {
                            if (mounted) {
                              setState(
                                () => _error = friendlyErrorText(
                                  'Message could not send',
                                  error,
                                ),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _sending = false);
                          }
                        },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
