import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';

class TeamContactsScreen extends StatefulWidget {
  const TeamContactsScreen({super.key});

  @override
  State<TeamContactsScreen> createState() => _TeamContactsScreenState();
}

class _TeamContactsScreenState extends State<TeamContactsScreen> {
  String _query = '';
  String _category = 'All';
  final _messageCtrl = TextEditingController();

  @override
  void dispose() {
    _messageCtrl.dispose();
    super.dispose();
  }

  static const List<Map<String, Object>> _contacts = [
    {
      'name': 'Zomeo Support',
      'category': 'Support',
      'desc': 'Account, login and app help',
      'hours': '24 hours',
      'online': true,
      'icon': Icons.support_agent,
    },
    {
      'name': 'Host Support',
      'category': 'Host',
      'desc': 'Host center, diamonds and working data',
      'hours': '9 AM - 11 PM PKT',
      'online': true,
      'icon': Icons.headset_mic,
    },
    {
      'name': 'Agency Support',
      'category': 'Agency',
      'desc': 'Agency, BD and host applications',
      'hours': '9 AM - 9 PM PKT',
      'online': false,
      'icon': Icons.groups,
    },
    {
      'name': 'Safety Team',
      'category': 'Safety',
      'desc': 'Reports, blocking and room safety',
      'hours': '24 hours',
      'online': true,
      'icon': Icons.shield,
    },
    {
      'name': 'Payments Help',
      'category': 'Support',
      'desc': 'Recharge, coins and withdrawal questions',
      'hours': '9 AM - 11 PM PKT',
      'online': true,
      'icon': Icons.payments,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final contacts = _contacts.where((contact) {
      final matchesCategory =
          _category == 'All' || contact['category'] == _category;
      final text =
          '${contact['name']} ${contact['desc']} ${contact['category']}'
              .toLowerCase();
      return matchesCategory && text.contains(_query.toLowerCase());
    }).toList();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Team contacts', style: AppTheme.display(20)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              hintText: 'Search team contacts',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Support', 'Host', 'Agency', 'Safety'].map((
                category,
              ) {
                final selected = _category == category;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(category),
                    selected: selected,
                    selectedColor: AppTheme.gold2,
                    backgroundColor: AppTheme.card,
                    side: BorderSide(
                      color: selected ? AppTheme.gold : AppTheme.line,
                    ),
                    onSelected: (_) => setState(() => _category = category),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (contacts.isEmpty)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                children: [
                  const Icon(Icons.contacts, size: 44, color: AppTheme.gold),
                  const SizedBox(height: 8),
                  Text('No team contact found', style: AppTheme.display(16)),
                ],
              ),
            )
          else
            ...contacts.map((contact) => _contactCard(context, contact)),
          if (state.teamMessages.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text('Your saved messages', style: AppTheme.display(16)),
            const SizedBox(height: 8),
            ...state.teamMessages.map(
              (message) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.card,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${message['team']}  •  ${message['time']}',
                      style: AppTheme.body(12, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      message['text'] ?? '',
                      style: AppTheme.body(13, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _contactCard(BuildContext context, Map<String, Object> contact) {
    final online = contact['online'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.card,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  contact['icon'] as IconData,
                  color: AppTheme.darkText,
                ),
              ),
              Positioned(
                right: -1,
                bottom: -1,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: online ? AppTheme.ok : AppTheme.muted,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact['name'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(15, weight: FontWeight.w800),
                ),
                Text(
                  contact['desc'] as String,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(12, color: AppTheme.muted),
                ),
                Text(
                  '${online ? 'Online' : 'Offline'}  •  ${contact['hours']}',
                  style: AppTheme.body(
                    11,
                    weight: FontWeight.w700,
                    color: online ? AppTheme.ok : AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GoldButton(
            label: 'Message',
            small: true,
            onPressed: () => _compose(context, contact['name'] as String),
          ),
        ],
      ),
    );
  }

  void _compose(BuildContext context, String team) {
    _messageCtrl.clear();
    final controller = _messageCtrl;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(sheetContext).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Message $team', style: AppTheme.display(18)),
            const SizedBox(height: 6),
            Text(
              'Support inbox backend is pending, so this message is saved in this app session only.',
              style: AppTheme.body(12, color: AppTheme.muted),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                hintText: 'Write your question',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: GoldButton(
                label: 'Save message',
                onPressed: () {
                  if (controller.text.trim().isEmpty) return;
                  context.read<AppState>().sendTeamMessage(
                    team,
                    controller.text,
                  );
                  Navigator.of(sheetContext).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Message saved locally')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
