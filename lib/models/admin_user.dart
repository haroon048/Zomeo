class AdminUser {
  final String uid;
  final String role;
  final String country;
  final bool global;
  final String email;
  final String nickname;
  const AdminUser({
    required this.uid,
    required this.role,
    this.country = '',
    this.global = false,
    this.email = '',
    this.nickname = '',
  });

  static const List<String> managerRoles = [
    'admin',
    'moderator',
    'manager',
    'superadmin',
    'globalmanager',
    'cs',
    'csleader',
    'agency',
    'bd',
    'manager',
  ];

  static const Map<String, String> roleLabels = {
    'superadmin': 'Super Admin (all countries)',
    'globalmanager': 'Global Manager (all countries)',
    'admin': 'Admin (country)',
    'moderator': 'Moderator (country)',
    'csleader': 'CS Leader (country)',
    'cs': 'CS (country)',
    'agency': 'Agency Manager (country)',
    'bd': 'BD Manager (country)',
    'manager': 'Manager (all countries)',
  };

  static const Map<String, String> countryLabels = {
    'PK': 'Pakistan',
    'AE': 'UAE',
    'SA': 'Saudi Arabia',
    'AF': 'Afghanistan',
  };

  static String normalizeRole(String? role) =>
      (role ?? '').toLowerCase().replaceAll(' ', '').replaceAll('_', '');

  static String labelForRole(String? role) =>
      roleLabels[normalizeRole(role)] ?? normalizeRole(role);

  static bool isGlobalRole(String? role) =>
      ['manager', 'superadmin', 'globalmanager'].contains(normalizeRole(role));

  // Super Admin is its own limited panel role (Admin/Agency/BD/Host
  // tag+frame, regular frames, VIP 1-5, no VIP 6-8 or SVIP). It is NOT the Global
  // Manager: only role 'globalmanager' gets the full panel.
  bool get isSuperAdmin => role == 'superadmin';
  bool get isGlobalManager => role == 'globalmanager';
  bool get isPanelManager => role == 'manager';
  bool get isAdminRole => role == 'admin';
  bool get isBd => role == 'bd';
  bool get isAgency => role == 'agency';
  bool get isManager => managerRoles.contains(role);
  bool get isAdmin => isManager;
  String get roleLabel => labelForRole(role);
  bool canManageCountry(String c) =>
      isGlobalManager ||
      isPanelManager ||
      isSuperAdmin ||
      country.isEmpty ||
      country == c;
  factory AdminUser.fromMap(String uid, Map<String, dynamic> data) => AdminUser(
    uid: uid,
    role: normalizeRole(data['role'] as String?),
    country: data['country'] as String? ?? '',
    global: data['global'] == true,
    email: data['email'] as String? ?? '',
    nickname: data['nickname'] as String? ?? '',
  );
  static bool roleCanModerate(String? role) => [
    'admin',
    'moderator',
    'manager',
    'superadmin',
    'globalmanager',
    'cs',
    'csleader',
  ].contains(normalizeRole(role));
}
