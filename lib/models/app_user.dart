class AppUser {
  final int id;
  final String uid;
  final String name;
  final int level;
  final String country;
  final String bio;
  bool muted;

  AppUser({
    required this.id,
    this.uid = '',
    required this.name,
    required this.level,
    required this.country,
    required this.bio,
    this.muted = false,
  });

  AppUser copy() => AppUser(
    id: id,
    uid: uid,
    name: name,
    level: level,
    country: country,
    bio: bio,
    muted: muted,
  );

  String get initials => name.length >= 2
      ? name.substring(0, 2).toUpperCase()
      : name.toUpperCase();
}
