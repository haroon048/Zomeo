/// Mini Voice Party salary policy: salary in USD, sending in
/// diamonds. Commission split updated to the client hierarchy
/// spec of Dec 26, 2026 (supersedes the Dec 25 split).
///
/// - 1 Dollar = 40,000 Coins
/// - Coins to diamonds 2:1 (5,000 coins = 2,500 diamonds),
///   so 20,000 diamonds = $1 salary value.
/// - Every gift's sending distributes automatically to 100%:
///   Host 50%, Owner 18%, Agency 12%, Admin 6%, Super Admin 5%,
///   Manager 4%, Global Manager 3%, BD 2%.
/// - Salary Target Chart T1-T25: host salary $2..$1,500,
///   agency salary is 12% of sending (= 24% of host salary).
///
/// Real-money payout is still not live (no payment method);
/// dollars shown are salary value earned, not cash sent.
class DollarMath {
  static const int coinsPerDollar = 40000;
  static const int diamondsPerDollar = 20000;
  static const int coinsPerDiamond = 2;

  static double usdForCoins(int coins) => coins / coinsPerDollar;
  static double usdForDiamonds(int diamonds) => diamonds / diamondsPerDollar;

  /// Beans in the wallet are the host's diamonds.
  static double usdForBeans(int beans) => usdForDiamonds(beans);

  static String formatUsd(double usd) {
    final sign = usd < 0 ? '-' : '';
    final abs = usd.abs();
    if (abs >= 1000) {
      final whole = abs.toStringAsFixed(0);
      final buf = StringBuffer();
      for (var i = 0; i < whole.length; i++) {
        if (i > 0 && (whole.length - i) % 3 == 0) buf.write(',');
        buf.write(whole[i]);
      }
      return '$sign\$$buf';
    }
    return '$sign\$${abs.toStringAsFixed(2)}';
  }

  static String usdFromCoins(int coins) => formatUsd(usdForCoins(coins));
  static String usdFromBeans(int beans) => formatUsd(usdForBeans(beans));
  static String usdFromDiamonds(int diamonds) =>
      formatUsd(usdForDiamonds(diamonds));

  static GiftDistribution distribute(int giftCoins) {
    int share(int percent) => (giftCoins * percent) ~/ 100;
    final host = share(GiftDistribution.hostPercent);
    final agency = share(GiftDistribution.agencyPercent);
    final agencyShare = agency;
    final admin = share(GiftDistribution.adminPercent);
    final superAdmin = share(GiftDistribution.superAdminPercent);
    final manager = share(GiftDistribution.managerPercent);
    final globalManager = share(GiftDistribution.globalManagerPercent);
    final bd = share(GiftDistribution.bdPercent);
    // Owner takes the rounding remainder so the shares always
    // add back to exactly the gift coins (100%).
    final owner =
        giftCoins -
        host -
        agencyShare -
        admin -
        superAdmin -
        manager -
        globalManager -
        bd;
    return GiftDistribution(
      giftCoins: giftCoins,
      hostDiamonds: host,
      ownerCoins: owner,
      agencyCoins: agencyShare,
      adminCoins: admin,
      superAdminCoins: superAdmin,
      managerCoins: manager,
      globalManagerCoins: globalManager,
      bdCoins: bd,
    );
  }

  static String monthKeyPkt(DateTime nowUtc) {
    final pkt = nowUtc.toUtc().add(const Duration(hours: 5));
    final month = pkt.month.toString().padLeft(2, '0');
    return '${pkt.year}-$month';
  }
}

class GiftDistribution {
  final int giftCoins;

  /// Host share, credited automatically as diamonds (beans).
  final int hostDiamonds;
  final int ownerCoins;
  final int agencyCoins;
  final int adminCoins;
  final int superAdminCoins;
  final int managerCoins;
  final int globalManagerCoins;
  final int bdCoins;

  const GiftDistribution({
    required this.giftCoins,
    required this.hostDiamonds,
    required this.ownerCoins,
    required this.agencyCoins,
    required this.adminCoins,
    required this.superAdminCoins,
    required this.managerCoins,
    required this.globalManagerCoins,
    required this.bdCoins,
  });

  static const int hostPercent = 50;
  static const int ownerPercent = 18;
  static const int agencyPercent = 12;
  static const int adminPercent = 6;
  static const int superAdminPercent = 5;
  static const int managerPercent = 4;
  static const int globalManagerPercent = 3;
  static const int bdPercent = 2;

  int get total =>
      hostDiamonds +
      ownerCoins +
      agencyCoins +
      adminCoins +
      superAdminCoins +
      managerCoins +
      globalManagerCoins +
      bdCoins;
}

/// One row of the Salary Target Chart. [hostSalaryUsd] is the
/// host's monthly salary at this target; the agency salary is
/// 12% of sending, which is 24% of the host's 50% salary.
/// The target is reached when the host's (or team's) diamonds
/// this month are worth at least the host salary.
class SalaryTargetTier {
  final String id;
  final int hostSalaryUsd;

  const SalaryTargetTier({required this.id, required this.hostSalaryUsd});

  double get agencySalaryUsd => hostSalaryUsd * 0.24;
  double get totalSalaryUsd => hostSalaryUsd + agencySalaryUsd;

  /// Host diamonds needed this month to reach this target.
  int get targetDiamonds => hostSalaryUsd * DollarMath.diamondsPerDollar;

  bool reached(int progressDiamonds) => progressDiamonds >= targetDiamonds;
  double progress(int progressDiamonds) =>
      (progressDiamonds / targetDiamonds).clamp(0, 1);
  int remainingDiamonds(int progressDiamonds) =>
      progressDiamonds >= targetDiamonds
      ? 0
      : targetDiamonds - progressDiamonds;
}

class SalaryTargets {
  static const String hostScope = 'host';
  static const String agencyScope = 'agency';

  /// Exact T1-T25 host salary column from the policy poster.
  static const List<SalaryTargetTier> chart = [
    SalaryTargetTier(id: 'T1', hostSalaryUsd: 2),
    SalaryTargetTier(id: 'T2', hostSalaryUsd: 4),
    SalaryTargetTier(id: 'T3', hostSalaryUsd: 6),
    SalaryTargetTier(id: 'T4', hostSalaryUsd: 10),
    SalaryTargetTier(id: 'T5', hostSalaryUsd: 15),
    SalaryTargetTier(id: 'T6', hostSalaryUsd: 20),
    SalaryTargetTier(id: 'T7', hostSalaryUsd: 25),
    SalaryTargetTier(id: 'T8', hostSalaryUsd: 30),
    SalaryTargetTier(id: 'T9', hostSalaryUsd: 35),
    SalaryTargetTier(id: 'T10', hostSalaryUsd: 40),
    SalaryTargetTier(id: 'T11', hostSalaryUsd: 50),
    SalaryTargetTier(id: 'T12', hostSalaryUsd: 65),
    SalaryTargetTier(id: 'T13', hostSalaryUsd: 80),
    SalaryTargetTier(id: 'T14', hostSalaryUsd: 100),
    SalaryTargetTier(id: 'T15', hostSalaryUsd: 130),
    SalaryTargetTier(id: 'T16', hostSalaryUsd: 170),
    SalaryTargetTier(id: 'T17', hostSalaryUsd: 220),
    SalaryTargetTier(id: 'T18', hostSalaryUsd: 280),
    SalaryTargetTier(id: 'T19', hostSalaryUsd: 350),
    SalaryTargetTier(id: 'T20', hostSalaryUsd: 450),
    SalaryTargetTier(id: 'T21', hostSalaryUsd: 600),
    SalaryTargetTier(id: 'T22', hostSalaryUsd: 800),
    SalaryTargetTier(id: 'T23', hostSalaryUsd: 1000),
    SalaryTargetTier(id: 'T24', hostSalaryUsd: 1200),
    SalaryTargetTier(id: 'T25', hostSalaryUsd: 1500),
  ];

  /// Highest target already reached, or null before T1.
  static SalaryTargetTier? achieved(int progressDiamonds) {
    SalaryTargetTier? result;
    for (final tier in chart) {
      if (tier.reached(progressDiamonds)) result = tier;
    }
    return result;
  }

  /// Next target to reach, or null at T25.
  static SalaryTargetTier? next(int progressDiamonds) {
    for (final tier in chart) {
      if (!tier.reached(progressDiamonds)) return tier;
    }
    return null;
  }
}

/// Dollar Coin Reward Sheet (deposit rewards poster). Real
/// recharge is not live yet; these are the policy packs shown
/// in Wallet, no payment is taken in the app.
class DepositReward {
  final int depositUsd;
  final int baseCoins;
  final int commissionCoins;
  final String vipReward;

  /// VIP tier granted automatically with this deposit pack.
  final int vipTier;

  /// VIP duration in days. 0 means permanent.
  final int vipDays;

  const DepositReward({
    required this.depositUsd,
    required this.baseCoins,
    required this.commissionCoins,
    required this.vipReward,
    this.vipTier = 0,
    this.vipDays = 0,
  });

  int get totalCoins => baseCoins + commissionCoins;

  static const List<DepositReward> sheet = [
    DepositReward(
      depositUsd: 150,
      baseCoins: 6000000,
      commissionCoins: 300000,
      vipReward: 'VIP6 • 30 days',
      vipTier: 6,
      vipDays: 30,
    ),
    DepositReward(
      depositUsd: 300,
      baseCoins: 12000000,
      commissionCoins: 600000,
      vipReward: 'VIP6 • 90 days',
      vipTier: 6,
      vipDays: 90,
    ),
    DepositReward(
      depositUsd: 500,
      baseCoins: 20000000,
      commissionCoins: 1000000,
      vipReward: 'VIP7 • 7 days',
      vipTier: 7,
      vipDays: 7,
    ),
    DepositReward(
      depositUsd: 1000,
      baseCoins: 40000000,
      commissionCoins: 2000000,
      vipReward: 'VIP7 • 30 days',
      vipTier: 7,
      vipDays: 30,
    ),
    DepositReward(
      depositUsd: 1500,
      baseCoins: 60000000,
      commissionCoins: 3000000,
      vipReward: 'VIP7 • Permanent',
      vipTier: 7,
      vipDays: 0,
    ),
  ];
}
