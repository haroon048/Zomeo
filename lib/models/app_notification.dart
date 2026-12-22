class AppNotification {
  final String id;
  final String actorUid;
  final String actorName;
  final String type;
  final String title;
  final String body;
  final String relatedId;
  final bool read;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.actorUid,
    required this.actorName,
    required this.type,
    required this.title,
    required this.body,
    required this.relatedId,
    required this.read,
    this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return AppNotification(
      id: id,
      actorUid: data['actorUid'] as String? ?? '',
      actorName: data['actorName'] as String? ?? 'Mini Voice Party user',
      type: data['type'] as String? ?? '',
      title: data['title'] as String? ?? 'Mini Voice Party update',
      body: data['body'] as String? ?? '',
      relatedId: data['relatedId'] as String? ?? '',
      read: data['read'] == true,
      createdAt: created is DateTime ? created : null,
    );
  }
}
