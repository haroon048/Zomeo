import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_user.dart';
import '../../models/family_model.dart';
import '../../models/group_member.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/profile_badges.dart';
import '../../widgets/pro_widgets.dart';

class FamilyRankingScreen extends StatelessWidget {
  const FamilyRankingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      body: ProBackground(
        child: SafeArea(
          child: StreamBuilder<List<FamilyModel>>(
            stream: state.phase2Service.familiesStream(),
            builder: (context, familySnapshot) {
              final families = familySnapshot.data ?? const <FamilyModel>[];
              final myId = state.myProfile?.familyId ?? '';
              FamilyModel? family;
              for (final f in families) {
                if (f.id == myId) family = f;
              }
              family ??= families.isEmpty ? null : families.first;
              final selectedFamily = family;
              return StreamBuilder<List<GroupMember>>(
                stream: state.phase2Service.familyMembersStream(
                  family?.id ?? '',
                ),
                builder: (context, memberSnapshot) {
                  final members = memberSnapshot.data ?? const <GroupMember>[];
                  return Column(
                    children: [
                      _header(
                        context,
                        state,
                        family,
                        members,
                        memberSnapshot.hasError,
                      ),
                      Expanded(
                        child: _body(
                          context,
                          state,
                          familySnapshot,
                          family,
                          memberSnapshot,
                          members,
                          families,
                        ),
                      ),
                      Container(
                        color: const Color(0xFF8E1B1B),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: selectedFamily == null
                                ? null
                                : () => _myFamilySheet(
                                    context,
                                    state,
                                    selectedFamily,
                                    members,
                                  ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5C0E0E),
                              foregroundColor: const Color(0xFFFFD54F),
                              disabledBackgroundColor: const Color(0xFF5C0E0E),
                              disabledForegroundColor: Colors.white54,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              family == null
                                  ? 'My Family'
                                  : '${family.name}  •  My Family',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.body(
                                14,
                                weight: FontWeight.w800,
                                color: const Color(0xFFFFD54F),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _header(
    BuildContext context,
    AppState state,
    FamilyModel? family,
    List<GroupMember> members,
    bool membersError,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(
                  'Family Ranking',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.display(17).copyWith(color: Colors.white),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.search, color: Colors.white),
                onPressed: family == null
                    ? null
                    : () => _searchMembers(context, members),
              ),
              IconButton(
                icon: const Icon(Icons.help, color: Colors.white),
                onPressed: () => _infoDialog(
                  context,
                  'Family ranking',
                  'Only one family is live on Mini Voice Party right now, so there is no multi-family points board yet. Members below are ranked by their real family check-ins.',
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              InkWell(
                onTap: () => _rewardsSheet(context),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: AppTheme.goldGradient,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const PremiumHonorsBadge(size: 20),
                      const SizedBox(width: 4),
                      Text(
                        'Rewards',
                        style: AppTheme.body(
                          12,
                          weight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _familyDp(FamilyModel family, double size) {
    if (CloudinaryService.isValidAvatarUrl(family.avatarUrl)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size / 3),
        child: Image.network(
          family.avatarUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => PremiumFamilyCrest(size: size),
        ),
      );
    }
    return PremiumFamilyCrest(size: size);
  }

  Widget _body(
    BuildContext context,
    AppState state,
    AsyncSnapshot<List<FamilyModel>> familySnapshot,
    FamilyModel? family,
    AsyncSnapshot<List<GroupMember>> memberSnapshot,
    List<GroupMember> members,
    List<FamilyModel> families,
  ) {
    if (familySnapshot.hasError) {
      return _empty(
        Icons.cloud_off,
        'Family could not load',
        'Please check your internet connection and try again.',
      );
    }
    if (!familySnapshot.hasData) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFFD54F)),
      );
    }
    if (family == null) {
      return _empty(
        Icons.family_restroom,
        'No family yet',
        'Create a family for 200,000 coins from the Family screen.',
      );
    }
    final podiumWidth = (MediaQuery.sizeOf(context).width - 48).clamp(
      200.0,
      320.0,
    );
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: podiumWidth,
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: [
              Stack(
                alignment: Alignment.center,
                clipBehavior: Clip.none,
                children: [
                  _familyDp(family, 72),
                  Positioned(
                    bottom: -6,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9A514),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: Text(
                        '1',
                        style: AppTheme.body(
                          11,
                          weight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                family.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTheme.body(
                  16,
                  weight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Lv ${family.level}  •  ${members.length} members',
                style: AppTheme.body(
                  12,
                  weight: FontWeight.w700,
                  color: const Color(0xFFFFD54F),
                ),
              ),
              if (family.description.trim().isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  family.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTheme.body(12, color: Colors.white70),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (families.length > 1)
          SizedBox(
            height: 86,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in families)
                  Container(
                    width: 84,
                    margin: const EdgeInsets.only(right: 10),
                    child: Column(
                      children: [
                        _familyDp(f, 48),
                        const SizedBox(height: 4),
                        Text(
                          f.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: AppTheme.body(
                            11,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Lv ${f.level}',
                          style: AppTheme.body(
                            10,
                            weight: FontWeight.w700,
                            color: const Color(0xFFFFD54F),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: Container(
            decoration: const BoxDecoration(
              color: Color(0xFF4A060D),
              border: Border(
                top: BorderSide(color: Color(0xFFFFD54F), width: 2),
              ),
            ),
            child: memberSnapshot.hasError
                ? _empty(
                    Icons.cloud_off,
                    'Members could not load',
                    'Please check your internet connection and try again.',
                  )
                : !memberSnapshot.hasData
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFFFD54F)),
                  )
                : members.isEmpty
                ? _empty(
                    Icons.people_outline,
                    'No members yet',
                    'Join ${family.name} from the Family screen to appear here.',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    itemCount: members.length,
                    itemBuilder: (_, i) =>
                        _memberRow(context, state, members[i], i),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _memberRow(
    BuildContext context,
    AppState state,
    GroupMember member,
    int index,
  ) {
    final isMe = member.uid == state.authUid;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        border: Border.all(
          color: const Color(0xFFFFD54F).withValues(alpha: 0.55),
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                child: Text(
                  '${index + 1}',
                  style: AppTheme.body(
                    14,
                    weight: FontWeight.w800,
                    color: const Color(0xFFFFD54F),
                  ),
                ),
              ),
              // Real DP + equipped frame from the live profile,
              // not an initial-only circle.
              LiveProfileAvatar(
                uid: member.uid,
                fallback: AppUser(
                  id: 0,
                  uid: member.uid,
                  name: member.nickname,
                  level: member.level,
                  country: member.country,
                  bio: '',
                  avatarUrl: member.avatarUrl,
                ),
                size: 40,
                framed: true,
              ),
            ],
          ),
          title: Text(
            isMe ? '${member.nickname} (You)' : member.nickname,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.body(
              14,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          subtitle: LiveWalletLevels(
            uid: member.uid,
            builder: (context, senderLevel, _, _) => Text(
              '${member.country} • Lv ${senderLevel ?? '--'} • ${member.role}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(12, color: Colors.white70),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.event_available, size: 15, color: AppTheme.gold),
              const SizedBox(width: 4),
              Text(
                '${member.checkInCount}',
                style: AppTheme.body(
                  13,
                  weight: FontWeight.w800,
                  color: const Color(0xFFFFD54F),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(IconData icon, String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: const Color(0xFFFFD54F)),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTheme.display(16).copyWith(color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTheme.body(13, color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  void _searchMembers(BuildContext context, List<GroupMember> members) {
    var query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
              final results = members
                  .where(
                    (member) => member.nickname.toLowerCase().contains(
                      query.trim().toLowerCase(),
                    ),
                  )
                  .toList();
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Search members', style: AppTheme.display(20)),
                    const SizedBox(height: 14),
                    TextField(
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Member name',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (value) => setSheetState(() => query = value),
                    ),
                    const SizedBox(height: 12),
                    if (results.isEmpty)
                      Text(
                        'No members found.',
                        style: AppTheme.body(14, color: AppTheme.muted),
                      )
                    else
                      for (final member in results)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: LiveProfileAvatar(
                            uid: member.uid,
                            fallback: AppUser(
                              id: 0,
                              uid: member.uid,
                              name: member.nickname,
                              level: member.level,
                              country: member.country,
                              bio: '',
                              avatarUrl: member.avatarUrl,
                            ),
                            size: 40,
                            framed: true,
                          ),
                          title: Text(
                            member.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.body(15, weight: FontWeight.w700),
                          ),
                          subtitle: LiveWalletLevels(
                            uid: member.uid,
                            builder: (context, senderLevel, _, _) => Text(
                              '${member.country} • Lv ${senderLevel ?? '--'} • ${member.checkInCount} check-ins',
                              style: AppTheme.body(12, color: AppTheme.muted),
                            ),
                          ),
                        ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _rewardsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Family rewards', style: AppTheme.display(20)),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.emoji_events, color: AppTheme.gold),
                title: Text(
                  'Rewards are not live yet',
                  style: AppTheme.body(15, weight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Family ranking rewards will be announced here when they launch.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _myFamilySheet(
    BuildContext context,
    AppState state,
    FamilyModel family,
    List<GroupMember> members,
  ) {
    final isMember =
        state.myProfile?.familyId == family.id ||
        members.any((member) => member.uid == state.authUid);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My Family', style: AppTheme.display(20)),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppTheme.champagne,
                  child: _familyDp(family, 24),
                ),
                title: Text(
                  family.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.body(16, weight: FontWeight.w800),
                ),
                subtitle: Text(
                  'Lv ${family.level} • ${members.length} members',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isMember
                    ? (family.announcement.trim().isEmpty
                          ? 'You are a member of this family.'
                          : family.announcement)
                    : 'You have not joined this family yet. Join from the Family screen.',
                style: AppTheme.body(14, color: AppTheme.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _infoDialog(BuildContext context, String title, String body) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppTheme.card,
        title: Text(title, style: AppTheme.display(18)),
        content: Text(body, style: AppTheme.body(14, color: AppTheme.muted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close', style: TextStyle(color: AppTheme.gold)),
          ),
        ],
      ),
    );
  }
}
