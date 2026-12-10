class HostDayStats {
  final String dateKey;
  final int liveSeconds;

  const HostDayStats({required this.dateKey, required this.liveSeconds});

  factory HostDayStats.fromMap(String dateKey, Map<String, dynamic> data) {
    return HostDayStats(
      dateKey: data['dateKey'] as String? ?? dateKey,
      liveSeconds: (data['liveSeconds'] as num?)?.toInt() ?? 0,
    );
  }
}

class GiftReceipt {
  final String senderUid;
  final int totalCoins;
  final int beansEarned;
  final DateTime? createdAt;

  const GiftReceipt({
    required this.senderUid,
    required this.totalCoins,
    required this.beansEarned,
    required this.createdAt,
  });

  factory GiftReceipt.fromMap(Map<String, dynamic> data) {
    final created = data['createdAt'];
    return GiftReceipt(
      senderUid: data['senderUid'] as String? ?? '',
      totalCoins: (data['totalCoins'] as num?)?.toInt() ?? 0,
      beansEarned: (data['beansEarned'] as num?)?.toInt() ?? 0,
      createdAt: created is DateTime ? created : null,
    );
  }
}

class HostGiftSummary {
  final int todayCoins;
  final int todayDiamonds;
  final int todaySpenders;
  final int weekCoins;
  final int weekDiamonds;
  final int weekSpenders;
  final List<double> thisWeekDailyDiamonds;
  final List<double> lastWeekDailyDiamonds;
  final List<double> thisWeekDailyCoins;
  final List<double> lastWeekDailyCoins;
  final List<double> thisWeekDailySpenders;
  final List<double> lastWeekDailySpenders;

  const HostGiftSummary({
    this.todayCoins = 0,
    this.todayDiamonds = 0,
    this.todaySpenders = 0,
    this.weekCoins = 0,
    this.weekDiamonds = 0,
    this.weekSpenders = 0,
    this.thisWeekDailyDiamonds = const [0, 0, 0, 0, 0, 0, 0],
    this.lastWeekDailyDiamonds = const [0, 0, 0, 0, 0, 0, 0],
    this.thisWeekDailyCoins = const [0, 0, 0, 0, 0, 0, 0],
    this.lastWeekDailyCoins = const [0, 0, 0, 0, 0, 0, 0],
    this.thisWeekDailySpenders = const [0, 0, 0, 0, 0, 0, 0],
    this.lastWeekDailySpenders = const [0, 0, 0, 0, 0, 0, 0],
  });
}

class HostStatsCalc {
  static const int pktOffsetHours = 5;
  static const int validDaySeconds = 7200;

  static DateTime pktNow(DateTime nowUtc) =>
      nowUtc.toUtc().add(const Duration(hours: pktOffsetHours));

  static String dateKeyOfPkt(DateTime pkt) {
    final month = pkt.month.toString().padLeft(2, '0');
    final day = pkt.day.toString().padLeft(2, '0');
    return '${pkt.year}-$month-$day';
  }

  static String pktDateKey(DateTime nowUtc) => dateKeyOfPkt(pktNow(nowUtc));

  static DateTime pktDateOnly(DateTime nowUtc) {
    final pkt = pktNow(nowUtc);
    return DateTime.utc(pkt.year, pkt.month, pkt.day);
  }

  static DateTime weekStartPkt(DateTime nowUtc) {
    final today = pktDateOnly(nowUtc);
    return today.subtract(Duration(days: today.weekday - DateTime.monday));
  }

  static int diamondsForCoins(int coins) => (coins * 70) ~/ 100;

  static String formatHms(int totalSeconds) {
    final seconds = totalSeconds < 0 ? 0 : totalSeconds;
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final rest = seconds % 60;
    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${rest.toString().padLeft(2, '0')}';
  }

  static String formatValidHours(int totalSeconds) {
    if (totalSeconds <= 0) return '0h';
    final hours = totalSeconds / 3600;
    if (hours < 1) return '${(totalSeconds / 60).ceil()}m';
    final text = hours.toStringAsFixed(1);
    return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text}h';
  }

  static List<MapEntry<String, int>> splitByPktDay(
    DateTime fromUtc,
    DateTime toUtc,
  ) {
    if (!toUtc.isAfter(fromUtc)) return const [];
    final result = <MapEntry<String, int>>[];
    var cursor = fromUtc.toUtc();
    final end = toUtc.toUtc();
    while (cursor.isBefore(end)) {
      final pkt = pktNow(cursor);
      final nextMidnightPkt = DateTime.utc(pkt.year, pkt.month, pkt.day + 1);
      final nextMidnightUtc = nextMidnightPkt.subtract(
        const Duration(hours: pktOffsetHours),
      );
      final segmentEnd = nextMidnightUtc.isBefore(end) ? nextMidnightUtc : end;
      final seconds = segmentEnd.difference(cursor).inSeconds;
      if (seconds > 0) {
        result.add(MapEntry(dateKeyOfPkt(pkt), seconds));
      }
      cursor = segmentEnd;
    }
    return result;
  }

  static int liveSecondsForRange(
    List<HostDayStats> days,
    DateTime fromPktDate,
    DateTime toPktDateExclusive,
  ) {
    var total = 0;
    for (final day in days) {
      final key = day.dateKey;
      if (key.compareTo(dateKeyOfPkt(fromPktDate)) >= 0 &&
          key.compareTo(dateKeyOfPkt(toPktDateExclusive)) < 0) {
        total += day.liveSeconds;
      }
    }
    return total;
  }

  static int validDaysInWeek(List<HostDayStats> days, DateTime nowUtc) {
    final start = weekStartPkt(nowUtc);
    final end = start.add(const Duration(days: 7));
    final totals = <String, int>{};
    for (final day in days) {
      if (day.dateKey.compareTo(dateKeyOfPkt(start)) >= 0 &&
          day.dateKey.compareTo(dateKeyOfPkt(end)) < 0) {
        totals[day.dateKey] = (totals[day.dateKey] ?? 0) + day.liveSeconds;
      }
    }
    return totals.values.where((seconds) => seconds >= validDaySeconds).length;
  }

  static HostGiftSummary summarizeGifts(
    List<GiftReceipt> gifts,
    DateTime nowUtc,
  ) {
    final today = pktDateOnly(nowUtc);
    final weekStart = weekStartPkt(nowUtc);
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));
    var todayCoins = 0;
    var todayDiamonds = 0;
    var weekCoins = 0;
    var weekDiamonds = 0;
    final todaySpenders = <String>{};
    final weekSpenders = <String>{};
    final thisDiamonds = List<double>.filled(7, 0);
    final lastDiamonds = List<double>.filled(7, 0);
    final thisCoins = List<double>.filled(7, 0);
    final lastCoins = List<double>.filled(7, 0);
    final thisSpenderSets = List.generate(7, (_) => <String>{});
    final lastSpenderSets = List.generate(7, (_) => <String>{});
    for (final gift in gifts) {
      final created = gift.createdAt;
      if (created == null) continue;
      final giftDay = pktDateOnly(created.toUtc());
      if (giftDay == today) {
        todayCoins += gift.totalCoins;
        todayDiamonds += gift.beansEarned;
        if (gift.senderUid.isNotEmpty) todaySpenders.add(gift.senderUid);
      }
      final thisIndex = giftDay.difference(weekStart).inDays;
      if (thisIndex >= 0 && thisIndex < 7) {
        weekCoins += gift.totalCoins;
        weekDiamonds += gift.beansEarned;
        thisDiamonds[thisIndex] += gift.beansEarned;
        thisCoins[thisIndex] += gift.totalCoins;
        if (gift.senderUid.isNotEmpty) {
          weekSpenders.add(gift.senderUid);
          thisSpenderSets[thisIndex].add(gift.senderUid);
        }
        continue;
      }
      final lastIndex = giftDay.difference(lastWeekStart).inDays;
      if (lastIndex >= 0 && lastIndex < 7) {
        lastDiamonds[lastIndex] += gift.beansEarned;
        lastCoins[lastIndex] += gift.totalCoins;
        if (gift.senderUid.isNotEmpty) {
          lastSpenderSets[lastIndex].add(gift.senderUid);
        }
      }
    }
    return HostGiftSummary(
      todayCoins: todayCoins,
      todayDiamonds: todayDiamonds,
      todaySpenders: todaySpenders.length,
      weekCoins: weekCoins,
      weekDiamonds: weekDiamonds,
      weekSpenders: weekSpenders.length,
      thisWeekDailyDiamonds: thisDiamonds,
      lastWeekDailyDiamonds: lastDiamonds,
      thisWeekDailyCoins: thisCoins,
      lastWeekDailyCoins: lastCoins,
      thisWeekDailySpenders: thisSpenderSets
          .map((set) => set.length.toDouble())
          .toList(),
      lastWeekDailySpenders: lastSpenderSets
          .map((set) => set.length.toDouble())
          .toList(),
    );
  }
}
