import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/avatar_widget.dart';
import '../../widgets/room_card.dart';
import '../profile/user_profile_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _q = '';
  String _tab = 'Rooms';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final q = _q.trim().toLowerCase();
    final rooms = q.isEmpty
        ? []
        : state.allRooms.where((r) => ('${r.title} ${r.id} ${r.category}').toLowerCase().contains(q)).toList();
    final users = q.isEmpty ? [] : state.users.where((u) => u.name.toLowerCase().contains(q)).toList();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.text),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Container(
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.card2,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: AppTheme.line),
          ),
          child: TextField(
            controller: _ctrl,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search rooms, IDs or people',
              hintStyle: AppTheme.body(14, color: AppTheme.muted),
              prefixIcon: const Icon(Icons.search, color: AppTheme.muted, size: 20),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: ['Rooms', 'Hosts'].map((t) {
                final selected = _tab == t;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: InkWell(
                    onTap: () => setState(() => _tab = t),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: selected ? AppTheme.goldGradient : null,
                        color: selected ? null : AppTheme.card2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: selected ? Colors.transparent : AppTheme.line),
                      ),
                      child: Text(
                        t,
                        style: AppTheme.body(
                          13,
                          weight: selected ? FontWeight.w800 : FontWeight.w600,
                          color: selected ? AppTheme.darkText : AppTheme.muted,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            if (q.isEmpty) ...[
              Text('Recent', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['chai', '48213', 'poetry'].map((x) {
                  return ActionChip(
                    label: Text(x, style: AppTheme.body(13)),
                    backgroundColor: AppTheme.card2,
                    side: const BorderSide(color: AppTheme.line),
                    onPressed: () {
                      _ctrl.text = x;
                      setState(() => _q = x);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text('Suggested hosts', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
              const SizedBox(height: 8),
              ...state.users.take(4).map((u) => _userRow(context, state, u)),
            ] else if (rooms.isEmpty && users.isEmpty) ...[
              const SizedBox(height: 36),
              const Center(child: Icon(Icons.search, size: 56, color: AppTheme.gold)),
              Center(child: Text('No results for "$_q"', style: AppTheme.display(16))),
              Center(
                child: Text(
                  'Check the spelling or try a room ID.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              ),
            ] else if (_tab == 'Rooms') ...[
              if (rooms.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Center(
                    child: Text('No rooms match "$_q"', style: AppTheme.body(14, color: AppTheme.muted)),
                  ),
                )
              else ...[
                Text('Rooms', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
                ...rooms.map((r) => RoomCard(room: r)),
              ],
              if (users.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('People', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
                ),
                ...users.map((u) => _userRow(context, state, u)),
              ],
            ] else ...[
              if (users.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Center(
                    child: Text('No hosts match "$_q"', style: AppTheme.body(14, color: AppTheme.muted)),
                  ),
                )
              else ...[
                Text('Hosts', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
                ...users.map((u) => _userRow(context, state, u)),
              ],
              if (rooms.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Rooms', style: AppTheme.body(12, weight: FontWeight.w700, color: AppTheme.muted)),
                ),
                ...rooms.map((r) => RoomCard(room: r)),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _userRow(BuildContext context, AppState state, dynamic u) {
    final isFollowing = state.following.contains(u.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(color: Colors.transparent, child: ListTile(
        leading: AvatarWidget(user: u, size: 44),
        title: Text(u.name, style: AppTheme.body(14, weight: FontWeight.w700)),
        subtitle: Text(
          u.bio,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTheme.body(12, color: AppTheme.muted),
        ),
        trailing: SizedBox(
          height: 32,
          child: ElevatedButton(
            onPressed: () => state.toggleFollow(u.id),
            style: ElevatedButton.styleFrom(
              backgroundColor: isFollowing ? const Color(0xFFEDEAF2) : AppTheme.gold,
              foregroundColor: isFollowing ? AppTheme.muted : AppTheme.darkText,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
            ),
            child: Text(
              isFollowing ? 'Following' : 'Follow',
              style: AppTheme.body(12, weight: FontWeight.w800, color: isFollowing ? AppTheme.muted : AppTheme.darkText),
            ),
          ),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => UserProfileScreen(userId: u.id)),
        ),
      )),
    );
  }
}
