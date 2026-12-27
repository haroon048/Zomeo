import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/panel_content.dart';
import '../models/user_profile.dart';

class PanelContentException implements Exception {
  final String message;
  const PanelContentException(this.message);

  @override
  String toString() => message;
}

/// Custom gifts + Home banners. Creation is Global Manager
/// only and goes live immediately (no Owner approval); Owner/
/// Global can hide or delete. Firestore rules enforce the same
/// split, so a lower panel cannot create even with a modified
/// app.
class PanelContentService {
  PanelContentService({FirebaseFirestore? firestore})
    : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  bool get isReady => Firebase.apps.isNotEmpty;

  static bool _isOwner(UserProfile? profile) =>
      profile?.tags.any((t) => t.trim() == 'Owner') ?? false;

  /// Create: Global Manager only.
  static bool canCreate(UserProfile? profile, bool isGlobalManager) =>
      isGlobalManager;

  /// Hide/delete: Owner or Global Manager.
  static bool canModerate(UserProfile? profile, bool isGlobalManager) =>
      isGlobalManager || _isOwner(profile);

  // ---- Custom gifts ----

  Stream<List<CustomGift>> customGiftsStream() {
    if (!isReady) return Stream.value(const []);
    return firestore.collection('customGifts').limit(200).snapshots().map((
      snap,
    ) {
      final gifts = snap.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        final created = data['createdAt'];
        if (created is Timestamp) data['createdAt'] = created.toDate();
        return CustomGift.fromMap(doc.id, data);
      }).toList();
      gifts.sort(
        (a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)),
      );
      return gifts;
    });
  }

  Future<String> createGift({
    required UserProfile actor,
    required bool isGlobalManager,
    required String name,
    required int price,
    required String category,
    required String mediaUrl,
    required String mediaType,
    required String animation,
  }) async {
    if (!canCreate(actor, isGlobalManager)) {
      throw const PanelContentException(
        'Sirf Global Manager gift create kar sakta hai.',
      );
    }
    final error = CustomGift.validate(
      name: name,
      price: price,
      category: category,
      mediaType: mediaType,
      mediaBytes: 1,
      videoSeconds: null,
    );
    if (error != null) throw PanelContentException(error);
    if (mediaUrl.isEmpty) {
      throw const PanelContentException(
        'Gift image ya video pehle upload karein.',
      );
    }
    final ref = firestore.collection('customGifts').doc();
    await ref.set({
      'name': name.trim(),
      'price': price,
      'category': category,
      'mediaUrl': mediaUrl,
      'mediaType': mediaType,
      'animation': CustomGift.animations.contains(animation)
          ? animation
          : 'none',
      'enabled': true,
      'createdBy': actor.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> setGiftEnabled({
    required UserProfile actor,
    required bool isGlobalManager,
    required String giftId,
    required bool enabled,
  }) async {
    if (!canModerate(actor, isGlobalManager)) {
      throw const PanelContentException(
        'Sirf Owner ya Global Manager gift hide/show kar sakta hai.',
      );
    }
    await firestore.collection('customGifts').doc(giftId).update({
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteGift({
    required UserProfile actor,
    required bool isGlobalManager,
    required String giftId,
  }) async {
    if (!canModerate(actor, isGlobalManager)) {
      throw const PanelContentException(
        'Sirf Owner ya Global Manager gift delete kar sakta hai.',
      );
    }
    await firestore.collection('customGifts').doc(giftId).delete();
  }

  // ---- Home banners ----

  Stream<List<HomeBanner>> bannersStream() {
    if (!isReady) return Stream.value(const []);
    return firestore.collection('homeBanners').limit(50).snapshots().map((
      snap,
    ) {
      final banners = snap.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        final created = data['createdAt'];
        if (created is Timestamp) data['createdAt'] = created.toDate();
        return HomeBanner.fromMap(doc.id, data);
      }).toList();
      banners.sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        if (order != 0) return order;
        return (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0))
            .compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0));
      });
      return banners;
    });
  }

  Future<String> createBanner({
    required UserProfile actor,
    required bool isGlobalManager,
    required String imageUrl,
    required String title,
    required String actionType,
    required String actionValue,
  }) async {
    if (!canCreate(actor, isGlobalManager)) {
      throw const PanelContentException(
        'Sirf Global Manager banner upload kar sakta hai.',
      );
    }
    final error = HomeBanner.validate(
      actionType: actionType,
      actionValue: actionValue,
      imageBytes: 1,
    );
    if (error != null) throw PanelContentException(error);
    if (imageUrl.isEmpty) {
      throw const PanelContentException('Banner image pehle upload karein.');
    }
    final ref = firestore.collection('homeBanners').doc();
    await ref.set({
      'imageUrl': imageUrl,
      'title': title.trim(),
      'actionType': actionType,
      'actionValue': actionType == 'whatsapp'
          ? HomeBanner.cleanWhatsApp(actionValue)
          : actionValue.trim(),
      'enabled': true,
      'sortOrder': 0,
      'createdBy': actor.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> setBannerEnabled({
    required UserProfile actor,
    required bool isGlobalManager,
    required String bannerId,
    required bool enabled,
  }) async {
    if (!canModerate(actor, isGlobalManager)) {
      throw const PanelContentException(
        'Sirf Owner ya Global Manager banner hide/show kar sakta hai.',
      );
    }
    await firestore.collection('homeBanners').doc(bannerId).update({
      'enabled': enabled,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteBanner({
    required UserProfile actor,
    required bool isGlobalManager,
    required String bannerId,
  }) async {
    if (!canModerate(actor, isGlobalManager)) {
      throw const PanelContentException(
        'Sirf Owner ya Global Manager banner delete kar sakta hai.',
      );
    }
    await firestore.collection('homeBanners').doc(bannerId).delete();
  }
}
