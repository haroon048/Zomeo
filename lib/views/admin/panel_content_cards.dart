import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../models/panel_content.dart';
import '../../providers/app_state.dart';
import '../../services/cloudinary_service.dart';
import '../../services/error_text.dart';
import '../../services/panel_content_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_popup.dart';
import '../../widgets/gift_art.dart';
import '../../widgets/pro_widgets.dart';

/// Gift Creation (Global Manager Panel): image/video gift with
/// name, price (min 10 coins), category and animation. Confirm
/// karte hi gift direct live room gift bar mein aata hai —
/// Owner approval nahi. Owner/Global sirf hide/delete kar
/// sakte hain ([canCreate] false for Owner-only view).
class GiftCreationCard extends StatefulWidget {
  final bool canCreate;

  const GiftCreationCard({super.key, this.canCreate = true});

  @override
  State<GiftCreationCard> createState() => _GiftCreationCardState();
}

class _GiftCreationCardState extends State<GiftCreationCard> {
  final PanelContentService _service = PanelContentService();
  final CloudinaryService _cloudinary = CloudinaryService();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _priceCtrl = TextEditingController();
  String _category = 'Popular';
  String _animation = 'pop';
  XFile? _media;
  bool _isVideo = false;
  int _mediaBytes = 0;
  double? _videoSeconds;
  bool _busy = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _priceCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick(bool video) async {
    final picker = ImagePicker();
    final file = video
        ? await picker.pickVideo(source: ImageSource.gallery)
        : await picker.pickImage(source: ImageSource.gallery);
    if (file == null || !mounted) return;
    final bytes = await file.length();
    double? seconds;
    if (video) {
      final controller = VideoPlayerController.file(File(file.path));
      try {
        await controller.initialize();
        seconds = controller.value.duration.inMilliseconds / 1000;
      } catch (_) {
        seconds = null;
      } finally {
        await controller.dispose();
      }
    }
    if (!mounted) return;
    setState(() {
      _media = file;
      _isVideo = video;
      _mediaBytes = bytes;
      _videoSeconds = seconds;
    });
    final error = CustomGift.validate(
      name: _nameCtrl.text.trim().isEmpty ? 'Gift' : _nameCtrl.text,
      price: 10,
      category: _category,
      mediaType: video ? 'video' : 'image',
      mediaBytes: bytes,
      videoSeconds: seconds,
    );
    if (error != null && mounted) AppPopup.show(context, error);
  }

  Future<void> _create(AppState state) async {
    final profile = state.myProfile;
    if (profile == null) return;
    final price = int.tryParse(_priceCtrl.text.trim());
    final error = _media == null
        ? 'Gift image ya video choose karein.'
        : CustomGift.validate(
            name: _nameCtrl.text,
            price: price,
            category: _category,
            mediaType: _isVideo ? 'video' : 'image',
            mediaBytes: _mediaBytes,
            videoSeconds: _videoSeconds,
          );
    if (error != null) {
      AppPopup.show(context, error);
      return;
    }
    setState(() => _busy = true);
    try {
      final url = await _cloudinary.uploadGiftMedia(
        file: _media!,
        uid: profile.uid,
        isVideo: _isVideo,
      );
      await _service.createGift(
        actor: profile,
        isGlobalManager: state.isGlobalManager,
        name: _nameCtrl.text,
        price: price!,
        category: _category,
        mediaUrl: url,
        mediaType: _isVideo ? 'video' : 'image',
        animation: _animation,
      );
      if (!mounted) return;
      setState(() {
        _media = null;
        _mediaBytes = 0;
        _videoSeconds = null;
        _nameCtrl.clear();
        _priceCtrl.clear();
      });
      AppPopup.success(
        context,
        'Gift live ho gaya hai. Room gift bar mein abhi show hoga.',
      );
    } catch (error) {
      if (!mounted) return;
      AppPopup.show(
        context,
        friendlyErrorText('Gift create nahi ho saka', error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Gift Creation', style: AppTheme.display(17)),
          const SizedBox(height: 4),
          Text(
            widget.canCreate
                ? 'Image ya video gift banayein. Confirm karte hi '
                      'gift direct live room gift bar mein aayega. '
                      'Video maximum 10 seconds, 5 MB. Price kam se '
                      'kam 10 coins.'
                : 'Live custom gifts. Owner sirf hide/delete kar '
                      'sakta hai; naya gift Global Manager banata hai.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          if (widget.canCreate) ...[
            const SizedBox(height: 12),
            if (_media != null)
              Center(
                child: Column(
                  children: [
                    if (_isVideo)
                      const Icon(
                        Icons.play_circle_fill,
                        size: 72,
                        color: AppTheme.gold2,
                      )
                    else
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          File(_media!.path),
                          width: 110,
                          height: 110,
                          fit: BoxFit.contain,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      'Preview • ${_isVideo ? 'Video' : 'Image'}'
                      '${_videoSeconds == null ? '' : ' • ${_videoSeconds!.toStringAsFixed(1)} sec'}'
                      ' • ${(_mediaBytes / (1024 * 1024)).toStringAsFixed(2)} MB'
                      ' • Animation: $_animation',
                      style: AppTheme.body(12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pick(false),
                    icon: const Icon(Icons.image_outlined),
                    label: const Text('Gift Image'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : () => _pick(true),
                    icon: const Icon(Icons.videocam_outlined),
                    label: const Text('Gift Video'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Gift name',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _priceCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Gift price (coins, minimum 10)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      isDense: true,
                    ),
                    items: [
                      for (final category in CustomGift.categories)
                        DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _category = value ?? _category),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _animation,
                    decoration: const InputDecoration(
                      labelText: 'Animation',
                      isDense: true,
                    ),
                    items: [
                      for (final animation in CustomGift.animations)
                        DropdownMenuItem(
                          value: animation,
                          child: Text(animation),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => _animation = value ?? _animation),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : () => _create(state),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: AppTheme.darkText,
                ),
                child: Text(
                  _busy ? 'Creating...' : 'Create Gift — Live Karein',
                  style: AppTheme.body(14, weight: FontWeight.w900),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text('Live Custom Gifts', style: AppTheme.display(15)),
          const SizedBox(height: 6),
          StreamBuilder<List<CustomGift>>(
            stream: _service.customGiftsStream(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(
                  'Custom gifts could not load.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              if (!snap.hasData) {
                return const CircularProgressIndicator(color: AppTheme.gold);
              }
              if (snap.data!.isEmpty) {
                return Text(
                  'Abhi koi custom gift nahi banaya gaya.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              return Column(
                children: [
                  for (final gift in snap.data!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          GiftArt(gift: gift.toGift(), size: 46),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${gift.name} • ${gift.category} • '
                              '${gift.mediaType} • ${gift.animation}'
                              '${gift.enabled ? '' : ' • Hidden'}',
                              style: AppTheme.body(
                                13,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CoinIcon(size: 16),
                              const SizedBox(width: 3),
                              Text(
                                state.formatNumber(gift.price),
                                style: AppTheme.body(
                                  13,
                                  weight: FontWeight.w900,
                                  color: AppTheme.gold2,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            tooltip: gift.enabled ? 'Hide gift' : 'Show gift',
                            icon: Icon(
                              gift.enabled
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppTheme.gold2,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _moderate(
                                    state,
                                    () => _service.setGiftEnabled(
                                      actor: state.myProfile!,
                                      isGlobalManager: state.isGlobalManager,
                                      giftId: gift.id,
                                      enabled: !gift.enabled,
                                    ),
                                    gift.enabled
                                        ? 'Gift hide ho gaya. Gift bar se gayab hai.'
                                        : 'Gift dobara live hai.',
                                  ),
                          ),
                          IconButton(
                            tooltip: 'Delete gift',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _moderate(
                                    state,
                                    () => _service.deleteGift(
                                      actor: state.myProfile!,
                                      isGlobalManager: state.isGlobalManager,
                                      giftId: gift.id,
                                    ),
                                    'Gift delete ho gaya. Purani history '
                                    'waisi hi rahegi.',
                                  ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _moderate(
    AppState state,
    Future<void> Function() action,
    String done,
  ) async {
    if (state.myProfile == null) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) AppPopup.success(context, done);
    } catch (error) {
      if (mounted) {
        AppPopup.show(
          context,
          friendlyErrorText('Gift update nahi ho saka', error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// Home Banner (Global Manager Panel): image upload with a
/// click action — WhatsApp number, Room ID, or none. Owner/
/// Global can hide/delete.
class HomeBannerCard extends StatefulWidget {
  final bool canCreate;

  const HomeBannerCard({super.key, this.canCreate = true});

  @override
  State<HomeBannerCard> createState() => _HomeBannerCardState();
}

class _HomeBannerCardState extends State<HomeBannerCard> {
  final PanelContentService _service = PanelContentService();
  final CloudinaryService _cloudinary = CloudinaryService();
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _valueCtrl = TextEditingController();
  String _actionType = 'none';
  XFile? _image;
  int _imageBytes = 0;
  bool _busy = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _valueCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 95,
    );
    if (file == null || !mounted) return;
    final bytes = await file.length();
    if (!mounted) return;
    setState(() {
      _image = file;
      _imageBytes = bytes;
    });
    final error = HomeBanner.validate(
      actionType: 'none',
      actionValue: '',
      imageBytes: bytes,
    );
    if (error != null && mounted) AppPopup.show(context, error);
  }

  Future<void> _create(AppState state) async {
    final profile = state.myProfile;
    if (profile == null) return;
    final error = _image == null
        ? 'Banner image choose karein.'
        : HomeBanner.validate(
            actionType: _actionType,
            actionValue: _valueCtrl.text,
            imageBytes: _imageBytes,
          );
    if (error != null) {
      AppPopup.show(context, error);
      return;
    }
    setState(() => _busy = true);
    try {
      final url = await _cloudinary.uploadBannerImage(
        file: _image!,
        uid: profile.uid,
      );
      await _service.createBanner(
        actor: profile,
        isGlobalManager: state.isGlobalManager,
        imageUrl: url,
        title: _titleCtrl.text,
        actionType: _actionType,
        actionValue: _valueCtrl.text,
      );
      if (!mounted) return;
      setState(() {
        _image = null;
        _imageBytes = 0;
        _titleCtrl.clear();
        _valueCtrl.clear();
        _actionType = 'none';
      });
      AppPopup.success(context, 'Banner Home par live ho gaya hai.');
    } catch (error) {
      if (!mounted) return;
      AppPopup.show(
        context,
        friendlyErrorText('Banner upload nahi ho saka', error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return ProCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Home Banner', style: AppTheme.display(17)),
          const SizedBox(height: 4),
          Text(
            widget.canCreate
                ? 'Home top carousel ke liye banner image upload '
                      'karein. Click par WhatsApp number, Room ID, '
                      'ya koi action nahi — jo choose karein wahi '
                      'khulega.'
                : 'Live Home banners. Owner sirf hide/delete kar '
                      'sakta hai; naya banner Global Manager lagata hai.',
            style: AppTheme.body(12, color: AppTheme.muted),
          ),
          if (widget.canCreate) ...[
            const SizedBox(height: 12),
            if (_image != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.file(
                  File(_image!.path),
                  width: double.infinity,
                  height: 130,
                  fit: BoxFit.cover,
                ),
              ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pick,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Banner Image Choose Karein'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Banner title (optional)',
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _actionType,
              decoration: const InputDecoration(
                labelText: 'Banner click action',
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(value: 'none', child: Text('Koi action nahi')),
                DropdownMenuItem(
                  value: 'whatsapp',
                  child: Text('WhatsApp number khule'),
                ),
                DropdownMenuItem(value: 'room', child: Text('Room join ho')),
              ],
              onChanged: (value) =>
                  setState(() => _actionType = value ?? 'none'),
            ),
            if (_actionType != 'none') ...[
              const SizedBox(height: 10),
              TextField(
                controller: _valueCtrl,
                keyboardType: _actionType == 'whatsapp'
                    ? TextInputType.phone
                    : TextInputType.text,
                decoration: InputDecoration(
                  labelText: _actionType == 'whatsapp'
                      ? 'WhatsApp number (country code ke saath)'
                      : 'Room ID',
                  hintText: _actionType == 'whatsapp'
                      ? '923001234567'
                      : 'Room number ya Room ID',
                  isDense: true,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : () => _create(state),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.gold,
                  foregroundColor: AppTheme.darkText,
                ),
                child: Text(
                  _busy ? 'Uploading...' : 'Banner Live Karein',
                  style: AppTheme.body(14, weight: FontWeight.w900),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text('Live Banners', style: AppTheme.display(15)),
          const SizedBox(height: 6),
          StreamBuilder<List<HomeBanner>>(
            stream: _service.bannersStream(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Text(
                  'Banners could not load.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              if (!snap.hasData) {
                return const CircularProgressIndicator(color: AppTheme.gold);
              }
              if (snap.data!.isEmpty) {
                return Text(
                  'Abhi koi banner nahi lagaya gaya. Home par '
                  'khaali jagah bhi nahi dikhegi.',
                  style: AppTheme.body(12.5, color: AppTheme.muted),
                );
              }
              return Column(
                children: [
                  for (final banner in snap.data!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              CloudinaryService.sharpBannerUrl(
                                banner.imageUrl,
                              ),
                              width: 86,
                              height: 44,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const SizedBox(
                                width: 86,
                                height: 44,
                                child: Icon(Icons.image_not_supported),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${banner.title.isEmpty ? 'Banner' : banner.title}'
                              ' • ${banner.actionType}'
                              '${banner.actionValue.isEmpty ? '' : ' ${banner.actionValue}'}'
                              '${banner.enabled ? '' : ' • Hidden'}',
                              style: AppTheme.body(
                                13,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: banner.enabled
                                ? 'Hide banner'
                                : 'Show banner',
                            icon: Icon(
                              banner.enabled
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppTheme.gold2,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _moderate(
                                    state,
                                    () => _service.setBannerEnabled(
                                      actor: state.myProfile!,
                                      isGlobalManager: state.isGlobalManager,
                                      bannerId: banner.id,
                                      enabled: !banner.enabled,
                                    ),
                                    banner.enabled
                                        ? 'Banner hide ho gaya.'
                                        : 'Banner dobara live hai.',
                                  ),
                          ),
                          IconButton(
                            tooltip: 'Delete banner',
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                            ),
                            onPressed: _busy
                                ? null
                                : () => _moderate(
                                    state,
                                    () => _service.deleteBanner(
                                      actor: state.myProfile!,
                                      isGlobalManager: state.isGlobalManager,
                                      bannerId: banner.id,
                                    ),
                                    'Banner delete ho gaya.',
                                  ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _moderate(
    AppState state,
    Future<void> Function() action,
    String done,
  ) async {
    if (state.myProfile == null) return;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) AppPopup.success(context, done);
    } catch (error) {
      if (mounted) {
        AppPopup.show(
          context,
          friendlyErrorText('Banner update nahi ho saka', error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
