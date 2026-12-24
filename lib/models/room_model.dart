class RoomModel {
  static const String modeChat = 'chat';
  static const String modeBirthday = 'birthday';
  static const List<String> modes = [modeChat, modeBirthday];

  static String normalizeMode(Object? value) =>
      value == modeBirthday ? modeBirthday : modeChat;

  final String id;
  final String roomNumber;
  final String hostZomeoId;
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
  final String roomMode;
  final bool isVideo;
  final int coins;
  final int themeIndex;
  final String themeImageUrl;
  final String coverUrl;
  final String announcement;
  final List<bool> seatLocks;
  final DateTime? createdAt;

  RoomModel({
    required this.id,
    this.roomNumber = '',
    this.hostZomeoId = '',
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
    this.roomMode = modeChat,
    this.isVideo = false,
    this.coins = 0,
    this.themeIndex = 6,
    this.themeImageUrl = '',
    this.coverUrl = '',
    this.announcement = '',
    this.seatLocks = const [],
    this.createdAt,
  });

  bool get isReal => hostUid.isNotEmpty;

  bool get isBirthday => roomMode == modeBirthday;

  String get modeLabel => isBirthday ? 'Birthday room' : 'Chat room';

  String get displayRoomId {
    if (roomNumber.isNotEmpty) return roomNumber;
    // Legacy room without a reserved number yet: stable numeric
    // fallback instead of a dash (host entry backfills the real one).
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return '${1000000 + hash % 9000000}';
  }

  RoomModel copyWith({
    String? roomNumber,
    String? hostZomeoId,
    String? title,
    int? themeIndex,
    String? themeImageUrl,
    String? coverUrl,
    String? announcement,
    String? roomMode,
    bool? locked,
    List<bool>? seatLocks,
    int? online,
    int? coins,
  }) {
    return RoomModel(
      id: id,
      roomNumber: roomNumber ?? this.roomNumber,
      hostZomeoId: hostZomeoId ?? this.hostZomeoId,
      title: title ?? this.title,
      hostId: hostId,
      hostUid: hostUid,
      hostName: hostName,
      hostCountry: hostCountry,
      hostLevel: hostLevel,
      category: category,
      country: country,
      online: online ?? this.online,
      locked: locked ?? this.locked,
      hostLine: hostLine,
      roomMode: normalizeMode(roomMode ?? this.roomMode),
      isVideo: false,
      coins: coins ?? this.coins,
      themeIndex: themeIndex ?? this.themeIndex,
      themeImageUrl: themeImageUrl ?? this.themeImageUrl,
      coverUrl: coverUrl ?? this.coverUrl,
      announcement: announcement ?? this.announcement,
      seatLocks: seatLocks ?? this.seatLocks,
      createdAt: createdAt,
    );
  }

  factory RoomModel.fromMap(String id, Map<String, dynamic> data) {
    final locks = data['seatLocks'];
    final created = data['createdAt'];
    return RoomModel(
      id: id,
      roomNumber: data['roomNumber']?.toString() ?? '',
      hostZomeoId: data['hostZomeoId']?.toString() ?? '',
      title: data['title'] as String? ?? 'Mini Voice Party room',
      hostId: 0,
      hostUid: data['hostUid'] as String? ?? '',
      hostName: data['hostName'] as String? ?? 'Mini Voice Party host',
      hostCountry: data['hostCountry'] as String? ?? 'PK',
      hostLevel: (data['hostLevel'] as num?)?.toInt() ?? 1,
      category: data['category'] as String? ?? 'Chat',
      country: data['country'] as String? ?? 'PK',
      online: (data['onlineCount'] as num?)?.toInt() ?? 0,
      locked: data['isLocked'] as bool? ?? false,
      hostLine: data['hostLine'] as String? ?? '',
      roomMode: normalizeMode(
        data['roomMode'] ??
            ((data['category'] as String?)?.toLowerCase() == 'birthday'
                ? modeBirthday
                : modeChat),
      ),
      isVideo: false,
      coins: (data['giftCoinsTotal'] as num?)?.toInt() ?? 0,
      themeIndex: (data['themeIndex'] as num?)?.toInt() ?? 6,
      themeImageUrl: data['themeImageUrl'] as String? ?? '',
      coverUrl: data['coverUrl'] as String? ?? '',
      announcement: data['announcement'] as String? ?? '',
      seatLocks: locks is List
          ? locks.map((value) => value == true).toList()
          : const [],
      createdAt: created is DateTime ? created : null,
    );
  }
}
