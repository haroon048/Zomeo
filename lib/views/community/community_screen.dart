import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../family/family_screen.dart';
import '../moments/moments_screen.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  String _category = 'All';
  final Set<String> _reminders = {};

  static const List<Map<String, Object>> _communities = [
    {
      'name': 'Urdu Poetry',
      'category': 'Poetry',
      'members': '48.2K',
      'desc': 'Ghazal, shayari and late-night mehfil rooms.',
      'icon': Icons.menu_book,
    },
    {
      'name': 'Music Lounge',
      'category': 'Music',
      'members': '36.7K',
      'desc': 'Singing, karaoke and music hosts.',
      'icon': Icons.music_note,
    },
    {
      'name': 'Pakistan Friends',
      'category': 'Social',
      'members': '92.4K',
      'desc': 'Gupshup rooms and new friends from Pakistan.',
      'icon': Icons.people,
    },
    {
      'name': 'Game Party',
      'category': 'Games',
      'members': '27.9K',
      'desc': 'Ludo rooms, party games and Win Golds events.',
      'icon': Icons.sports_esports,
    },
    {
      'name': 'Study Together',
      'category': 'Study',
      'members': '18.3K',
      'desc': 'Focus rooms, language practice and study buddies.',
      'icon': Icons.school,
    },
  ];
  static const List<Map<String, String>> _events = [
    {
      'title': 'Friday Ghazal Night',
      'time': 'Friday 9:00 PM PKT',
      'host': 'Hira',
    },
    {
      'title': 'Family PK Weekend',
      'time': 'Saturday 8:00 PM PKT',
      'host': 'Sweet Family',
    },
    {
      'title': 'New Host Welcome',
      'time': 'Sunday 7:00 PM PKT',
      'host': 'Zomeo Team',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final communities = _communities
        .where((item) => _category == 'All' || item['category'] == _category)
        .toList();
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: AppBar(
        backgroundColor: AppTheme.bg,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Community', style: AppTheme.display(20)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppTheme.bannerGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: AppTheme.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Find your people',
                  style: AppTheme.display(22).copyWith(color: Colors.white),
                ),
                Text(
                  'Communities, clan events and moments in one place.',
                  style: AppTheme.body(
                    13,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GoldButton(
                        label: 'Moments',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MomentsScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GoldButton(
                        label: 'My clan',
                        ghost: true,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const FamilyScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Poetry', 'Music', 'Social', 'Games', 'Study']
                  .map((category) {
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
                  })
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          ...communities.map((item) {
            final name = item['name'] as String;
            final joined = state.joinedCommunities.contains(name);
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
                  Container(
                    width: 50,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: AppTheme.goldGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(15, weight: FontWeight.w800),
                        ),
                        Text(
                          item['desc'] as String,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(12, color: AppTheme.muted),
                        ),
                        Text(
                          '${item['members']} members  •  ${item['category']}',
                          style: AppTheme.body(
                            11,
                            weight: FontWeight.w700,
                            color: AppTheme.darkGold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GoldButton(
                    label: joined ? 'Joined' : 'Join',
                    small: true,
                    ghost: joined,
                    onPressed: () => state.toggleCommunity(name),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 10),
          Text('Community events', style: AppTheme.display(17)),
          const SizedBox(height: 8),
          ..._events.map((event) {
            final title = event['title']!;
            final reminded = _reminders.contains(title);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: AppTheme.card,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: const Icon(Icons.event, color: AppTheme.gold),
                  title: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.body(14, weight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${event['time']}  •  ${event['host']}',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  trailing: IconButton(
                    tooltip: reminded ? 'Reminder on' : 'Remind me',
                    icon: Icon(
                      reminded
                          ? Icons.notifications_active
                          : Icons.notifications_none,
                      color: AppTheme.gold,
                    ),
                    onPressed: () => setState(() {
                      if (reminded) {
                        _reminders.remove(title);
                      } else {
                        _reminders.add(title);
                      }
                    }),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
