class ApplicationItem {
  final String id;
  final String uid;
  final String type;
  final String name;
  final String phone;
  final String agencyName;
  final String status;
  final DateTime? createdAt;

  const ApplicationItem({
    required this.id,
    required this.uid,
    required this.type,
    required this.name,
    required this.phone,
    this.agencyName = '',
    this.status = 'pending',
    this.createdAt,
  });

  factory ApplicationItem.fromMap(String id, Map<String, dynamic> data) {
    return ApplicationItem(
      id: id,
      uid: data['uid'] as String? ?? '',
      type: data['type'] as String? ?? '',
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      agencyName: data['agencyName'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      createdAt: data['createdAt'] is DateTime
          ? data['createdAt'] as DateTime
          : null,
    );
  }

  String get typeLabel => switch (type) {
    'agency' => 'Agency',
    'bd' => 'BD',
    'host' => 'Host',
    _ => type,
  };
}
