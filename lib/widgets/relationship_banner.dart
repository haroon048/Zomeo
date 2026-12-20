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
);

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
    final isCp = type == RelationshipType.cp;
    final aspect = isCp ? (profileBanner ? 720 / 208 : 560 / 140) : 560 / 264;
    final asset = switch (type) {
      RelationshipType.cp =>
        profileBanner
            ? 'assets/relationship/cp_profile.png'
            : 'assets/relationship/cp_panel.png',
      RelationshipType.brother => 'assets/relationship/brother_panel.png',
      RelationshipType.sister => 'assets/relationship/sister_panel.png',
    };
    return AspectRatio(
      aspectRatio: aspect,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;
          final leftCenter = isCp ? (profileBanner ? 0.225 : 0.221) : 0.245;
          final rightCenter = isCp ? (profileBanner ? 0.775 : 0.779) : 0.755;
          final avatarCenterY = switch (type) {
            RelationshipType.cp => profileBanner ? 0.50 : 0.543,
            RelationshipType.brother => 0.470,
            RelationshipType.sister => 0.515,
          };
          final avatarSize =
              width * (isCp ? (profileBanner ? 0.183 : 0.164) : 0.189);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ColoredBox(
                  color: switch (type) {
                    RelationshipType.cp => const Color(0xFF211503),
                    RelationshipType.brother => const Color(0xFF020A1E),
                    RelationshipType.sister => const Color(0xFF2B020C),
                  },
                ),
              ),
              _avatar(
                width: width,
                height: height,
                centerX: leftCenter,
                centerY: avatarCenterY,
                size: avatarSize,
                profile: owner,
              ),
              _avatar(
                width: width,
                height: height,
                centerX: rightCenter,
                centerY: avatarCenterY,
                size: avatarSize,
                profile: partner,
                onTap: onPartnerTap,
              ),
              Positioned.fill(child: Image.asset(asset, fit: BoxFit.fill)),
              if (isCp) ...[
                Positioned(
                  left: width * 0.40,
                  right: width * 0.40,
                  top: height * (profileBanner ? 0.39 : 0.40),
                  child: Text(
                    pending ? '…' : '$days',
                    textAlign: TextAlign.center,
                    style: AppTheme.display(width * 0.052, color: Colors.white)
                        .copyWith(
                          shadows: const [
                            Shadow(color: Color(0xFF5E0012), blurRadius: 4),
                            Shadow(color: Colors.black54, blurRadius: 6),
                          ],
                        ),
                  ),
                ),
                Positioned(
                  left: width * 0.42,
                  right: width * 0.42,
                  top: height * (profileBanner ? 0.665 : 0.720),
                  child: Text(
                    pending ? 'Pending' : 'Days',
                    textAlign: TextAlign.center,
                    style:
                        AppTheme.body(
                          width * 0.031,
                          weight: FontWeight.w900,
                          color: const Color(0xFFFFE6A3),
                        ).copyWith(
                          shadows: const [
                            Shadow(color: Colors.black, blurRadius: 4),
                          ],
                        ),
                  ),
                ),
              ] else ...[
                _name(width, height, leftCenter, owner.nickname),
                _name(
                  width,
                  height,
                  rightCenter,
                  partner?.nickname ?? 'Waiting',
                  onTap: onPartnerTap,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _avatar({
    required double width,
    required double height,
    required double centerX,
    required double centerY,
    required double size,
    required UserProfile? profile,
    VoidCallback? onTap,
  }) {
    return Positioned(
      left: width * centerX - size / 2,
      top: height * centerY - size / 2,
      width: size,
      height: size,
      child: InkWell(
        onTap: profile == null ? null : onTap,
        customBorder: const CircleBorder(),
        child: profile == null
            ? Container(
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [Color(0xFF5A4315), Color(0xFF211506)],
                  ),
                ),
                child: Icon(
                  Icons.favorite,
                  color: const Color(0xFFFFD66B),
                  size: size * 0.36,
                ),
              )
            : AvatarWidget(user: relationshipAppUser(profile), size: size),
      ),
    );
  }

  Widget _name(
    double width,
    double height,
    double centerX,
    String name, {
    VoidCallback? onTap,
  }) {
    final label = name.trim().isEmpty ? 'Waiting' : name.trim();
    return Positioned(
      left: width * centerX - width * 0.13,
      top: height * (type == RelationshipType.brother ? 0.655 : 0.700),
      width: width * 0.26,
      child: InkWell(
        onTap: onTap,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style:
              AppTheme.body(
                width * 0.040,
                weight: FontWeight.w900,
                color: const Color(0xFFFFE6A3),
              ).copyWith(
                shadows: const [Shadow(color: Colors.black, blurRadius: 5)],
              ),
        ),
      ),
    );
  }
}
