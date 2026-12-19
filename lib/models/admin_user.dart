class AdminUser {
  final String uid;
  final String role;
  final String country;
  final bool global;
  const AdminUser({
    required this.uid,
    required this.role,
    this.country = '',
    this.global = false,
  });
  bool get isSuperAdmin => role == 'superadmin' || global;
  bool get isGlobalManager => isSuperAdmin || role == 'globalmanager';
  bool get isManager => [
    'admin',
    'moderator',
    'superadmin',
    'globalmanager',
    'cs',
    'csleader',
    'agency',
    'bd',
  ].contains(role);
  bool get isAdmin => isManager;
  bool canManageCountry(String c) =>
      isGlobalManager || country.isEmpty || country == c;
  factory AdminUser.fromMap(String uid, Map<String, dynamic> data) => AdminUser(
    uid: uid,
    role: (data['role'] as String? ?? '').toLowerCase().replaceAll(' ', ''),
    country: data['country'] as String? ?? '',
    global: data['global'] == true,
  );
  static bool roleCanModerate(String? role) => [
    'admin',
    'moderator',
    'superadmin',
    'cs',
    'csleader',
  ].contains((role ?? '').toLowerCase());
}
