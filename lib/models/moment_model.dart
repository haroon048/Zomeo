class MomentModel {
  final String id;
  final String authorUid;
  final String authorName;
  final String authorCountry;
  final int authorLevel;
  final String text;
  final String authorAvatarUrl;
  final String imageUrl;

  /// Author family snapshot so the family DP shows in Moments.
  final String familyId;
  final String familyName;
  final String familyAvatarUrl;
  final DateTime? createdAt;

  const MomentModel({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.authorCountry,
    required this.authorLevel,
    required this.text,
    this.authorAvatarUrl = '',
    this.imageUrl = '',
    this.familyId = '',
    this.familyName = '',
    this.familyAvatarUrl = '',
    this.createdAt,
  });

  factory MomentModel.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return MomentModel(
      id: id,
      authorUid: data['authorUid'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'Mini Voice Party user',
      authorCountry: data['authorCountry'] as String? ?? 'PK',
      authorLevel: (data['authorLevel'] as num?)?.toInt() ?? 1,
      text: data['text'] as String? ?? '',
      authorAvatarUrl: data['authorAvatarUrl'] as String? ?? '',
      imageUrl: data['imageUrl'] as String? ?? '',
      familyId: data['familyId'] as String? ?? '',
      familyName: data['familyName'] as String? ?? '',
      familyAvatarUrl: data['familyAvatarUrl'] as String? ?? '',
      createdAt: created is DateTime ? created : null,
    );
  }
}
