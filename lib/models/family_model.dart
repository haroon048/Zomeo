class FamilyModel {
  final String id;
  final String name;
  final String description;
  final String ownerUid;
  final String announcement;
  final int backgroundIndex;
  final String backgroundImageUrl;

  /// Family DP (apni marzi ki photo, gallery se Cloudinary).
  final String avatarUrl;
  final int level;

  const FamilyModel({
    required this.id,
    required this.name,
    required this.description,
    required this.ownerUid,
    required this.announcement,
    required this.backgroundIndex,
    this.backgroundImageUrl = '',
    this.avatarUrl = '',
    required this.level,
  });

  factory FamilyModel.fromMap(String id, Map<String, dynamic> data) {
    return FamilyModel(
      id: id,
      name: data['name'] as String? ?? 'Sweet Family',
      description: data['description'] as String? ?? '',
      ownerUid: data['ownerUid'] as String? ?? '',
      announcement: data['announcement'] as String? ?? '',
      backgroundIndex: (data['backgroundIndex'] as num?)?.toInt() ?? 0,
      backgroundImageUrl: data['backgroundImageUrl'] as String? ?? '',
      avatarUrl: data['avatarUrl'] as String? ?? '',
      level: (data['level'] as num?)?.toInt() ?? 1,
    );
  }
}
