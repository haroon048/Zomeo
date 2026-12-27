class ChatMessage {
  final String id;
  final String senderUid;
  final String sender;
  final String text;
  final bool isSystem;
  final bool isGift;
  final bool isMe;
  final DateTime? createdAt;
  final String imageUrl;
  final bool isEntrance;
  final String equippedFrameId;
  final int vipTier;
  final int svipTier;
  final int level;
  final String equippedMicWaveId;
  final String equippedVehicleId;
  final String equippedEntryId;
  final String avatarUrl;
  final bool goldenId;
  final String senderZomeoId;
  final String replyToId;
  final String replyToSender;
  final String replyToText;
  final List<String> senderTags;
  final String recipientUid;
  final String recipientName;
  final String giftName;
  final int giftQuantity;

  /// Custom-gift snapshot saved with the gift line, so hiding
  /// or deleting the gift later never breaks old history art.
  final String giftId;
  final String giftMediaUrl;
  final String giftMediaType;
  final String giftAnimation;

  ChatMessage({
    this.id = '',
    this.senderUid = '',
    required this.sender,
    required this.text,
    this.isSystem = false,
    this.isGift = false,
    this.isMe = false,
    this.createdAt,
    this.imageUrl = '',
    this.isEntrance = false,
    this.equippedFrameId = '',
    this.vipTier = 0,
    this.svipTier = 0,
    this.level = 1,
    this.equippedMicWaveId = '',
    this.equippedVehicleId = '',
    this.equippedEntryId = '',
    this.avatarUrl = '',
    this.goldenId = false,
    this.senderZomeoId = '',
    this.replyToId = '',
    this.replyToSender = '',
    this.replyToText = '',
    this.senderTags = const [],
    this.recipientUid = '',
    this.recipientName = '',
    this.giftName = '',
    this.giftQuantity = 0,
    this.giftId = '',
    this.giftMediaUrl = '',
    this.giftMediaType = '',
    this.giftAnimation = 'none',
  });

  bool get hasReply => replyToSender.isNotEmpty && replyToText.isNotEmpty;
}
