import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/relationship_model.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import 'avatar_widget.dart';

AppUser relationshipAppUser(UserProfile profile) => AppUser(
  id: int.tryParse(profile.zomeoId) ?? profile.uid.hashCode.abs() % 100000000,
  uid: profile.uid,
  name: profile.nickname.isEmpty ? 'Zomeo user' : profile.nickname,
  level: profile.level,
  country: profile.country,
  bio: profile.bio,
  avatarUrl: profile.avatarUrl,
  avatarPreset: profile.avatarPreset,
  equippedFrameId: profile.equippedFrameId,
  vipTier: profile.vipTier,
  svipTier: profile.svipTier,
);

/// Native relationship card. The supplied artwork is used only as a
/// decorative banner strip at the top; both users, names and the days
/// counter are real widgets laid out professionally below it.
class RelationshipBanner extends StatelessWidget {
  final RelationshipType type;
  final UserProfile owner;
  final UserProfile? partner;
  final int days;
  final bool pending;
  final bool profileBanner;
  final VoidCallback? onPartnerTap;

  const RelationshipBanner({
    super.key,
    required this.type,
    required this.owner,
    required this.partner,
    this.days = 0,
    this.pending = false,
    this.profileBanner = false,
    this.onPartnerTap,
  });

  @override
  Widget build(BuildContext context) {
    final asset = switch (type) {
      RelationshipType.cp =>
        profileBanner
            ? 'assets/relationship/cp_profile.png'
            : 'assets/relationship/cp_panel.png',
      RelationshipType.brother => 'assets/relationship/brother_panel.png',
      RelationshipType.sister => 'assets/relationship/sister_panel.png',
    };
    final colors = switch (type) {
      RelationshipType.cp => const [Color(0xFF3A1408), Color(0xFF211503)],
      RelationshipType.brother => const [Color(0xFF0A1E42), Color(0xFF020A1E)],
      RelationshipType.sister => const [Color(0xFF420A1E), Color(0xFF2B020C)],
    };
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFC99A2E), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: profileBanner ? 44 : 56,
            width: double.infinity,
            child: Image.asset(asset, fit: BoxFit.cover),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(
              children: [
                Expanded(child: _person(owner, null)),
                _center(),
                Expanded(child: _person(partner, onPartnerTap)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _center() {
    return SizedBox(
      width: 74,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            type == RelationshipType.cp
                ? Icons.favorite
                : Icons.handshake_outlined,
            color: const Color(0xFFFFD66B),
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            pending ? 'Pending' : '$days',
            style: AppTheme.display(
              pending ? 13 : 20,
              color: const Color(0xFFFFE6A3),
            ),
          ),
          if (!pending)
            Text(
              'Days',
              style: AppTheme.body(
                11,
                weight: FontWeight.w800,
                color: const Color(0xFFFFE6A3),
              ),
            ),
        ],
      ),
    );
  }

  Widget _person(UserProfile? profile, VoidCallback? onTap) {
    final name = profile == null || profile.nickname.trim().isEmpty
        ? 'Waiting'
        : profile.nickname.trim();
    return InkWell(
      onTap: profile == null ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (profile == null)
            Container(
              width: 58,
              height: 58,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
                border: Border.all(
                  color: const Color(0xFFC99A2E),
                  width: 1.4,
                ),
              ),
              child: const Icon(
                Icons.person_add_alt_1_outlined,
                color: Color(0xFFFFD66B),
                size: 26,
              ),
            )
          else
            AvatarWidget(
              user: relationshipAppUser(profile),
              size: 58,
              framed: true,
            ),
          const SizedBox(height: 7),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTheme.body(
              13.5,
              weight: FontWeight.w900,
              color: profile == null
                  ? const Color(0xFFB8A77A)
                  : const Color(0xFFFFE6A3),
            ),
          ),
          if (profile != null && profile.zomeoId.isNotEmpty)
            Text(
              'ID ${profile.zomeoId}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.body(
                11,
                weight: FontWeight.w700,
                color: const Color(0xFFD8C58F),
              ),
            ),
        ],
      ),
    );
  }
}
