import 'package:cloud_firestore/cloud_firestore.dart';

enum RelationshipType {
  cp('cp', 'CP'),
  brother('brother', 'Brother'),
  sister('sister', 'Sister');

  const RelationshipType(this.id, this.label);
  final String id;
  final String label;

  static RelationshipType fromId(String id) => values.firstWhere(
    (type) => type.id == id,
    orElse: () => RelationshipType.cp,
  );
}

class RelationshipRecord {
  final String id;
  final RelationshipType type;
  final List<String> members;
  final String requestedBy;
  final String status;
  final DateTime? createdAt;
  final DateTime? acceptedAt;

  const RelationshipRecord({
    required this.id,
    required this.type,
    required this.members,
    required this.requestedBy,
    required this.status,
    this.createdAt,
    this.acceptedAt,
  });

  bool get isActive => status == 'active';
  bool get isPending => status == 'pending';

  String partnerFor(String uid) =>
      members.firstWhere((member) => member != uid, orElse: () => '');

  bool involves(String uid) => members.contains(uid);

  int daysAt(DateTime now) => relationshipDays(acceptedAt, now);

  static int relationshipDays(DateTime? acceptedAt, DateTime now) {
    if (acceptedAt == null) return 0;
    final start = DateTime(
      acceptedAt.toLocal().year,
      acceptedAt.toLocal().month,
      acceptedAt.toLocal().day,
    );
    final today = DateTime(now.toLocal().year, now.toLocal().month, now.day);
    final days = today.difference(start).inDays;
    return days < 0 ? 0 : days;
  }

  factory RelationshipRecord.fromMap(String id, Map<String, dynamic> data) {
    DateTime? date(Object? value) => value is Timestamp ? value.toDate() : null;
    return RelationshipRecord(
      id: id,
      type: RelationshipType.fromId(data['type'] as String? ?? 'cp'),
      members: data['members'] is List
          ? List<String>.from(data['members'])
          : const [],
      requestedBy: data['requestedBy'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      createdAt: date(data['createdAt']),
      acceptedAt: date(data['acceptedAt']),
    );
  }
}
