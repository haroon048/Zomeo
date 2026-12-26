import 'package:flutter/material.dart';

import '../core/app_localization.dart';
import '../models/app_user.dart';
import '../models/user_profile.dart';
import '../services/relationship_service.dart';
import '../theme/app_theme.dart';
import 'live_identity.dart';

class RankingEntry {
  final String name;
  final String detail;
  final String imageUrl;
  final List<String> uids;

  /// Draw the user's equipped/SVIP/VIP frame around the DP in
  /// the card hole. Room entries show the room cover instead,
  /// so they pass false.
  final bool showFrame;

  const RankingEntry({
    this.name = '',
    this.detail = '',
    this.imageUrl = '',
    this.uids = const [],
    this.showFrame = true,
  });
}

class RankingCard extends StatelessWidget {
  final String title;
  final String asset;
  final List<RankingEntry> entries;
  final String emptyText;
  final VoidCallback onTap;

  const RankingCard({
    super.key,
    required this.title,
    required this.asset,
    required this.entries,
    required this.emptyText,
    required this.onTap,
  });

  static const String cpAsset = 'assets/ranking/cp_ranking.jpg';
  static const String familyAsset = 'assets/ranking/family_ranking.jpg';
  static const String roomAsset = 'assets/ranking/room_ranking.jpg';

  RankingEntry? _entryAt(int rank) =>
      rank < entries.length ? entries[rank] : null;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: title.tr,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 403 / 722,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final height = constraints.maxHeight;
                return ClipRRect(
                  borderRadius: BorderRadius.circular(width * 0.045),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(asset, fit: BoxFit.fill),
                      _dp(
                        entry: _entryAt(0),
                        centerX: width * 0.500,
                        centerY: height * 0.312,
                        diameter: width * 0.318,
                      ),
                      _dp(
                        entry: _entryAt(1),
                        centerX: width * 0.782,
                        centerY: height * 0.455,
                        diameter: width * 0.255,
                      ),
                      _dp(
                        entry: _entryAt(2),
                        centerX: width * 0.218,
                        centerY: height * 0.455,
                        diameter: width * 0.255,
                      ),
                      Positioned(
                        left: width * 0.07,
                        right: width * 0.07,
                        top: height * 0.575,
                        bottom: height * 0.055,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            for (var rank = 0; rank < 3; rank++)
                              _nameRow(rank, _entryAt(rank), width),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _dp({
    required RankingEntry? entry,
    required double centerX,
    required double centerY,
    required double diameter,
  }) {
    if (entry == null) return const SizedBox.shrink();
    return Positioned(
      left: centerX - diameter / 2,
      top: centerY - diameter / 2,
      width: diameter,
      height: diameter,
      child: entry.showFrame && entry.uids.length > 1
          // CP couple in one artwork hole: both DPs with the CP
          // matching frame, each whole frame inside its half
          // so neighbours are never cropped or overlapped.
          ? Row(
              children: [
                for (final uid in entry.uids.take(2))
                  Expanded(
                    child: Center(
                      child: LiveProfileAvatar(
                        uid: uid,
                        fallback: AppUser(
                          id: 0,
                          uid: uid,
                          name: 'Mini Voice Party user',
                          level: 1,
                          country: 'PK',
                          bio: '',
                        ),
                        size: diameter / 3.24,
                        framed: true,
                        frameIdOverride: 'cp-matching-frame',
                      ),
                    ),
                  ),
              ],
            )
          : entry.showFrame && entry.uids.length == 1
          // Whole frame inside the artwork hole: DP sized so
          // the frame box (1.62x) fits the hole exactly, never
          // cropped by the card or overlapping neighbours.
          ? Center(
              child: LiveProfileAvatar(
                uid: entry.uids.first,
                fallback: AppUser(
                  id: 0,
                  uid: entry.uids.first,
                  name: entry.name.isEmpty
                      ? 'Mini Voice Party user'
                      : entry.name,
                  level: 1,
                  country: 'PK',
                  bio: '',
                  avatarUrl: entry.imageUrl,
                ),
                size: diameter / 1.62,
                framed: true,
              ),
            )
          : _ResolvedEntry(
              entry: entry,
              builder: (name, imageUrls) => ClipOval(
                child: imageUrls.length > 1
                    ? Row(
                        children: [
                          Expanded(child: _photo(imageUrls[0], name)),
                          Expanded(child: _photo(imageUrls[1], name)),
                        ],
                      )
                    : _photo(imageUrls.firstOrNull ?? '', name),
              ),
            ),
    );
  }

  Widget _photo(String url, String name) {
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().substring(0, 1).toUpperCase();
    final fallback = Container(
      color: const Color(0xFF3D060D),
      alignment: Alignment.center,
      child: Text(initial, style: AppTheme.display(13, color: AppTheme.gold2)),
    );
    if (url.trim().isEmpty) return fallback;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => fallback,
    );
  }

  Widget _nameRow(int rank, RankingEntry? entry, double width) {
    final medalColors = [
      const Color(0xFFE8B923),
      const Color(0xFFC0C6CE),
      const Color(0xFFC97B3D),
    ];
    final fontSize = (width * 0.082).clamp(8.0, 13.0);
    Widget row(String name, String detail) {
      return Row(
        children: [
          Container(
            width: fontSize * 1.45,
            height: fontSize * 1.45,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: medalColors[rank],
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 0.8),
            ),
            child: Text(
              '${rank + 1}',
              style: AppTheme.body(
                fontSize * 0.82,
                weight: FontWeight.w900,
                color: AppTheme.darkText,
              ),
            ),
          ),
          SizedBox(width: width * 0.035),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      AppTheme.body(
                        fontSize,
                        weight: FontWeight.w900,
                        color: Colors.white,
                      ).copyWith(
                        shadows: const [
                          Shadow(color: Colors.black87, blurRadius: 4),
                        ],
                      ),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppTheme.body(
                          fontSize * 0.78,
                          weight: FontWeight.w700,
                          color: AppTheme.champagne,
                        ).copyWith(
                          shadows: const [
                            Shadow(color: Colors.black87, blurRadius: 4),
                          ],
                        ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    if (entry == null) {
      return row(rank == 0 ? emptyText.tr : '—', '');
    }
    return _ResolvedEntry(
      entry: entry,
      builder: (name, _) => row(name, entry.detail),
    );
  }
}

class _ResolvedEntry extends StatelessWidget {
  final RankingEntry entry;
  final Widget Function(String name, List<String> imageUrls) builder;

  const _ResolvedEntry({required this.entry, required this.builder});

  @override
  Widget build(BuildContext context) {
    final uids = entry.uids.where((uid) => uid.isNotEmpty).toList();
    if (uids.isEmpty) {
      return builder(entry.name.isEmpty ? '—' : entry.name, [entry.imageUrl]);
    }
    if (uids.length == 1) {
      return StreamBuilder<UserProfile?>(
        stream: RelationshipService().profileStream(uids.first),
        builder: (context, snapshot) {
          final profile = snapshot.data;
          final name = entry.name.isNotEmpty
              ? entry.name
              : (profile?.nickname ?? '');
          final image = entry.imageUrl.isNotEmpty
              ? entry.imageUrl
              : (profile?.avatarUrl ?? '');
          return builder(name.isEmpty ? 'Loading…' : name, [image]);
        },
      );
    }
    return StreamBuilder<UserProfile?>(
      stream: RelationshipService().profileStream(uids[0]),
      builder: (context, firstSnapshot) {
        return StreamBuilder<UserProfile?>(
          stream: RelationshipService().profileStream(uids[1]),
          builder: (context, secondSnapshot) {
            final first = firstSnapshot.data;
            final second = secondSnapshot.data;
            final names = [
              if (first?.nickname.isNotEmpty == true) first!.nickname,
              if (second?.nickname.isNotEmpty == true) second!.nickname,
            ];
            return builder(
              entry.name.isNotEmpty
                  ? entry.name
                  : (names.isEmpty ? 'Loading…' : names.join(' & ')),
              [first?.avatarUrl ?? '', second?.avatarUrl ?? ''],
            );
          },
        );
      },
    );
  }
}
