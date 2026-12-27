class WalletModel {
  final String uid;
  final String nickname;
  final String country;
  final int level;
  final int coins;

  /// Valid (settled) diamonds: only these can be withdrawn or
  /// exchanged. Legacy balances stay here (migration safe).
  final int beans;

  /// Pending host diamonds waiting for monthly settlement.
  final int pendingBeans;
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
    this.pendingBeans = 0,
    required this.totalGiftSent,
    required this.totalGiftReceived,
    required this.lastDailyCheckInDate,
    this.vipTier = 0,
  });

  WalletModel copyWith({
    int? coins,
    int? beans,
    int? pendingBeans,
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
      pendingBeans: pendingBeans ?? this.pendingBeans,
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

    String text(String key, String fallback) {
      final value = data[key];
      return value is String && value.isNotEmpty ? value : fallback;
    }

    return WalletModel(
      uid: uid,
      nickname: text('nickname', 'Mini Voice Party user'),
      country: text('country', 'PK'),
      level: amount('level') == 0 ? 1 : amount('level'),
      coins: amount('coins'),
      beans: amount('beans'),
      pendingBeans: amount('pendingBeans'),
      totalGiftSent: amount('totalGiftSent'),
      totalGiftReceived: amount('totalGiftReceived'),
      lastDailyCheckInDate: text('lastDailyCheckInDate', ''),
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
    DateTime? createdAt;
    if (created is DateTime) {
      createdAt = created;
    } else if (created != null) {
      try {
        // Firestore Timestamp without importing Firestore here.
        createdAt = (created as dynamic).toDate() as DateTime;
      } catch (_) {
        createdAt = null;
      }
    }
    String text(String key, String fallback) {
      final value = data[key];
      return value is String && value.isNotEmpty ? value : fallback;
    }

    return LedgerEntry(
      id: id,
      type: text('type', ''),
      label: text('label', 'Wallet activity'),
      amountCoins: data['amountCoins'] is num
          ? (data['amountCoins'] as num).toInt()
          : int.tryParse('${data['amountCoins']}') ?? 0,
      amountBeans: data['amountBeans'] is num
          ? (data['amountBeans'] as num).toInt()
          : int.tryParse('${data['amountBeans']}') ?? 0,
      relatedId: text('relatedId', ''),
      createdAt: createdAt,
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
