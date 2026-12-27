import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_user.dart';
import '../models/commission_plan.dart';
import '../providers/app_state.dart';
import '../services/downline_service.dart';
import '../theme/app_theme.dart';
import 'live_identity.dart';
import 'pro_widgets.dart';

/// Downline tracking for every panel: direct team members with
/// weekly/monthly sending, total diamonds (pending + valid),
/// working (green) / not working (red) status from recent
/// sending, search, sort, and tap to open that member's own
/// downline. Real data only; empty means nobody is linked yet.
class DownlineCard extends StatefulWidget {
  /// Whose downline to show. Empty = the signed-in user.
  final String parentUid;
  final String title;

  const DownlineCard({super.key, this.parentUid = '', this.title = ''});

  @override
  State<DownlineCard> createState() => _DownlineCardState();
}

class _DownlineCardState extends State<DownlineCard> {
  final DownlineService _service = DownlineService();
  final TextEditingController _searchCtrl = TextEditingController();
  DownlineSort _sort = DownlineSort.sending;
  Future<List<DownlineRow>>? _future;
  String _loadedFor = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final parentUid = widget.parentUid.isNotEmpty
        ? widget.parentUid
        : (state.myProfile?.uid ?? state.authUid ?? '');
    if (parentUid.isEmpty) return const SizedBox.shrink();
    if (_future == null || _loadedFor != parentUid) {
      _loadedFor = parentUid;
      _future = _service.downline(parentUid);
    }
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title.isNotEmpty ? widget.title : 'My Downline',
                  style: AppTheme.display(17),
                ),
              ),
              IconButton(
                tooltip: 'Refresh downline',
                icon: const Icon(Icons.refresh, color: AppTheme.gold2),
                onPressed: () => setState(() {
                  _future = _service.downline(parentUid);
                }),
              ),
            ],
          ),
          Text(
            'Weekly/monthly sending, total diamonds (pending + '
            'valid) aur working status. Kisi par tap karne se '
            'us ki downline khulti hai.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search name / ID',
                    prefixIcon: Icon(Icons.search, size: 18),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<DownlineSort>(
                value: _sort,
                items: const [
                  DropdownMenuItem(
                    value: DownlineSort.sending,
                    child: Text('Sending'),
                  ),
                  DropdownMenuItem(
                    value: DownlineSort.diamonds,
                    child: Text('Diamonds'),
                  ),
                  DropdownMenuItem(
                    value: DownlineSort.name,
                    child: Text('Name'),
                  ),
                ],
                onChanged: (value) =>
                    setState(() => _sort = value ?? _sort),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<DownlineRow>>(
            future: _future,
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(
                  'Downline could not load. Please try again.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: CircularProgressIndicator(color: AppTheme.gold),
                );
              }
              final rows = DownlineService.searchSort(
                snap.data!,
                query: _searchCtrl.text,
                sort: _sort,
              );
              if (snap.data!.isEmpty) {
                return Text(
                  'Abhi koi downline member linked nahi hai.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              if (rows.isEmpty) {
                return Text(
                  'Search se koi member nahi mila.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              final now = DateTime.now();
              return Column(
                children: [
                  for (final row in rows)
                    _rowTile(context, state, row, now),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _rowTile(
    BuildContext context,
    AppState state,
    DownlineRow row,
    DateTime now,
  ) {
    final working = row.workingAt(now);
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DownlineScreen(parent: row),
        ),
      ),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LiveProfileAvatar(
              uid: row.uid,
              fallback: AppUser(
                id: int.tryParse(row.zomeoId) ?? 0,
                uid: row.uid,
                name: row.name,
                level: 1,
                country: '',
                bio: '',
                avatarUrl: row.avatarUrl,
                zomeoId: row.zomeoId,
              ),
              size: 42,
              framed: true,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: working
                              ? Colors.greenAccent
                              : Colors.redAccent,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${row.name} • '
                          '${CommissionPlan.labelForRole(row.role)}'
                          '${row.zomeoId.isEmpty ? '' : ' • ID ${row.zomeoId}'}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.body(
                            13.5,
                            weight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        working ? 'Working' : 'Not working',
                        style: AppTheme.body(
                          11,
                          weight: FontWeight.w900,
                          color: working
                              ? Colors.greenAccent
                              : Colors.redAccent,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Weekly sending ${state.formatNumber(row.weeklySending)}'
                    ' • Monthly ${state.formatNumber(row.monthlySending)}',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                  Text(
                    'Diamonds ${state.formatNumber(row.totalDiamonds)} '
                    '(valid ${state.formatNumber(row.validDiamonds)} + '
                    'pending ${state.formatNumber(row.pendingDiamonds)})',
                    style: AppTheme.body(12, color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.muted),
          ],
        ),
      ),
    );
  }
}

/// One member's own downline (tap-through from any panel).
class DownlineScreen extends StatelessWidget {
  final DownlineRow parent;

  const DownlineScreen({super.key, required this.parent});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      appBar: PanelAppBar(
        title:
            '${parent.name} — ${CommissionPlan.labelForRole(parent.role)} Downline',
      ),
      body: ProBackground(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            DownlineCard(
              parentUid: parent.uid,
              title: '${parent.name} ki Downline',
            ),
          ],
        ),
      ),
    );
  }
}
