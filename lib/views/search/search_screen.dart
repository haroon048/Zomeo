import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/room_model.dart';
import '../../models/user_profile.dart';
import '../../providers/app_state.dart';
import '../../services/room_service.dart';
import '../../services/social_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/pro_widgets.dart';
import '../../widgets/golden_id_badge.dart';
import '../../widgets/live_identity.dart';
import '../../widgets/room_card.dart';
import '../profile/user_profile_screen.dart';
import '../../widgets/app_popup.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  String _q = '';
  String _tab = 'Rooms';
  bool _loading = false;
  String? _error;
  List<RoomModel> _rooms = [];
  List<UserProfile> _users = [];

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() => _q = value);
    _debounce?.cancel();
    if (value.trim().isEmpty) {
      setState(() {
        _rooms = [];
        _users = [];
        _loading = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
  }

  Future<void> _search(String value) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        RoomService().searchRooms(value),
        SocialService().searchUsers(value),
      ]);
      if (!mounted || _ctrl.text != value) return;
      setState(() {
        _rooms = results[0] as List<RoomModel>;
        _users = results[1] as List<UserProfile>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error =
            'Search could not be completed. Please check your internet connection and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final q = _q.trim();
    return Scaffold(
      backgroundColor: AppTheme.card,
      appBar: AppBar(
        backgroundColor: AppTheme.card,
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
              hintText: 'Search rooms or people',
              hintStyle: AppTheme.body(14, color: AppTheme.muted),
              prefixIcon: const Icon(
                Icons.search,
                color: AppTheme.muted,
                size: 20,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
            onChanged: _onChanged,
          ),
        ),
      ),
      body: ProBackground(
        child: SingleChildScrollView(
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? AppTheme.selectionGradient
                              : null,
                          color: selected ? null : AppTheme.card2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: selected
                                ? Colors.transparent
                                : AppTheme.line,
                          ),
                        ),
                        child: Text(
                          t,
                          style: AppTheme.body(
                            13,
                            weight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: selected
                                ? AppTheme.darkText
                                : AppTheme.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              if (q.isEmpty) ...[
                Text(
                  'Search by room title or nickname',
                  style: AppTheme.body(
                    13,
                    weight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Results come from real Mini Voice Party users and rooms.',
                  style: AppTheme.body(13, color: AppTheme.muted),
                ),
              ] else if (_loading) ...[
                const Padding(
                  padding: EdgeInsets.all(36),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ] else if (_error != null) ...[
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: AppTheme.body(13, color: AppTheme.err),
                    ),
                  ),
                ),
              ] else if (_rooms.isEmpty && _users.isEmpty) ...[
                const SizedBox(height: 36),
                const Center(
                  child: Icon(Icons.search, size: 56, color: AppTheme.gold),
                ),
                Center(
                  child: Text(
                    'No results for "$_q"',
                    style: AppTheme.display(16),
                  ),
                ),
                Center(
                  child: Text(
                    'Try the start of a room title or nickname.',
                    style: AppTheme.body(13, color: AppTheme.muted),
                  ),
                ),
              ] else if (_tab == 'Rooms') ...[
                if (_rooms.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                        'No rooms match "$_q"',
                        style: AppTheme.body(14, color: AppTheme.muted),
                      ),
                    ),
                  )
                else ...[
                  Text(
                    'Rooms',
                    style: AppTheme.body(
                      12,
                      weight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  ),
                  ..._rooms.map((room) => RoomCard(room: room)),
                ],
                if (_users.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'People',
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w700,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  ..._users.map((user) => _userRow(context, state, user)),
                ],
              ] else ...[
                if (_users.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: Center(
                      child: Text(
                        'No hosts match "$_q"',
                        style: AppTheme.body(14, color: AppTheme.muted),
                      ),
                    ),
                  )
                else ...[
                  Text(
                    'Hosts',
                    style: AppTheme.body(
                      12,
                      weight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  ),
                  ..._users.map((user) => _userRow(context, state, user)),
                ],
                if (_rooms.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Rooms',
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w700,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  ..._rooms.map((room) => RoomCard(room: room)),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _userRow(BuildContext context, AppState state, UserProfile profile) {
    final isFollowing = state.followingUids.contains(profile.uid);
    final isMe = profile.uid == state.authUid;
    final user = AppUser(
      id: int.tryParse(profile.zomeoId) ?? 0,
      uid: profile.uid,
      name: profile.nickname,
      level: profile.level,
      country: profile.country,
      bio: profile.bio,
      avatarUrl: profile.avatarUrl,
      avatarPreset: profile.avatarPreset,
      equippedFrameId: profile.equippedFrameId,
      equippedSeatFrameId: profile.equippedSeatFrameId,
      vipTier: profile.vipTier,
      svipTier: profile.svipTier,
      goldenId: profile.goldenId,
      zomeoId: profile.zomeoId,
      tags: profile.tags,
    );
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
          leading: LiveProfileAvatar(uid: profile.uid, fallback: user, size: 44, framed: true),
          title: Text(
            profile.nickname,
            style: AppTheme.body(14, weight: FontWeight.w700),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                profile.bio,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.body(12, color: AppTheme.muted),
              ),
              if (profile.goldenId)
                GoldenIdBadge(id: profile.zomeoId, scale: 0.7),
              LiveProfileTags(
                uid: profile.uid,
                vipTier: profile.vipTier,
                svipTier: profile.svipTier,
                tags: profile.tags,
                compact: true,
                alignment: WrapAlignment.start,
              ),
            ],
          ),
          trailing: isMe
              ? null
              : SizedBox(
                  height: 32,
                  child: ElevatedButton(
                    onPressed: () async {
                      try {
                        await state.toggleFollowUid(profile.uid);
                      } catch (_) {
                        if (context.mounted) {
                          AppPopup.show(context, 'Follow update failed.');
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isFollowing
                          ? AppTheme.card2
                          : AppTheme.gold,
                      foregroundColor: isFollowing
                          ? AppTheme.muted
                          : AppTheme.darkText,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      isFollowing ? 'Following' : 'Follow',
                      style: AppTheme.body(
                        12,
                        weight: FontWeight.w800,
                        color: isFollowing ? AppTheme.muted : AppTheme.darkText,
                      ),
                    ),
                  ),
                ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  UserProfileScreen(userId: user.id, profile: profile),
            ),
          ),
        ),
      ),
    );
  }
}
