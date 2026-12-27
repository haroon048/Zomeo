import 'package:cloud_firestore/cloud_firestore.dart';

enum RelationshipType {
  cp('cp', 'CP'),
  brother('brother', 'Brother'),
  sister('sister', 'Sister');

  const RelationshipType(this.id, this.label);
  final String id;
  final String label;

  /// Legacy type values resolve by name, case-insensitively:
  /// 'Brother' / 'SISTER' must never fall through to CP (that
  /// put the CP matching frame on Brother/Sister cards), and
  /// 'couple' is CP. A missing type is handled by the caller.
  static RelationshipType fromId(String id) {
    switch (id.trim().toLowerCase()) {
      case 'brother':
      case 'bro':
        return RelationshipType.brother;
      case 'sister':
      case 'sis':
        return RelationshipType.sister;
      case 'cp':
      case 'couple':
      default:
        return RelationshipType.cp;
    }
  }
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
    String text(Object? value) => value is String ? value : '';
    final status = text(data['status']).trim().toLowerCase();
    return RelationshipRecord(
      id: id,
      type: RelationshipType.fromId(
        text(data['type']).isEmpty ? 'cp' : text(data['type']),
      ),
      // A non-string legacy member must not throw and kill the
      // whole relationships stream (CP frame then never showed
      // on the other phone); keep the string members only.
      members: data['members'] is List
          ? (data['members'] as List)
                .whereType<String>()
                .where((member) => member.isNotEmpty)
                .toList()
          : const [],
      requestedBy: text(data['requestedBy']),
      status: status.isEmpty ? 'pending' : status,
      createdAt: date(data['createdAt']),
      acceptedAt: date(data['acceptedAt']),
    );
  }
}
