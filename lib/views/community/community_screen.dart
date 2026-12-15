import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/community_model.dart';
import '../../models/group_member.dart';
import '../../providers/app_state.dart';
import '../../services/phase2_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gold_button.dart';
import '../../widgets/pro_widgets.dart';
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
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppTheme.text,
        title: Text('Community', style: AppTheme.display(20)),
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            ProCard(
              padding: const EdgeInsets.all(18),
              gradient: AppTheme.brandGradient,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Icon(
                          Icons.people,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Find your people',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.display(
                            22,
                          ).copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Communities, clan events and moments in one place.',
                    style: AppTheme.body(
                      13,
                      weight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.88),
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
                        child: InkWell(
                          onTap: () => setState(() => _category = category),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 40),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: selected
                                  ? AppTheme.brandGradient
                                  : null,
                              color: selected ? null : Colors.white,
                              border: Border.all(
                                color: selected
                                    ? Colors.transparent
                                    : AppTheme.line,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              boxShadow: selected ? AppTheme.cardShadow : null,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _iconFor(category),
                                  size: 16,
                                  color: selected
                                      ? Colors.white
                                      : AppTheme.violet,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.body(
                                    13,
                                    weight: selected
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    })
                    .toList(),
              ),
            ),
            const SizedBox(height: 14),
            if (profile == null)
              ProCard(
                child: Row(
                  children: [
                    const ProIconBadge(icon: Icons.lock_outline, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sign in to join communities and see real member counts.',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else if (communities.isEmpty)
              ProCard(
                child: Row(
                  children: [
                    const ProIconBadge(icon: Icons.people_outline, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'No communities in this category yet.',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              ...communities.map(
                (community) => _communityCard(context, state, community),
              ),
            const ProSectionHeader(
              title: 'Community events',
              icon: Icons.event,
            ),
            if (profile == null)
              ProCard(
                child: Row(
                  children: [
                    const ProIconBadge(
                      icon: Icons.notifications_none,
                      size: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sign in to save event reminders.',
                        style: AppTheme.body(
                          13,
                          weight: FontWeight.w600,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              StreamBuilder<Set<String>>(
                stream: state.phase2Service.eventReminderIdsStream(profile.uid),
                builder: (context, snapshot) {
                  final reminders = snapshot.data ?? {};
                  return Column(
                    children: Phase2Service.communityEvents.map((event) {
                      final reminded = reminders.contains(event['id']);
                      return ProCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            leading: const ProIconBadge(
                              icon: Icons.event,
                              size: 42,
                            ),
                            title: Text(
                              event['title']!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(14, weight: FontWeight.w800),
                            ),
                            subtitle: Text(
                              '${event['time']}  •  ${event['host']}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                12,
                                weight: FontWeight.w600,
                                color: AppTheme.muted,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: reminded ? 'Reminder on' : 'Remind me',
                              icon: Icon(
                                reminded
                                    ? Icons.notifications_active
                                    : Icons.notifications_none,
                                color: AppTheme.violet,
                              ),
                              onPressed: _busy.contains(event['id'])
                                  ? null
                                  : () =>
                                        _toggleReminder(state, event, reminded),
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
        return ProCard(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProIconBadge(icon: _iconFor(community.category), size: 50),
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
                    const SizedBox(height: 2),
                    Text(
                      community.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: ProPill(
                        label: snapshot.hasError
                            ? 'Members could not load'
                            : '${members.length} members  •  ${community.category}',
                        icon: Icons.people,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 104),
                child: GoldButton(
                  label: joined ? 'Joined' : 'Join',
                  small: true,
                  ghost: joined,
                  onPressed: _busy.contains(community.id)
                      ? null
                      : () => _toggleCommunity(state, community, joined),
                ),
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
