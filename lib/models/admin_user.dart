class AdminUser {
  final String uid;
  final String role;

  const AdminUser({required this.uid, required this.role});

  bool get isAdmin => role == 'admin' || role == 'moderator';

  factory AdminUser.fromMap(String uid, Map<String, dynamic> data) {
    return AdminUser(uid: uid, role: data['role'] as String? ?? '');
  }

  static bool roleCanModerate(String? role) =>
      role == 'admin' || role == 'moderator';
}
