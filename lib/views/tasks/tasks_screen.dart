import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../data/economy_catalog.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/gold_button.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final inviteCode = (state.authUid == null || state.authUid!.isEmpty)
        ? 'Sign in for your code'
        : 'MINI VOICE PARTY-${state.authUid!.substring(0, state.authUid!.length < 8 ? state.authUid!.length : 8).toUpperCase()}';
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Tasks and check-in'),
      ),
      body: ProBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Daily check-in',
                            style: AppTheme.body(14, weight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${state.checkInDays}/7 days',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: days.asMap().entries.map((e) {
                        final done = e.key < state.checkInDays;
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: done
                                  ? AppTheme.gold.withValues(alpha: 0.12)
                                  : AppTheme.card2,
                              border: Border.all(
                                color: done ? AppTheme.gold : AppTheme.line,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  e.value,
                                  style: AppTheme.body(
                                    11,
                                    color: done
                                        ? AppTheme.darkGold
                                        : AppTheme.muted,
                                  ),
                                ),
                                done
                                    ? const Icon(
                                        Icons.check,
                                        size: 14,
                                        color: AppTheme.gold,
                                      )
                                    : Text(
                                        '+${10 + e.key * 5}',
                                        style: AppTheme.body(
                                          11,
                                          color: AppTheme.muted,
                                        ),
                                      ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: GoldButton(
                        label:
                            state.wallet?.lastDailyCheckInDate ==
                                EconomyCatalog.pktDateKey(
                                  DateTime.now().toUtc(),
                                )
                            ? 'Checked in today'
                            : 'Check in for ${EconomyCatalog.dailyRewardCoins} coins',
                        onPressed: () async {
                          try {
                            await state.claimDailyReward();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Daily reward claimed'),
                              ),
                            );
                          } catch (error) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  friendlyErrorText(
                                    'Daily reward could not be claimed',
                                    error,
                                  ),
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text('Missions', style: AppTheme.display(16)),
              const SizedBox(height: 6),
              ...state.missions.asMap().entries.map((e) {
                final m = e.value;
                final ready = m.progress >= m.target;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    border: Border.all(color: AppTheme.line),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.title,
                                  style: AppTheme.body(
                                    14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Reward not live yet',
                                  style: AppTheme.body(
                                    12,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          m.claimed
                              ? const Chip(label: Text('Claimed'))
                              : ready
                              ? GoldButton(
                                  label: 'Claim',
                                  small: true,
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Mission rewards are not live yet.',
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : GoldButton(
                                  label: 'Go',
                                  small: true,
                                  ghost: true,
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: m.progress / m.target,
                          backgroundColor: AppTheme.line,
                          color: AppTheme.gold,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${m.progress > m.target ? m.target : m.progress} of ${m.target}',
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invite friends',
                      style: AppTheme.body(14, weight: FontWeight.w700),
                    ),
                    Text(
                      'Invite rewards are not live yet.',
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 46,
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.card2,
                              border: Border.all(color: AppTheme.line),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              inviteCode,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GoldButton(
                          label: 'Copy',
                          small: true,
                          onPressed: () async {
                            await Clipboard.setData(
                              ClipboardData(text: inviteCode),
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Code copied')),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
