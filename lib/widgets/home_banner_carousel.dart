import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/panel_content.dart';
import '../models/room_model.dart';
import '../providers/app_state.dart';
import '../services/cloudinary_service.dart';
import '../services/panel_content_service.dart';
import '../theme/app_theme.dart';
import '../views/room/room_screen.dart';
import 'app_popup.dart';

/// Home top banner carousel. Banners come live from the
/// Global Manager Panel; auto-slide every 4 seconds, tap
/// opens WhatsApp / joins the Room ID / does nothing, exactly
/// as the panel set it. No banner = no empty space on Home.
class HomeBannerCarousel extends StatefulWidget {
  const HomeBannerCarousel({super.key});

  @override
  State<HomeBannerCarousel> createState() => _HomeBannerCarouselState();
}

class _HomeBannerCarouselState extends State<HomeBannerCarousel> {
  final PanelContentService _service = PanelContentService();
  final PageController _controller = PageController();
  Timer? _timer;
  int _page = 0;
  int _count = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || _count < 2 || !_controller.hasClients) return;
      final next = (_page + 1) % _count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _tap(AppState state, HomeBanner banner) async {
    switch (banner.actionType) {
      case 'whatsapp':
        final uri = banner.whatsappUri;
        if (uri == null) return;
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!opened && mounted) {
          AppPopup.show(
            context,
            'WhatsApp could not open. Please try again.',
          );
        }
      case 'room':
        final value = banner.actionValue.trim();
        if (value.isEmpty) return;
        RoomModel? room = state.roomById(value);
        if (room == null) {
          // Room ID may be the public room number.
          try {
            final snap = await FirebaseFirestore.instance
                .collection('rooms')
                .where('roomNumber', isEqualTo: value)
                .limit(1)
                .get();
            if (snap.docs.isNotEmpty) {
              final doc = snap.docs.first;
              final data = Map<String, dynamic>.from(doc.data());
              final created = data['createdAt'];
              if (created is Timestamp) data['createdAt'] = created.toDate();
              room = RoomModel.fromMap(doc.id, data);
            }
          } catch (_) {
            room = null;
          }
        }
        if (!mounted) return;
        if (room == null) {
          AppPopup.show(context, 'Ye room abhi live nahi hai.');
          return;
        }
        if (room.locked && room.hostUid != state.authUid) {
          AppPopup.show(context, 'Locked room: host invite is required.');
          return;
        }
        state.enterRoomModel(room);
        Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const RoomScreen()));
      default:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return StreamBuilder<List<HomeBanner>>(
      stream: _service.bannersStream(),
      builder: (context, snap) {
        final banners = (snap.data ?? const <HomeBanner>[])
            .where((b) => b.enabled && b.imageUrl.isNotEmpty)
            .toList();
        _count = banners.length;
        if (banners.isEmpty) return const SizedBox.shrink();
        if (_page >= banners.length) _page = 0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: SizedBox(
                  height: 132,
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: banners.length,
                    onPageChanged: (index) => setState(() => _page = index),
                    itemBuilder: (context, index) {
                      final banner = banners[index];
                      return GestureDetector(
                        onTap: () => _tap(state, banner),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              CloudinaryService.sharpBannerUrl(
                                banner.imageUrl,
                              ),
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.high,
                              errorBuilder: (_, _, _) => Container(
                                color: AppTheme.card,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.image_not_supported,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ),
                            if (banner.title.isNotEmpty)
                              Positioned(
                                left: 12,
                                bottom: 10,
                                right: 12,
                                child: Text(
                                  banner.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.display(
                                    16,
                                    color: Colors.white,
                                  ).copyWith(
                                    shadows: const [
                                      Shadow(
                                        color: Colors.black87,
                                        blurRadius: 6,
                                      ),
                                    ],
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
              if (banners.length > 1) ...[
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < banners.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: i == _page ? 18 : 7,
                        height: 7,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        decoration: BoxDecoration(
                          color: i == _page
                              ? AppTheme.gold2
                              : Colors.white.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
