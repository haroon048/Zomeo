import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class SafetyScreen extends StatelessWidget {
  final String initialSection;

  const SafetyScreen({super.key, this.initialSection = 'guidelines'});

  static const Map<String, List<String>> sections = {
    'guidelines': [
      'Community guidelines',
      'Be respectful in voice rooms, room chat, private chat and moments. '
          'Harassment, hate, threats, sexual content involving minors, spam, '
          'scams and impersonation are not allowed.',
      'Do not share another person\'s private phone number, address, '
          'account details or photos without permission. Do not record or '
          'redistribute voice-room conversations to harm someone.',
      'Gifts are for appreciation inside Mini Voice Party. Do not promise cash, '
          'jobs, recharge or prizes in exchange for gifts. Report users, '
          'rooms or moments that break these rules, and block users who '
          'make you uncomfortable.',
      'The safety team may remove moments, close rooms, suspend accounts '
          'or restrict features after reviewing reports.',
    ],
    'privacy': [
      'Privacy policy',
      'Your email address is used for sign-in and account safety. Your '
          'nickname, country, level, avatar preset, equipped decorations, '
          'room activity, moments, gifts and rankings may be visible to '
          'other signed-in users.',
      'Voice is sent between room participants for live conversation. '
          'Mini Voice Party does not sell your personal information. Push notification '
          'tokens are stored only to deliver notifications when push '
          'sending is enabled.',
      'Support messages, reports and withdrawal request details are used '
          'to review safety, support and payout requests. Withdrawal '
          'requests store only the method, account title and last 4 digits '
          'entered in the app.',
      'You can block users, change privacy settings, log out, or delete '
          'your account from Settings. Account deletion removes your '
          'profile document and sign-in account; some transaction, report '
          'or safety records may be kept where needed for fraud prevention '
          'and legal compliance.',
    ],
    'terms': [
      'Terms of use',
      'You must use Mini Voice Party lawfully and keep your account secure. You are '
          'responsible for activity from your account.',
      'Coins and beans are in-app items for Mini Voice Party features. Coin recharge '
          'and cash withdrawal payout are not live until Mini Voice Party announces '
          'them with payment and identity checks. A withdrawal request or '
          'admin approval record is not a promise that money has been sent.',
      'Mini Voice Party may change, suspend or remove features, rooms, moments or '
          'accounts that break the community guidelines or create safety, '
          'legal or fraud risk.',
      'If you believe a moderation action was a mistake, contact Team '
          'Contacts from the Message tab to appeal.',
    ],
  };

  @override
  Widget build(BuildContext context) {
    final order = ['guidelines', 'privacy', 'terms'];
    final sorted = [
      initialSection,
      ...order.where((item) => item != initialSection),
    ];
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Safety & legal', style: AppTheme.display(20)),
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            for (final key in sorted) ...[
              Text(sections[key]!.first, style: AppTheme.display(18)),
              const SizedBox(height: 8),
              for (final paragraph in sections[key]!.skip(1)) ...[
                Text(
                  paragraph,
                  style: AppTheme.body(14, color: AppTheme.muted),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }
}
