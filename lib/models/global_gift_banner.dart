/// One big-gift announcement shown as a marquee at the top of
/// every room: who sent which gift to whom, in which room.
class GlobalGiftBanner {
  final String id;
  final String senderUid;
  final String senderName;
  final String senderAvatarUrl;
  final String senderZomeoId;
  final String recipientUid;
  final String recipientName;
  final String recipientZomeoId;
  final String giftId;
  final String giftName;
  final int quantity;
  final int coins;
  final String roomId;
  final String roomName;
  final String roomNumber;
  final DateTime? createdAt;

  const GlobalGiftBanner({
    required this.id,
    required this.senderUid,
    required this.senderName,
    this.senderAvatarUrl = '',
    this.senderZomeoId = '',
    required this.recipientUid,
    required this.recipientName,
    this.recipientZomeoId = '',
    required this.giftId,
    required this.giftName,
    this.quantity = 1,
    required this.coins,
    required this.roomId,
    required this.roomName,
    this.roomNumber = '',
    this.createdAt,
  });

  /// Big gifts only: small gifts never spam every room.
  static const int minCoins = 1000;

  bool get isFresh {
    final at = createdAt;
    if (at == null) return true;
    return DateTime.now().difference(at).inSeconds < 60;
  }

  factory GlobalGiftBanner.fromMap(String id, Map<String, dynamic> data) {
    String s(String key) => data[key] as String? ?? '';
    final created = data['createdAt'];
    return GlobalGiftBanner(
      id: id,
      senderUid: s('senderUid'),
      senderName: s('senderName'),
      senderAvatarUrl: s('senderAvatarUrl'),
      senderZomeoId: s('senderZomeoId'),
      recipientUid: s('recipientUid'),
      recipientName: s('recipientName'),
      recipientZomeoId: s('recipientZomeoId'),
      giftId: s('giftId'),
      giftName: s('giftName'),
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      coins: (data['coins'] as num?)?.toInt() ?? 0,
      roomId: s('roomId'),
      roomName: s('roomName'),
      roomNumber: s('roomNumber'),
      createdAt: created is DateTime ? created : null,
    );
  }
}
