class EmojiReactions {
  static const Duration visibleFor = Duration(seconds: 4);

  static const Map<String, List<String>> categories = {
    'Faces': [
      '😀',
      '😂',
      '🤣',
      '😍',
      '🥰',
      '😘',
      '😎',
      '🤩',
      '😜',
      '😭',
      '🥺',
      '😴',
      '🤔',
      '😱',
      '🥳',
      '😇',
    ],
    'Love': [
      '❤️',
      '💖',
      '💕',
      '💘',
      '💝',
      '🌹',
      '😻',
      '🫶',
      '💋',
      '🌸',
      '🦋',
      '✨',
      '⭐',
      '🌙',
      '☀️',
      '🌈',
    ],
    'Fun': [
      '🔥',
      '🎉',
      '👏',
      '🙌',
      '👍',
      '💯',
      '👑',
      '🎁',
      '🎤',
      '🎵',
      '💃',
      '🕺',
      '🍰',
      '☕',
      '⚽',
      '🏆',
    ],
    'Gestures': [
      '🙏',
      '🤝',
      '👋',
      '✌️',
      '🤟',
      '👌',
      '💪',
      '🫡',
      '🤗',
      '😏',
      '🙈',
      '💤',
      '👀',
      '🗣️',
      '📣',
      '🔔',
    ],
  };

  static List<String> get all =>
      categories.values.expand((emojis) => emojis).toList();

  static bool isValid(String emoji) => all.contains(emoji);

  static String activeEmoji({
    required String emoji,
    required DateTime? at,
    DateTime? now,
  }) {
    if (!isValid(emoji) || at == null) return '';
    final age = (now ?? DateTime.now()).difference(at);
    if (age.isNegative || age > visibleFor) return '';
    return emoji;
  }
}
