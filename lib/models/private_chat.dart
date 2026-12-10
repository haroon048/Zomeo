class PrivateChat {
  final String id;
  final String otherUid;
  final String otherName;
  final String lastMessage;
  final String lastSenderUid;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const PrivateChat({
    required this.id,
    required this.otherUid,
    required this.otherName,
    required this.lastMessage,
    required this.lastSenderUid,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  PrivateChat copyWith({int? unreadCount}) {
    return PrivateChat(
      id: id,
      otherUid: otherUid,
      otherName: otherName,
      lastMessage: lastMessage,
      lastSenderUid: lastSenderUid,
      lastMessageAt: lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
