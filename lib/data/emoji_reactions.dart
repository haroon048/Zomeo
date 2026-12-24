class EmojiReactions {
  static const Duration visibleFor = Duration(seconds: 3);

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

  /// Ayome panel "Recently" row: last picked emojis, newest first.
  /// Kept for the app session so the row survives panel reopens.
  static final List<String> recentlyUsed = [];

  static void markUsed(String emoji) {
    if (!isValid(emoji)) return;
    recentlyUsed.remove(emoji);
    recentlyUsed.insert(0, emoji);
    if (recentlyUsed.length > 8) {
      recentlyUsed.removeRange(8, recentlyUsed.length);
    }
  }

  /// A room chat message that is exactly one panel emoji renders
  /// as a big emoji in the chat card, Ayome-style.
  static bool isEmojiOnly(String text) => isValid(text.trim());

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
