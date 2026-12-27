class AgencyRecord {
  final String ownerUid;
  final String code;
  final String name;
  final String status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AgencyRecord({
    required this.ownerUid,
    required this.code,
    required this.name,
    required this.status,
    this.createdAt,
    this.updatedAt,
  });

  bool get isActive => status != 'disbanded';

  factory AgencyRecord.fromMap(String ownerUid, Map<String, dynamic> data) {
    DateTime? date(Object? value) => value is DateTime ? value : null;
    return AgencyRecord(
      ownerUid: ownerUid,
      code: data['code'] as String? ?? '',
      name: data['name'] as String? ?? '',
      status: data['status'] as String? ?? 'active',
      createdAt: date(data['createdAt']),
      updatedAt: date(data['updatedAt']),
    );
  }
}

class AgencyEvent {
  final String id;
  final String type;
  final String targetUid;
  final String targetName;
  final int amountBeans;
  final int amountCoins;
  final String note;
  final DateTime? createdAt;

  const AgencyEvent({
    required this.id,
    required this.type,
    required this.targetUid,
    required this.targetName,
    required this.amountBeans,
    required this.amountCoins,
    required this.note,
    this.createdAt,
  });

  factory AgencyEvent.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return AgencyEvent(
      id: id,
      type: data['type'] as String? ?? '',
      targetUid: data['targetUid'] as String? ?? '',
      targetName: data['targetName'] as String? ?? '',
      amountBeans: (data['amountBeans'] as num?)?.toInt() ?? 0,
      amountCoins: (data['amountCoins'] as num?)?.toInt() ?? 0,
      note: data['note'] as String? ?? '',
      createdAt: created is DateTime ? created : null,
    );
  }
}

class AgencyGiftRecord {
  final String recipientUid;
  final int totalCoins;
  final int beansEarned;
  final DateTime? createdAt;

  const AgencyGiftRecord({
    required this.recipientUid,
    required this.totalCoins,
    required this.beansEarned,
    this.createdAt,
  });
}

class AgencyWeeklyTask {
  final String id;
  final String title;
  final String detail;
  final int target;
  final int rewardCoins;
  final bool isBeans;

  const AgencyWeeklyTask({
    required this.id,
    required this.title,
    required this.detail,
    required this.target,
    required this.rewardCoins,
    this.isBeans = false,
  });

  static const List<AgencyWeeklyTask> all = [
    AgencyWeeklyTask(
      id: 'weekly_host_income',
      title: 'Host income this week',
      detail: 'Your hosts earn 10,000 beans from gifts this week.',
      target: 10000,
      rewardCoins: 500,
      isBeans: true,
    ),
    AgencyWeeklyTask(
      id: 'weekly_gift_hosts',
      title: 'Gift-receiving hosts',
      detail: '3 different hosts receive gifts this week.',
      target: 3,
      rewardCoins: 500,
    ),
    AgencyWeeklyTask(
      id: 'weekly_team_size',
      title: 'Agency team',
      detail: 'Keep 5 hosts assigned to your agency.',
      target: 5,
      rewardCoins: 1000,
    ),
  ];
}

class AgencyWeeklyClaim {
  final String taskId;
  final int claimCount;
  final DateTime? lastClaimedAt;

  const AgencyWeeklyClaim({
    required this.taskId,
    required this.claimCount,
    this.lastClaimedAt,
  });

  bool get claimedThisWeek {
    final last = lastClaimedAt;
    if (last == null) return false;
    return DateTime.now().difference(last) < const Duration(days: 7);
  }
}

class AgencyMath {
  /// Latest settings screenshot (Dec 27, 2026): agency salary
  /// is 20% of sending by default (editable in Owner settings;
  /// live crediting uses CommissionSettings). Old 15% only
  /// applies to gifts
  /// received before hierarchy commission entries existed, so
  /// old unclaimed salary is never lost or double-counted.
  static const int commissionPercent = 20;
  static const int legacyCommissionPercent = 15;
  /// Host share of diamond pool: pool 35% x host 35%.
  static int hostBeansIncome(int totalGiftReceivedCoins) =>
      (((totalGiftReceivedCoins * 35) ~/ 100) * 35) ~/ 100;

  /// Agency share of diamond pool: pool 35% x agency 20%.
  static int commissionEarnedBeans(int totalGiftReceivedCoins) =>
      (((totalGiftReceivedCoins * 35) ~/ 100) * commissionPercent) ~/ 100;

  static int legacyCommissionEarnedBeans(int totalGiftReceivedCoins) =>
      (totalGiftReceivedCoins * legacyCommissionPercent) ~/ 100;

  static DateTime weekStartPkt(DateTime nowUtc) {
    final pkt = nowUtc.toUtc().add(const Duration(hours: 5));
    final monday = DateTime.utc(
      pkt.year,
      pkt.month,
      pkt.day,
    ).subtract(Duration(days: pkt.weekday - 1));
    return monday.subtract(const Duration(hours: 5));
  }

  static DateTime monthStartPkt(DateTime nowUtc) {
    final pkt = nowUtc.toUtc().add(const Duration(hours: 5));
    return DateTime.utc(
      pkt.year,
      pkt.month,
      1,
    ).subtract(const Duration(hours: 5));
  }
}
