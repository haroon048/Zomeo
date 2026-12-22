class SupportMessage {
  final String id;
  final String team;
  final String category;
  final String message;
  final String status;
  final String senderUid;
  final String senderName;
  final String reply;
  final DateTime? createdAt;

  const SupportMessage({
    required this.id,
    required this.team,
    required this.category,
    required this.message,
    required this.status,
    this.senderUid = '',
    this.senderName = '',
    this.reply = '',
    this.createdAt,
  });

  factory SupportMessage.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return SupportMessage(
      id: id,
      team: data['team'] as String? ?? 'Mini Voice Party Support',
      category: data['category'] as String? ?? 'Support',
      message: data['message'] as String? ?? '',
      status: data['status'] as String? ?? 'open',
      senderUid: data['senderUid'] as String? ?? '',
      senderName: data['senderName'] as String? ?? '',
      reply: data['reply'] as String? ?? '',
      createdAt: created is DateTime ? created : null,
    );
  }
}
