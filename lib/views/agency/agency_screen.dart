import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/application_item.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';

class AgencyScreen extends StatelessWidget {
  const AgencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    final commission = (state.agencyBeans * 0.1).round();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Agency'),
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.card,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: profile == null
                  ? Text(
                      'Sign in and apply from Settings to become an agency.',
                      style: AppTheme.body(14, color: AppTheme.muted),
                    )
                  : StreamBuilder<List<ApplicationItem>>(
                      stream: state.phase5Service.myApplicationsStream(
                        profile.uid,
                      ),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Text(
                            'Agency status could not load. Check internet and try again.',
                            style: AppTheme.body(14, color: AppTheme.muted),
                          );
                        }
                        final items = (snapshot.data ?? [])
                            .where((item) => item.type == 'agency')
                            .toList();
                        if (items.isEmpty) {
                          return Text(
                            'You are not an agency yet. Apply from Settings > Apply to be agency. The Mini Voice Party team reviews every application.',
                            style: AppTheme.body(14, color: AppTheme.muted),
                          );
                        }
                        final item = items.first;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.agencyName.isEmpty
                                  ? 'Agency application'
                                  : item.agencyName,
                              style: AppTheme.display(19),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Status: ${item.status}',
                              style: AppTheme.body(
                                13,
                                weight: FontWeight.w700,
                                color: AppTheme.darkGold,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.status == 'approved'
                                  ? 'Your agency is approved. Host management and salary payout tools will open after the payout system is live.'
                                  : 'Your application is with the Mini Voice Party team.',
                              style: AppTheme.body(13, color: AppTheme.muted),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.card,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Commission estimate',
                    style: AppTheme.body(15, weight: FontWeight.w800),
                  ),
                  Text(
                    'Estimate only at 10% of host beans. This is not a payout promise.',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  Slider(
                    value: state.agencyBeans.toDouble(),
                    min: 10000,
                    max: 200000,
                    divisions: 38,
                    activeColor: AppTheme.gold,
                    onChanged: (v) => state.setAgencyBeans(v.round()),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Hosts earned',
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      ),
                      Text(
                        state.formatNumber(state.agencyBeans),
                        style: AppTheme.body(13, weight: FontWeight.w700),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Estimated commission',
                          style: AppTheme.body(13, color: AppTheme.muted),
                        ),
                      ),
                      Text(
                        '${state.formatNumber(commission)} beans',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w700,
                          color: AppTheme.darkGold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
