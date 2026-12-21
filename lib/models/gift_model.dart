class GiftModel {
  final String id;
  final String name;
  final String icon;
  final int price;
  final String category;
  final String badge;
  const GiftModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.price,
    required this.category,
    this.badge = '',
  });

  GiftModel copyWith({int? price}) => GiftModel(
    id: id,
    name: name,
    icon: icon,
    price: price ?? this.price,
    category: category,
    badge: badge,
  );
}
