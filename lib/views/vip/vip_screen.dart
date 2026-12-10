import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class VipScreen extends StatelessWidget {
  const VipScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tiers = [
      {
        'name': 'Bronze',
        'cost': 3000,
        'perk': 'Gold name badge, 1 entry effect, profile frame.',
      },
      {
        'name': 'Silver',
        'cost': 8000,
        'perk': 'Everything in Bronze, plus room lock and 3 chat bubbles.',
      },
      {
        'name': 'Gold',
        'cost': 20000,
        'perk':
            'Everything in Silver, plus hidden visits and a custom room theme.',
      },
    ];
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('VIP membership'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: tiers.asMap().entries.map((e) {
          final tier = e.key + 1;
          final active = state.vip == tier;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.card,
              border: Border.all(
                color: active ? AppTheme.gold : AppTheme.line,
                width: active ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: AppTheme.goldGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.emoji_events,
                        size: 24,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'VIP ${e.value['name']}',
                        style: AppTheme.display(19),
                      ),
                    ),
                    Text(
                      '${state.formatNumber(e.value['cost'] as int)} coins',
                      style: AppTheme.body(
                        13,
                        weight: FontWeight.w700,
                        color: AppTheme.darkGold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  e.value['perk'] as String,
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: GoldButton(
                    label: active ? 'Active' : 'VIP coming soon',
                    ghost: active,
                    onPressed: () {
                      if (active) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Already active')),
                        );
                        return;
                      }
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('VIP purchase is not live yet.'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}
