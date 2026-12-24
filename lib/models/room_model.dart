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

  bool get isPersonalRoom => id.startsWith('personal_');

  /// Two room documents are the same room showing double when they
  /// share a reserved room number, OR when the same host has two
  /// rooms with the same name (personal room + a created copy, or a
  /// double-tap/retry create). Copies usually have different room
  /// numbers, so both keys must be checked together. Different
  /// hosts may reuse a name.
  String get _numberKey => 'number:${roomNumber.trim()}';

  String get _hostTitleKey {
    final name = title.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    return 'host:$hostUid:$name';
  }

  static bool _isBetterCopy(RoomModel a, RoomModel b) {
    if (a.online != b.online) return a.online > b.online;
    if (a.coins != b.coins) return a.coins > b.coins;
    if (a.isPersonalRoom != b.isPersonalRoom) return a.isPersonalRoom;
    final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
    final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
    return aTime > bTime;
  }

  /// Group indexes of duplicate copies (union by number / host+name).
  static List<List<int>> _duplicateGroups(List<RoomModel> rooms) {
    final parent = List.generate(rooms.length, (i) => i);
    int find(int i) => parent[i] == i ? i : parent[i] = find(parent[i]);
    void union(int a, int b) {
      final ra = find(a);
      final rb = find(b);
      if (ra != rb) parent[rb] = ra;
    }

    final firstByKey = <String, int>{};
    for (var i = 0; i < rooms.length; i++) {
      final keys = [
        if (rooms[i].roomNumber.trim().isNotEmpty) rooms[i]._numberKey,
        if (rooms[i].hostUid.isNotEmpty) rooms[i]._hostTitleKey,
      ];
      for (final key in keys) {
        final first = firstByKey[key];
        if (first == null) {
          firstByKey[key] = i;
        } else {
          union(first, i);
        }
      }
    }
    final groups = <int, List<int>>{};
    for (var i = 0; i < rooms.length; i++) {
      groups.putIfAbsent(find(i), () => []).add(i);
    }
    return groups.values.toList();
  }

  /// Home/search/ranking show each room once. The copy with people
  /// inside (then most gift coins, then the personal room) wins, so
  /// tapping the card always opens the live copy. Order is kept.
  /// The manager panel deliberately does NOT use this: it must list
  /// every copy so useless duplicates can be deleted there.
  static List<RoomModel> dedupe(List<RoomModel> rooms) {
    final groups = _duplicateGroups(rooms);
    final winnerByFirstIndex = <int, RoomModel>{};
    final firstIndexByMember = <int, int>{};
    for (final group in groups) {
      var winner = group.first;
      for (final i in group.skip(1)) {
        if (_isBetterCopy(rooms[i], rooms[winner])) winner = i;
      }
      winnerByFirstIndex[group.first] = rooms[winner];
      for (final i in group) {
        firstIndexByMember[i] = group.first;
      }
    }
    final emitted = <int>{};
    return [
      for (var i = 0; i < rooms.length; i++)
        if (emitted.add(firstIndexByMember[i]!))
          winnerByFirstIndex[firstIndexByMember[i]!]!,
    ];
  }

  /// Ids of rooms that have a duplicate copy in [rooms] (panel use).
  static Set<String> duplicateIds(List<RoomModel> rooms) => {
    for (final group in _duplicateGroups(rooms))
      if (group.length > 1)
        for (final i in group) rooms[i].id,
  };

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
