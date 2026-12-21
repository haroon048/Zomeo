import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/relationship_model.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/error_text.dart';
import '../../services/profile_stats_service.dart';
import '../../services/relationship_service.dart';
import '../../services/social_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/relationship_banner.dart';
import 'follows_screen.dart';
import 'user_profile_screen.dart';

class RelationshipTab extends StatefulWidget {
  final UserProfile profile;

  const RelationshipTab({super.key, required this.profile});

  @override
  State<RelationshipTab> createState() => _RelationshipTabState();
}

class _RelationshipTabState extends State<RelationshipTab> {
  final RelationshipService _service = RelationshipService();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProfile;
    if (Firebase.apps.isEmpty) {
      return _shell(
        context,
        state,
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 36),
          child: Text(
            'The relationship system will be available after you log in.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFFFFE6A3)),
          ),
        ),
      );
    }
    return StreamBuilder<List<RelationshipRecord>>(
      stream: _service.relationshipsStream(widget.profile.uid),
      builder: (context, ownerSnapshot) {
        final ownerRecords = ownerSnapshot.data ?? const [];
        if (me == null || me.uid == widget.profile.uid) {
          return _shell(
            context,
            state,
            _sections(
              ownerRecords: ownerRecords,
              viewerRecords: ownerRecords,
              me: me,
              loading: ownerSnapshot.connectionState == ConnectionState.waiting,
              error: ownerSnapshot.hasError,
            ),
          );
        }
        return StreamBuilder<List<RelationshipRecord>>(
          stream: _service.relationshipsStream(me.uid),
          builder: (context, viewerSnapshot) => _shell(
            context,
            state,
            _sections(
              ownerRecords: ownerRecords,
              viewerRecords: viewerSnapshot.data ?? const [],
              me: me,
              loading:
                  ownerSnapshot.connectionState == ConnectionState.waiting ||
                  viewerSnapshot.connectionState == ConnectionState.waiting,
              error: ownerSnapshot.hasError || viewerSnapshot.hasError,
            ),
          ),
        );
      },
    );
  }

  Widget _shell(BuildContext context, AppState state, Widget child) {
    return Container(
      color: const Color(0xFF211503),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stats(context),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Honors',
                  style: AppTheme.display(20, color: const Color(0xFFFFE6A3)),
                ),
              ),
              const Icon(
                Icons.edit_outlined,
                color: Color(0xFFFFD66B),
                size: 19,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: _HonorBadge(level: widget.profile.level),
          ),
          const SizedBox(height: 20),
          Container(
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFC99A2E)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Center(
                    child: Text(
                      'Profile',
                      style: AppTheme.body(
                        14,
                        weight: FontWeight.w800,
                        color: const Color(0xFFFFE6A3),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF2D59A), Color(0xFFE4BE78)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'Relationship',
                      style: AppTheme.body(
                        14,
                        weight: FontWeight.w900,
                        color: const Color(0xFF3A2708),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _stats(BuildContext context) {
    final uid = widget.profile.uid;
    Widget stat(Stream<int> stream, String label, String tab) {
      return Expanded(
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProfileStatsScreen(
                initialTab: tab,
                uid: uid,
                ownerName: widget.profile.nickname,
              ),
            ),
          ),
          borderRadius: BorderRadius.circular(12),
          child: StreamBuilder<int>(
            stream: Firebase.apps.isEmpty ? null : stream,
            builder: (_, snapshot) => Column(
              children: [
                Text(
                  snapshot.hasError ? '—' : '${snapshot.data ?? 0}',
                  style: AppTheme.display(21, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: AppTheme.body(
                    12.5,
                    weight: FontWeight.w700,
                    color: const Color(0xFFFFE6A3),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        stat(
          ProfileStatsService()
              .visitorsStream(uid)
              .map((items) => items.length),
          'Visitors',
          'Visitors',
        ),
        stat(SocialService().followingCountStream(uid), 'Following', 'Follow'),
        stat(SocialService().followersCountStream(uid), 'Followers', 'Fans'),
      ],
    );
  }

  Widget _sections({
    required List<RelationshipRecord> ownerRecords,
    required List<RelationshipRecord> viewerRecords,
    required UserProfile? me,
    required bool loading,
    required bool error,
  }) {
    if (loading && ownerRecords.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 42),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFD66B)),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(
              'Could not load relationships. Please try again in a little while.',
              style: AppTheme.body(
                13,
                weight: FontWeight.w700,
                color: const Color(0xFFFFB3B3),
              ),
            ),
          ),
        for (final type in RelationshipType.values)
          _section(
            type: type,
            ownerRecord: _recordFor(ownerRecords, type),
            viewerRecord: _recordFor(viewerRecords, type),
            me: me,
          ),
      ],
    );
  }

  RelationshipRecord? _recordFor(
    List<RelationshipRecord> records,
    RelationshipType type,
  ) {
    for (final record in records) {
      if (record.type == type) return record;
    }
    return null;
  }

  Widget _section({
    required RelationshipType type,
    required RelationshipRecord? ownerRecord,
    required RelationshipRecord? viewerRecord,
    required UserProfile? me,
  }) {
    final partnerUid = ownerRecord?.partnerFor(widget.profile.uid) ?? '';
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                type.label,
                style: AppTheme.display(20, color: const Color(0xFFFFE6A3)),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Divider(color: Color(0xFF6B4A0B))),
            ],
          ),
          const SizedBox(height: 10),
          if (ownerRecord == null)
            RelationshipBanner(type: type, owner: widget.profile, partner: null)
          else
            StreamBuilder<UserProfile?>(
              stream: _service.profileStream(partnerUid),
              builder: (context, snapshot) {
                final partner = snapshot.data;
                return RelationshipBanner(
                  type: type,
                  owner: widget.profile,
                  partner: partner,
                  days: ownerRecord.daysAt(DateTime.now()),
                  pending: ownerRecord.isPending,
                  onPartnerTap: partner == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => UserProfileScreen(
                              userId:
                                  int.tryParse(partner.zomeoId) ??
                                  partner.uid.hashCode.abs() % 100000000,
                              profile: partner,
                            ),
                          ),
                        ),
                );
              },
            ),
          const SizedBox(height: 10),
          _actions(
            type: type,
            ownerRecord: ownerRecord,
            viewerRecord: viewerRecord,
            me: me,
          ),
        ],
      ),
    );
  }

  Widget _actions({
    required RelationshipType type,
    required RelationshipRecord? ownerRecord,
    required RelationshipRecord? viewerRecord,
    required UserProfile? me,
  }) {
    if (me == null) return const SizedBox.shrink();
    final isOwn = me.uid == widget.profile.uid;
    final record = ownerRecord;
    final betweenUs =
        record != null &&
        record.involves(me.uid) &&
        record.involves(widget.profile.uid);

    if (record == null) {
      if (isOwn) {
        return _hint('Send a ${type.label} request from a user profile.');
      }
      if (viewerRecord != null) {
        return _hint('Your ${type.label} slot is already occupied.');
      }
      return _goldButton(
        'Request ${type.label}',
        Icons.favorite,
        () => _run(
          () => _service.request(me: me, target: widget.profile, type: type),
          '${type.label} request has been sent.',
        ),
      );
    }

    if (record.isPending && betweenUs) {
      if (record.requestedBy == me.uid) {
        return Row(
          children: [
            Expanded(child: _hint('${type.label} request is pending.')),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => _confirmRemove(
                      record,
                      'Cancel request?',
                      'This ${type.label} request will be cancelled.',
                      me.uid,
                    ),
              child: const Text('Cancel'),
            ),
          ],
        );
      }
      return Row(
        children: [
          Expanded(
            child: _goldButton(
              'Accept ${type.label}',
              Icons.check_circle,
              () => _run(
                () => _service.accept(me: me, record: record),
                '${type.label} has been accepted.',
              ),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _busy
                ? null
                : () => _confirmRemove(
                    record,
                    'Decline request?',
                    'This ${type.label} request will be declined.',
                    me.uid,
                  ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFFFE6A3),
              side: const BorderSide(color: Color(0xFFC99A2E)),
            ),
            child: const Text('Decline'),
          ),
        ],
      );
    }

    if (record.isActive && betweenUs) {
      return Row(
        children: [
          Expanded(
            child: _hint(
              '${type.label} is active • ${record.daysAt(DateTime.now())} Days',
            ),
          ),
          TextButton.icon(
            onPressed: _busy
                ? null
                : () => _confirmRemove(
                    record,
                    'Remove ${type.label}?',
                    'The ${type.label} banner will be removed from both profiles.',
                    me.uid,
                  ),
            icon: const Icon(Icons.heart_broken, size: 17),
            label: const Text('Remove'),
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFFFB3B3),
            ),
          ),
        ],
      );
    }

    if (record.isPending) return _hint('${type.label} request is pending.');
    return _hint('${type.label} is active.');
  }

  Widget _hint(String text) => Text(
    text,
    style: AppTheme.body(
      13,
      weight: FontWeight.w700,
      color: const Color(0xFFFFE6A3),
    ),
  );

  Widget _goldButton(String label, IconData icon, VoidCallback onPressed) {
    return FilledButton.icon(
      onPressed: _busy ? null : onPressed,
      icon: _busy
          ? const SizedBox(
              width: 17,
              height: 17,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFD9A514),
        foregroundColor: const Color(0xFF2A1A03),
        padding: const EdgeInsets.symmetric(vertical: 12),
        textStyle: AppTheme.body(14, weight: FontWeight.w900),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
    );
  }

  Future<void> _confirmRemove(
    RelationshipRecord record,
    String title,
    String body,
    String myUid,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => _service.remove(myUid: myUid, record: record),
      '${record.type.label} has been removed.',
    );
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              friendlyErrorText('Relationship update failed', error),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

class _HonorBadge extends StatelessWidget {
  final int level;

  const _HonorBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/relationship/honors_badge.png',
      width: 86,
      height: 66,
      fit: BoxFit.contain,
    );
  }
}
