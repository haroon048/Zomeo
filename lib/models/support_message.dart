class SupportMessage {
  final String id;
  final String team;
  final String category;
  final String message;
  final String status;
  final DateTime? createdAt;

  const SupportMessage({
    required this.id,
    required this.team,
    required this.category,
    required this.message,
    required this.status,
    this.createdAt,
  });

  factory SupportMessage.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return SupportMessage(
      id: id,
      team: data['team'] as String? ?? 'Zomeo Support',
      category: data['category'] as String? ?? 'Support',
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'open',
      createdAt: created is DateTime ? created : null,
    );
  }
}
