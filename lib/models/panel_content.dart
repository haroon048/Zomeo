import 'gift_model.dart';

/// A gift created from the Global Manager Panel
/// (`customGifts/{id}`). Confirm karte hi direct live: no
/// Owner approval step. Owner/Global can hide or delete it;
/// hiding/deleting removes it from the gift bar while old
/// gift history keeps its name/media snapshot.
class CustomGift {
  final String id;
  final String name;
  final int price;
  final String category;
  final String mediaUrl;
  final String mediaType; // image | video
  final String animation; // none | pop | float | sparkle
  final bool enabled;
  final String createdBy;
  final DateTime? createdAt;

  const CustomGift({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.mediaUrl,
    required this.mediaType,
    this.animation = 'none',
    this.enabled = true,
    this.createdBy = '',
    this.createdAt,
  });

  static const List<String> categories = [
    'Popular',
    'Lucky',
    'Couple',
    'RelationShip',
    'New',
  ];
  static const List<String> animations = ['none', 'pop', 'float', 'sparkle'];
  static const int minPrice = 10;
  static const int maxPrice = 100000000;
  static const int maxVideoSeconds = 10;
  static const int maxMediaBytes = 5 * 1024 * 1024;

  GiftModel toGift() => GiftModel(
    id: id,
    name: name,
    icon: 'gift',
    price: price,
    category: category,
    badge: 'New',
    mediaUrl: mediaUrl,
    mediaType: mediaType,
    animation: animation,
    isCustom: true,
  );

  factory CustomGift.fromMap(String id, Map<String, dynamic> data) {
    String text(String key, [String fallback = '']) =>
        data[key] is String ? data[key] as String : fallback;
    final created = data['createdAt'];
    return CustomGift(
      id: id,
      name: text('name'),
      price: data['price'] is num ? (data['price'] as num).toInt() : 0,
      category: text('category', 'Popular'),
      mediaUrl: text('mediaUrl'),
      mediaType: text('mediaType', 'image'),
      animation: text('animation', 'none'),
      enabled: data['enabled'] != false,
      createdBy: text('createdBy'),
      createdAt: created is DateTime ? created : null,
    );
  }

  /// Professional validation shared by UI, service and tests.
  static String? validate({
    required String name,
    required int? price,
    required String category,
    required String mediaType,
    required int mediaBytes,
    required double? videoSeconds,
  }) {
    if (name.trim().isEmpty || name.trim().length > 40) {
      return 'Gift name likhein (maximum 40 characters).';
    }
    if (price == null || price < minPrice) {
      return 'Gift price kam se kam $minPrice coins honi chahiye.';
    }
    if (price > maxPrice) return 'Gift price bohat zyada hai.';
    if (!categories.contains(category)) return 'Gift category choose karein.';
    if (mediaType != 'image' && mediaType != 'video') {
      return 'Gift image ya video choose karein.';
    }
    if (mediaBytes <= 0) return 'Gift media empty hai. Dobara choose karein.';
    if (mediaBytes > maxMediaBytes) {
      return 'Gift ${mediaType == 'video' ? 'video' : 'image'} '
          '5 MB se zyada hai. Choti file choose karein.';
    }
    if (mediaType == 'video' &&
        videoSeconds != null &&
        videoSeconds > maxVideoSeconds) {
      return 'Gift video maximum $maxVideoSeconds seconds ki ho '
          'sakti hai. Ye video ${videoSeconds.toStringAsFixed(1)} '
          'seconds hai.';
    }
    return null;
  }
}

/// One Home top-carousel banner (`homeBanners/{id}`), uploaded
/// by the Global Manager. Click action: none, WhatsApp number,
/// or Room ID (room number / room document id).
class HomeBanner {
  final String id;
  final String imageUrl;
  final String title;
  final String actionType; // none | whatsapp | room
  final String actionValue;
  final bool enabled;
  final int sortOrder;
  final String createdBy;
  final DateTime? createdAt;

  const HomeBanner({
    required this.id,
    required this.imageUrl,
    this.title = '',
    this.actionType = 'none',
    this.actionValue = '',
    this.enabled = true,
    this.sortOrder = 0,
    this.createdBy = '',
    this.createdAt,
  });

  static const List<String> actionTypes = ['none', 'whatsapp', 'room'];
  static const int maxImageBytes = 8 * 1024 * 1024;

  /// Digits-only WhatsApp number with country code, or ''.
  static String cleanWhatsApp(String value) =>
      value.replaceAll(RegExp(r'[^0-9]'), '');

  static String? validate({
    required String actionType,
    required String actionValue,
    required int imageBytes,
  }) {
    if (!actionTypes.contains(actionType)) {
      return 'Banner click action choose karein.';
    }
    if (imageBytes <= 0) return 'Banner image empty hai.';
    if (imageBytes > maxImageBytes) {
      return 'Banner image 8 MB se zyada hai. Choti image choose karein.';
    }
    if (actionType == 'whatsapp') {
      final digits = cleanWhatsApp(actionValue);
      if (digits.length < 7 || digits.length > 15) {
        return 'WhatsApp number country code ke saath likhein, '
            'maslan 923001234567.';
      }
    }
    if (actionType == 'room' && actionValue.trim().isEmpty) {
      return 'Room ID likhein jis room mein banner click par jana hai.';
    }
    if (actionValue.trim().length > 128) return 'Banner value bohat lambi hai.';
    return null;
  }

  Uri? get whatsappUri {
    if (actionType != 'whatsapp') return null;
    final digits = cleanWhatsApp(actionValue);
    if (digits.length < 7) return null;
    return Uri.https('wa.me', '/$digits');
  }

  factory HomeBanner.fromMap(String id, Map<String, dynamic> data) {
    String text(String key, [String fallback = '']) =>
        data[key] is String ? data[key] as String : fallback;
    final created = data['createdAt'];
    return HomeBanner(
      id: id,
      imageUrl: text('imageUrl'),
      title: text('title'),
      actionType: text('actionType', 'none'),
      actionValue: text('actionValue'),
      enabled: data['enabled'] != false,
      sortOrder: data['sortOrder'] is num
          ? (data['sortOrder'] as num).toInt()
          : 0,
      createdBy: text('createdBy'),
      createdAt: created is DateTime ? created : null,
    );
  }
}
