import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/community_model.dart';
import '../../models/group_member.dart';
import '../../providers/app_state.dart';
import '../../services/phase2_service.dart';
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
  final Set<String> _busy = {};

  IconData _iconFor(String category) {
    switch (category) {
      case 'Poetry':
        return Icons.menu_book;
      case 'Music':
        return Icons.music_note;
      case 'Games':
        return Icons.sports_esports;
      case 'Study':
        return Icons.school;
      default:
        return Icons.people;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final profile = state.myProfile;
    final communities = Phase2Service.communityCatalog
        .where(
          (community) => _category == 'All' || community.category == _category,
        )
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
          if (profile == null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.card,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                'Sign in to join communities and see real member counts.',
                style: AppTheme.body(13, color: AppTheme.muted),
              ),
            )
          else
            ...communities.map(
              (community) => _communityCard(context, state, community),
            ),
          const SizedBox(height: 10),
          Text('Community events', style: AppTheme.display(17)),
          const SizedBox(height: 8),
          if (profile == null)
            Text(
              'Sign in to save event reminders.',
              style: AppTheme.body(13, color: AppTheme.muted),
            )
          else
            StreamBuilder<Set<String>>(
              stream: state.phase2Service.eventReminderIdsStream(profile.uid),
              builder: (context, snapshot) {
                final reminders = snapshot.data ?? {};
                return Column(
                  children: Phase2Service.communityEvents.map((event) {
                    final reminded = reminders.contains(event['id']);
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
                          leading: const Icon(
                            Icons.event,
                            color: AppTheme.gold,
                          ),
                          title: Text(
                            event['title']!,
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
                            onPressed: _busy.contains(event['id'])
                                ? null
                                : () => _toggleReminder(state, event, reminded),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _communityCard(
    BuildContext context,
    AppState state,
    CommunityModel community,
  ) {
    final profile = state.myProfile!;
    return StreamBuilder<List<GroupMember>>(
      stream: state.phase2Service.communityMembersStream(community.id),
      builder: (context, snapshot) {
        final members = snapshot.data ?? [];
        final joined = members.any((member) => member.uid == profile.uid);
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
                  _iconFor(community.category),
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      community.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(15, weight: FontWeight.w800),
                    ),
                    Text(
                      community.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                    Text(
                      snapshot.hasError
                          ? 'Members could not load'
                          : '${members.length} members  •  ${community.category}',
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
                onPressed: _busy.contains(community.id)
                    ? null
                    : () => _toggleCommunity(state, community, joined),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _toggleCommunity(
    AppState state,
    CommunityModel community,
    bool joined,
  ) async {
    final profile = state.myProfile;
    if (profile == null) return;
    setState(() => _busy.add(community.id));
    try {
      if (joined) {
        await state.phase2Service.leaveCommunity(community.id, profile.uid);
      } else {
        await state.phase2Service.joinCommunity(community, profile);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Community update failed.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(community.id));
    }
  }

  Future<void> _toggleReminder(
    AppState state,
    Map<String, String> event,
    bool reminded,
  ) async {
    final profile = state.myProfile;
    if (profile == null) return;
    setState(() => _busy.add(event['id']!));
    try {
      await state.phase2Service.toggleEventReminder(profile, event, reminded);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Reminder update failed.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(event['id']));
    }
  }
}
