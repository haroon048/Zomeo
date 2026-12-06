import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';

class AgencyScreen extends StatelessWidget {
  const AgencyScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final hosts = [
      [2, 48200],
      [5, 36500],
      [7, 31800],
      [1, 19400],
      [8, 12100],
    ];
    final commission = (state.agencyBeans * 0.1).round();
    return Scaffold(
      appBar: AppBar(leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).pop()), title: const Text('Agency')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.card, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(16), boxShadow: AppTheme.cardShadow),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Agency code', style: AppTheme.body(12, color: AppTheme.muted)),
                  Text('AGN-4821', style: AppTheme.display(20)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [_stat('5', 'Hosts'), _stat('148k', 'Beans, 30d'), _stat('2', 'Pending')]),
            const SizedBox(height: 14),
            Text('Hosts', style: AppTheme.display(16)),
            const SizedBox(height: 6),
            ...hosts.map((h) {
              final user = state.userById(h[0]);
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
                child: Material(color: Colors.transparent, child: ListTile(
                  leading: AvatarWidget(user: user, size: 40),
                  title: Text(user.name, style: AppTheme.body(14, weight: FontWeight.w600)),
                  trailing: Text(state.formatNumber(h[1]), style: AppTheme.body(14, weight: FontWeight.w700, color: AppTheme.darkGold)),
                )),
              );
            }),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.card, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(16), boxShadow: AppTheme.cardShadow),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Commission calculator', style: AppTheme.body(14, weight: FontWeight.w700)),
                  Text('Demo rate: 10% of hosts beans.', style: AppTheme.body(12, color: AppTheme.muted)),
                  Slider(value: state.agencyBeans.toDouble(), min: 10000, max: 200000, divisions: 38, activeColor: AppTheme.gold, onChanged: (v) => state.setAgencyBeans(v.round())),
                  Row(
                    children: [
                      Expanded(child: Text('Hosts earned', style: AppTheme.body(12, color: AppTheme.muted))),
                      Text(state.formatNumber(state.agencyBeans), style: AppTheme.body(13, weight: FontWeight.w700)),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(child: Text('Your commission', style: AppTheme.body(12, color: AppTheme.muted))),
                      Text('${state.formatNumber(commission)} beans', style: AppTheme.body(13, weight: FontWeight.w700, color: AppTheme.darkGold)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Payout records', style: AppTheme.display(16)),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
              child: Material(color: Colors.transparent, child: const ListTile(title: Text('01 Nov'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('12,400 beans', style: TextStyle(fontWeight: FontWeight.w700)), SizedBox(width: 8), Chip(label: Text('Paid'))]))),
            ),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
              child: Material(color: Colors.transparent, child: const ListTile(title: Text('01 Oct'), trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text('9,850 beans', style: TextStyle(fontWeight: FontWeight.w700)), SizedBox(width: 8), Chip(label: Text('Paid'))]))),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: AppTheme.card, border: Border.all(color: AppTheme.line), borderRadius: BorderRadius.circular(14), boxShadow: AppTheme.cardShadow),
        child: Column(
          children: [
            Text(value, style: AppTheme.display(17)),
            Text(label, style: AppTheme.body(12, color: AppTheme.muted)),
          ],
        ),
      ),
    );
  }
}
