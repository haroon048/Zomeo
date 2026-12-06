class ChatMessage {
  final String sender;
  final String text;
  final bool isSystem;
  final bool isGift;
  final bool isMe;
  ChatMessage({required this.sender, required this.text, this.isSystem = false, this.isGift = false, this.isMe = false});
}
