/// Hierarchy commission policy. Default percentages are the
/// latest Owner Commission Settings screenshot (Dec 27, 2026):
/// Host 35%, Owner 20%, Agency 20%, Admin 6%, Super Admin 5%,
/// Manager 4%, Global Manager 5%, BD 5% (total 100%).
/// CONFLICT FLAG: Dec 26 spec was Host 50/Owner 18/Agency 12/
/// Admin 6/Super 5/Manager 4/Global 3/BD 2 and item 19's
/// example also says Host 50%; Haroon has not confirmed which
/// is final, so percentages stay editable in Owner Commission
/// Settings (total must be 100) and these are only defaults.
/// Hierarchy: Owner > Global Manager > Manager > Super Admin >
/// Admin > BD > Agency > Host.
/// Rate (Dec 28 update): 1 USD = 60,000 Coins default,
/// editable in Owner settings (pehle 40,000 tha — conflict
/// flag). Total Diamond pool = Coins x 35% (100,000 sending
/// = 35,000 diamonds); split percentages diamond pool par
/// lagte hain, poori sending par nahi.
class CommissionPlan {
  static const List<String> roles = [
    'host',
    'owner',
    'agency',
    'admin',
    'superadmin',
    'manager',
    'globalmanager',
    'bd',
  ];

  static const List<String> commissionRoles = [
    'owner',
    'agency',
    'admin',
    'superadmin',
    'manager',
    'globalmanager',
    'bd',
  ];

  static const Map<String, String> roleLabels = {
    'host': 'Host',
    'owner': 'Owner',
    'agency': 'Agency',
    'admin': 'Admin',
    'superadmin': 'Super Admin',
    'manager': 'Manager',
    'globalmanager': 'Global Manager',
    'bd': 'BD',
  };

  static const Map<String, int> defaultPercents = {
    'host': 35,
    'owner': 20,
    'agency': 20,
    'admin': 6,
    'superadmin': 5,
    'manager': 4,
    'globalmanager': 5,
    'bd': 5,
  };

  /// Monthly earning targets in USD from the client spec. The
  /// bonus amount itself was not supplied, so it defaults to 0
  /// and can be set by the Owner in commission settings.
  static const Map<String, int> monthlyTargetsUsd = {
    'host': 200,
    'agency': 1000,
    'admin': 5000,
    'superadmin': 20000,
    'manager': 50000,
    'globalmanager': 100000,
  };

  static const int defaultWithdrawFeePercent = 5;
  static const int defaultCoinsPerDollar = 60000;
  static const int defaultDiamondPoolPercent = 35;

  /// Total diamond pool from coin sending.
  static int diamondPoolFor(int giftCoins, int poolPercent) =>
      (giftCoins * poolPercent) ~/ 100;

  /// Split of the diamond pool (owner takes rounding
  /// remainder so shares total exactly the pool).
  static Map<String, int> amountsForSending(
    int giftCoins,
    Map<String, int> percents, {
    int poolPercent = defaultDiamondPoolPercent,
  }) => amountsFor(diamondPoolFor(giftCoins, poolPercent), percents);
  static const String ownerPoolUid = 'owner';

  static String normalizeRole(String? role) =>
      (role ?? '').toLowerCase().replaceAll(' ', '').replaceAll('_', '');

  static String labelForRole(String role) =>
      roleLabels[normalizeRole(role)] ?? role;

  static Map<String, int> cleanPercents(Object? raw) {
    final map = raw is Map ? raw : const {};
    // Rules only accept a stored percent that is an integer;
    // anything else falls back to the default there, so the
    // app must read it the same way or every gift mismatches.
    return {
      for (final role in roles)
        role: map[role] is int
            ? map[role] as int
            : (defaultPercents[role] ?? 0),
    };
  }

  static Map<String, int> cleanBonusUsd(Object? raw) {
    final map = raw is Map ? raw : const {};
    return {
      for (final role in monthlyTargetsUsd.keys) role: _intValue(map[role], 0),
    };
  }

  /// Editable monthly settlement targets (USD). Rules only
  /// accept an integer stored value, so anything else falls
  /// back to the client-spec default here exactly like rules.
  /// BD and Owner have no supplied target: they are absent on
  /// purpose and settlement validates them without a target
  /// instead of trapping their diamonds in pending forever.
  static Map<String, int> cleanTargetsUsd(Object? raw) {
    final map = raw is Map ? raw : const {};
    return {
      for (final role in monthlyTargetsUsd.keys)
        role: map[role] is int &&
                (map[role] as int) >= 0 &&
                (map[role] as int) <= 1000000
            ? map[role] as int
            : monthlyTargetsUsd[role]!,
    };
  }

  static int _intValue(Object? value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? fallback;
  }

  static String? validatePercents(Map<String, int> percents) {
    var total = 0;
    for (final role in roles) {
      final value = percents[role] ?? -1;
      if (value < 0 || value > 100) {
        return '${labelForRole(role)} percent must be between 0 and 100.';
      }
      total += value;
    }
    if (total != 100) {
      return 'Commission total must be exactly 100%. It is $total% now.';
    }
    return null;
  }

  /// Coin amount for every role. Non-owner shares are floored;
  /// Owner takes the rounding remainder so the split always adds
  /// back to exactly the gift coins.
  static Map<String, int> amountsFor(int giftCoins, Map<String, int> percents) {
    int share(String role) => (giftCoins * (percents[role] ?? 0)) ~/ 100;
    final amounts = <String, int>{
      for (final role in roles)
        if (role != 'owner') role: share(role),
    };
    final others = amounts.values.fold(0, (sum, value) => sum + value);
    amounts['owner'] = giftCoins - others;
    return amounts;
  }

  static int withdrawFeeDiamonds(int diamonds, int feePercent) =>
      (diamonds * feePercent) ~/ 100;
}

class CommissionSettings {
  final Map<String, int> percents;
  final Map<String, int> bonusUsd;

  /// Monthly settlement target per role in USD (editable).
  final Map<String, int> targetsUsd;
  final String ownerUid;
  final int withdrawFeePercent;
  final String updatedBy;

  /// 1 USD = this many coins (editable, default 60,000).
  final int coinsPerDollar;

  /// Diamond pool percent of sending (default 35).
  final int diamondPoolPercent;

  const CommissionSettings({
    this.percents = CommissionPlan.defaultPercents,
    this.bonusUsd = const {},
    this.targetsUsd = CommissionPlan.monthlyTargetsUsd,
    this.ownerUid = '',
    this.withdrawFeePercent = CommissionPlan.defaultWithdrawFeePercent,
    this.updatedBy = '',
    this.coinsPerDollar = CommissionPlan.defaultCoinsPerDollar,
    this.diamondPoolPercent = CommissionPlan.defaultDiamondPoolPercent,
  });

  /// Coins per diamond at 20,000 diamonds = $1 (60,000 -> 3).
  int get coinsPerDiamond => (coinsPerDollar ~/ 20000).clamp(1, 1000);

  factory CommissionSettings.fromMap(Map<String, dynamic>? data) {
    if (data == null) return const CommissionSettings();
    final fee = data['withdrawFeePercent'];
    final feeValue = fee is num ? fee.toInt() : int.tryParse('${fee ?? ''}');
    // Rules only accept integer stored values; mirror that.
    final rate = data['coinsPerDollar'];
    final pool = data['diamondPoolPercent'];
    return CommissionSettings(
      percents: CommissionPlan.cleanPercents(data['percents']),
      bonusUsd: CommissionPlan.cleanBonusUsd(data['bonusUsd']),
      targetsUsd: CommissionPlan.cleanTargetsUsd(data['targetsUsd']),
      ownerUid: data['ownerUid'] is String ? data['ownerUid'] as String : '',
      withdrawFeePercent: feeValue != null && feeValue >= 0 && feeValue <= 20
          ? feeValue
          : CommissionPlan.defaultWithdrawFeePercent,
      updatedBy: data['updatedBy'] is String ? data['updatedBy'] as String : '',
      coinsPerDollar: rate is int && rate >= 1000 && rate <= 1000000
          ? rate
          : CommissionPlan.defaultCoinsPerDollar,
      diamondPoolPercent: pool is int && pool >= 1 && pool <= 100
          ? pool
          : CommissionPlan.defaultDiamondPoolPercent,
    );
  }

  Map<String, dynamic> toMap() => {
    'percents': percents,
    'bonusUsd': {
      for (final role in CommissionPlan.monthlyTargetsUsd.keys)
        role: bonusUsd[role] ?? 0,
    },
    'targetsUsd': {
      for (final role in CommissionPlan.monthlyTargetsUsd.keys)
        role: targetsUsd[role] ?? CommissionPlan.monthlyTargetsUsd[role]!,
    },
    'ownerUid': ownerUid,
    'withdrawFeePercent': withdrawFeePercent,
    'updatedBy': updatedBy,
    'coinsPerDollar': coinsPerDollar,
    'diamondPoolPercent': diamondPoolPercent,
  };

  int percentFor(String role) =>
      percents[CommissionPlan.normalizeRole(role)] ?? 0;

  int bonusFor(String role) =>
      bonusUsd[CommissionPlan.normalizeRole(role)] ?? 0;

  /// Settlement target for [role], or null when the policy has
  /// no target for it (Owner/BD): no target means settlement
  /// validates pending diamonds without a target gate.
  int? targetFor(String role) =>
      targetsUsd[CommissionPlan.normalizeRole(role)] ??
      CommissionPlan.monthlyTargetsUsd[CommissionPlan.normalizeRole(role)];

  String get effectiveOwnerUid =>
      ownerUid.length >= 5 ? ownerUid : CommissionPlan.ownerPoolUid;
}

class CommissionWallet {
  final String uid;

  /// Valid (settled) commission diamonds: only these can be
  /// claimed. Legacy balances stay here, so no old diamonds
  /// disappear when pending/valid starts.
  final int balanceCoins;

  /// Pending commission diamonds waiting for monthly
  /// settlement. New gift/withdraw-fee commission lands here.
  final int pendingCoins;
  final int totalEarnedCoins;
  final int totalClaimedCoins;
  final String lastTransactionId;

  const CommissionWallet({
    required this.uid,
    this.balanceCoins = 0,
    this.pendingCoins = 0,
    this.totalEarnedCoins = 0,
    this.totalClaimedCoins = 0,
    this.lastTransactionId = '',
  });

  factory CommissionWallet.fromMap(String uid, Map<String, dynamic> data) {
    int value(String key) => data[key] is num ? (data[key] as num).toInt() : 0;
    return CommissionWallet(
      uid: uid,
      balanceCoins: value('balanceCoins'),
      pendingCoins: value('pendingCoins'),
      totalEarnedCoins: value('totalEarnedCoins'),
      totalClaimedCoins: value('totalClaimedCoins'),
      lastTransactionId: data['lastTransactionId'] is String
          ? data['lastTransactionId'] as String
          : '',
    );
  }
}

class CommissionEntry {
  final String id;
  final String uid;
  final String role;
  final String type;
  final int amountCoins;
  final int percent;
  final int giftCoins;
  final String giftId;
  final String senderUid;
  final String hostUid;
  final String sourceRoleUid;
  final String fallbackReason;
  final String monthKey;
  final String label;
  final DateTime? createdAt;

  const CommissionEntry({
    required this.id,
    required this.uid,
    required this.role,
    required this.type,
    required this.amountCoins,
    this.percent = 0,
    this.giftCoins = 0,
    this.giftId = '',
    this.senderUid = '',
    this.hostUid = '',
    this.sourceRoleUid = '',
    this.fallbackReason = '',
    this.monthKey = '',
    this.label = '',
    this.createdAt,
  });

  factory CommissionEntry.fromMap(String id, Map<String, dynamic> data) {
    int value(String key) => data[key] is num ? (data[key] as num).toInt() : 0;
    String text(String key) => data[key] is String ? data[key] as String : '';
    final created = data['createdAt'];
    return CommissionEntry(
      id: id,
      uid: text('uid'),
      role: text('role'),
      type: text('type'),
      amountCoins: value('amountCoins'),
      percent: value('percent'),
      giftCoins: value('giftCoins'),
      giftId: text('giftId'),
      senderUid: text('senderUid'),
      hostUid: text('hostUid'),
      sourceRoleUid: text('sourceRoleUid'),
      fallbackReason: text('fallbackReason'),
      monthKey: text('monthKey'),
      label: text('label'),
      createdAt: created is DateTime ? created : null,
    );
  }

  bool get isEarning => amountCoins > 0 && type != 'claim';
}
