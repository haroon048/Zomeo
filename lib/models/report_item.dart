class ReportItem {
  final String id;
  final String reporterUid;
  final String reporterName;
  final String targetType;
  final String targetUid;
  final String targetId;
  final String reason;
  final String details;
  final String status;
  final DateTime? createdAt;

  const ReportItem({
    required this.id,
    required this.reporterUid,
    required this.reporterName,
    required this.targetType,
    required this.targetUid,
    required this.targetId,
    required this.reason,
    required this.details,
    required this.status,
    this.createdAt,
  });

  factory ReportItem.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return ReportItem(
      id: id,
      reporterUid: data['reporterUid'] as String? ?? '',
      reporterName: data['reporterName'] as String? ?? 'Mini Voice Party user',
      targetType: data['targetType'] as String? ?? 'user',
      targetUid: data['targetUid'] as String? ?? '',
      targetId: data['targetId'] as String? ?? '',
      reason: data['reason'] as String? ?? '',
      details: data['details'] as String? ?? '',
      status: data['status'] as String? ?? 'open',
      createdAt: created is DateTime ? created : null,
    );
  }
}
