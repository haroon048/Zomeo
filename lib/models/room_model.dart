class RoomModel {
  final String id;
  final String title;
  final int hostId;
  final String hostUid;
  final String hostName;
  final String hostCountry;
  final int hostLevel;
  final String category;
  final String country;
  final int online;
  final bool locked;
  final String hostLine;
  final bool isVideo;
  final int coins;
  final int themeIndex;
  final String themeImageUrl;
  final String announcement;
  final List<bool> seatLocks;
  final DateTime? createdAt;

  RoomModel({
    required this.id,
    required this.title,
    required this.hostId,
    this.hostUid = '',
    this.hostName = '',
    this.hostCountry = 'PK',
    this.hostLevel = 1,
    required this.category,
    this.country = 'PK',
    required this.online,
    this.locked = false,
    this.hostLine = '',
    this.isVideo = false,
    this.coins = 0,
    this.themeIndex = 0,
    this.themeImageUrl = '',
    this.announcement = '',
    this.seatLocks = const [],
    this.createdAt,
  });

  bool get isReal => hostUid.isNotEmpty;

  factory RoomModel.fromMap(String id, Map<String, dynamic> data) {
    final locks = data['seatLocks'];
    final created = data['createdAt'];
    return RoomModel(
      id: id,
      title: data['title'] as String? ?? 'Zomeo room',
      hostId: 0,
      hostUid: data['hostUid'] as String? ?? '',
      hostName: data['hostName'] as String? ?? 'Zomeo host',
      hostCountry: data['hostCountry'] as String? ?? 'PK',
      hostLevel: (data['hostLevel'] as num?)?.toInt() ?? 1,
      category: data['category'] as String? ?? 'Chat',
      country: data['country'] as String? ?? 'PK',
      online: (data['onlineCount'] as num?)?.toInt() ?? 0,
      locked: data['isLocked'] as bool? ?? false,
      hostLine: data['hostLine'] as String? ?? '',
      isVideo: data['isVideo'] as bool? ?? false,
      coins: (data['giftCoinsTotal'] as num?)?.toInt() ?? 0,
      themeIndex: (data['themeIndex'] as num?)?.toInt() ?? 0,
      themeImageUrl: data['themeImageUrl'] as String? ?? '',
      announcement: data['announcement'] as String? ?? '',
      seatLocks: locks is List
          ? locks.map((value) => value == true).toList()
          : const [],
      createdAt: created is DateTime ? created : null,
    );
  }
}
