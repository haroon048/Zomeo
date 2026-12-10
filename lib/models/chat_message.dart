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
  });
}
