class PrivateChat {
  final String id;
  final String otherUid;
  final String otherName;
  final String otherAvatarUrl;
  final String lastMessage;
  final String lastSenderUid;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const PrivateChat({
    required this.id,
    required this.otherUid,
    required this.otherName,
    this.otherAvatarUrl = '',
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
      otherAvatarUrl: otherAvatarUrl,
      lastMessage: lastMessage,
      lastSenderUid: lastSenderUid,
      lastMessageAt: lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
