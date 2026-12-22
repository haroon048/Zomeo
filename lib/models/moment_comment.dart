class MomentComment {
  final String id;
  final String authorUid;
  final String authorName;
  final String authorCountry;
  final int authorLevel;
  final String text;
  final DateTime? createdAt;

  const MomentComment({
    required this.id,
    required this.authorUid,
    required this.authorName,
    required this.authorCountry,
    required this.authorLevel,
    required this.text,
    this.createdAt,
  });

  factory MomentComment.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return MomentComment(
      id: id,
      authorUid: data['authorUid'] as String? ?? '',
      authorName: data['authorName'] as String? ?? 'Mini Voice Party user',
      authorCountry: data['authorCountry'] as String? ?? 'PK',
      authorLevel: (data['authorLevel'] as num?)?.toInt() ?? 1,
      text: data['text'] as String? ?? '',
      createdAt: created is DateTime ? created : null,
    );
  }
}
