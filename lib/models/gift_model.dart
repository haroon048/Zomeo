class GiftModel {
  final String id;
  final String name;
  final String icon;
  final int price;
  final String category;
  final String badge;

  /// Custom gift created from the Global Manager Panel:
  /// Cloudinary media (image or short video), shown live in
  /// the room gift bar as soon as it is confirmed. Catalog
  /// gifts keep these empty and use bundled artwork.
  final String mediaUrl;
  final String mediaType; // '' | image | video
  final String animation; // none | pop | float | sparkle
  final bool isCustom;

  const GiftModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.price,
    required this.category,
    this.badge = '',
    this.mediaUrl = '',
    this.mediaType = '',
    this.animation = 'none',
    this.isCustom = false,
  });

  bool get isVideo => mediaType == 'video' && mediaUrl.isNotEmpty;

  GiftModel copyWith({int? price}) => GiftModel(
    id: id,
    name: name,
    icon: icon,
    price: price ?? this.price,
    category: category,
    badge: badge,
    mediaUrl: mediaUrl,
    mediaType: mediaType,
    animation: animation,
    isCustom: isCustom,
  );
}
