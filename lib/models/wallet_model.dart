class WalletModel {
  final String uid;
  final String nickname;
  final String country;
  final int level;
  final int coins;
  final int beans;
  final int totalGiftSent;
  final int totalGiftReceived;
  final String lastDailyCheckInDate;
  final int vipTier;

  const WalletModel({
    required this.uid,
    required this.nickname,
    required this.country,
    required this.level,
    required this.coins,
    required this.beans,
    required this.totalGiftSent,
    required this.totalGiftReceived,
    required this.lastDailyCheckInDate,
    this.vipTier = 0,
  });

  WalletModel copyWith({
    int? coins,
    int? beans,
    int? totalGiftSent,
    int? totalGiftReceived,
  }) {
    return WalletModel(
      uid: uid,
      nickname: nickname,
      country: country,
      level: level,
      coins: coins ?? this.coins,
      beans: beans ?? this.beans,
      totalGiftSent: totalGiftSent ?? this.totalGiftSent,
      totalGiftReceived: totalGiftReceived ?? this.totalGiftReceived,
      lastDailyCheckInDate: lastDailyCheckInDate,
      vipTier: vipTier,
    );
  }

  factory WalletModel.fromMap(String uid, Map<String, dynamic> data) {
    // Legacy wallets may store amounts as strings; the exchange
    // and withdraw services already parse those, so the balance
    // shown here must parse them the same way or Diamond
    // Exchange reports an insufficient balance the user has.
    int amount(String key) {
      final value = data[key];
      if (value is num) return value.toInt();
      return int.tryParse('$value') ?? 0;
    }

    return WalletModel(
      uid: uid,
      nickname: data['nickname'] as String? ?? 'Mini Voice Party user',
      country: data['country'] as String? ?? 'PK',
      level: amount('level') == 0 ? 1 : amount('level'),
      coins: amount('coins'),
      beans: amount('beans'),
      totalGiftSent: amount('totalGiftSent'),
      totalGiftReceived: amount('totalGiftReceived'),
      lastDailyCheckInDate: data['lastDailyCheckInDate'] as String? ?? '',
      vipTier: amount('vipTier').clamp(0, 8),
    );
  }
}

class LedgerEntry {
  final String id;
  final String type;
  final String label;
  final int amountCoins;
  final int amountBeans;
  final String relatedId;
  final DateTime? createdAt;

  const LedgerEntry({
    required this.id,
    required this.type,
    required this.label,
    required this.amountCoins,
    required this.amountBeans,
    required this.relatedId,
    required this.createdAt,
  });

  factory LedgerEntry.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return LedgerEntry(
      id: id,
      type: data['type'] as String? ?? '',
      label: data['label'] as String? ?? 'Wallet activity',
      amountCoins: data['amountCoins'] is num
          ? (data['amountCoins'] as num).toInt()
          : int.tryParse('${data['amountCoins']}') ?? 0,
      amountBeans: data['amountBeans'] is num
          ? (data['amountBeans'] as num).toInt()
          : int.tryParse('${data['amountBeans']}') ?? 0,
      relatedId: data['relatedId'] as String? ?? '',
      createdAt: created is DateTime ? created : null,
    );
  }
}

class InventoryItem {
  final String itemId;
  final DateTime? expiresAt;
  final DateTime? acquiredAt;

  const InventoryItem({
    required this.itemId,
    required this.expiresAt,
    required this.acquiredAt,
  });

  bool get isActive => expiresAt == null || expiresAt!.isAfter(DateTime.now());

  factory InventoryItem.fromMap(String itemId, Map<String, dynamic> data) {
    final expires = data['expiresAt'];
    final acquired = data['acquiredAt'];
    return InventoryItem(
      itemId: itemId,
      expiresAt: expires is DateTime ? expires : null,
      acquiredAt: acquired is DateTime ? acquired : null,
    );
  }
}
