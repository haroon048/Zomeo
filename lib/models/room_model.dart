class RoomModel {
  static const String modeChat = 'chat';
  static const String modeBirthday = 'birthday';
  static const List<String> modes = [modeChat, modeBirthday];

  static String normalizeMode(Object? value) =>
      value == modeBirthday ? modeBirthday : modeChat;

  /// Ayome Room Mode mic counts. Chat rooms choose 5/9/15/20;
  /// Birthday is a heart layout: 15 seats, or 16 with the large
  /// central Boss seat. Voice only -- there is no Video mode.
  static const List<int> chatSeatCounts = [5, 9, 15, 20];
  static const int birthdaySeatCount = 15;
  static const int bossSeatCount = 16;
  static const int maxSeatCount = 20;

  /// Birthday mic positions (x, y fractions). Seat 1 is the centre
  /// seat -- large Boss seat when [bossSeat] -- and the remaining
  /// seats form a clear heart around it, inset so no seat is cut
  /// off at the screen edge or overlaps its neighbour.
  static List<(double, double)> birthdaySeatPoints({required bool bossSeat}) {
    const heart = <(double, double)>[
      (0.36, 0.10),
      (0.20, 0.14),
      (0.12, 0.30),
      (0.16, 0.48),
      (0.26, 0.64),
      (0.38, 0.79),
      (0.50, 0.90),
      (0.62, 0.79),
      (0.74, 0.64),
      (0.84, 0.48),
      (0.88, 0.30),
      (0.80, 0.14),
      (0.64, 0.10),
      (0.50, 0.18),
    ];
    return bossSeat
        ? const [(0.50, 0.44), ...heart, (0.50, 0.66)]
        : const [(0.50, 0.44), ...heart];
  }

  static int normalizeSeatCount(
    Object? value, {
    required String roomMode,
    required bool bossSeat,
  }) {
    if (normalizeMode(roomMode) == modeBirthday) {
      return bossSeat ? bossSeatCount : birthdaySeatCount;
    }
    final parsed = value is num ? value.toInt() : 15;
    return chatSeatCounts.contains(parsed) ? parsed : 15;
  }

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
  final int micSeatCount;
  final bool bossSeat;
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
    this.micSeatCount = 15,
    this.bossSeat = false,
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

  int get seatCount =>
      normalizeSeatCount(micSeatCount, roomMode: roomMode, bossSeat: bossSeat);

  String get seatLabel => isBirthday
      ? (bossSeat
            ? 'Boss Seat • $seatCount voice seats'
            : 'No Boss Seat • $seatCount voice seats')
      : '$seatCount mic seats';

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
    int? micSeatCount,
    bool? bossSeat,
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
      micSeatCount: normalizeSeatCount(
        micSeatCount ?? this.micSeatCount,
        roomMode: roomMode ?? this.roomMode,
        bossSeat: bossSeat ?? this.bossSeat,
      ),
      bossSeat: bossSeat ?? this.bossSeat,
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
    final mode = normalizeMode(
      data['roomMode'] ??
          ((data['category'] as String?)?.toLowerCase() == 'birthday'
              ? modeBirthday
              : modeChat),
    );
    final boss = data['bossSeat'] == true;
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
      roomMode: mode,
      micSeatCount: normalizeSeatCount(
        data['micSeatCount'],
        roomMode: mode,
        bossSeat: boss,
      ),
      bossSeat: boss,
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
