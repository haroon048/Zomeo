import 'package:flutter/material.dart';

class AvatarPresets {
  static const List<String> ids = [
    'preset-1',
    'preset-2',
    'preset-3',
    'preset-4',
    'preset-5',
    'preset-6',
    'preset-7',
    'preset-8',
  ];

  static const List<List<Color>> gradients = [
    [Color(0xFFFF9A8B), Color(0xFFFF6A88)],
    [Color(0xFF7B5CFF), Color(0xFF4A90E2)],
    [Color(0xFF2EC4B6), Color(0xFF22A06B)],
    [Color(0xFFF5B942), Color(0xFFFF8A3D)],
    [Color(0xFFE84393), Color(0xFF9B5CFF)],
    [Color(0xFF4A90E2), Color(0xFF50C9C3)],
    [Color(0xFFD92323), Color(0xFFFF8A3D)],
    [Color(0xFF1B2340), Color(0xFF7B5CFF)],
  ];

  static const List<IconData> icons = [
    Icons.mic,
    Icons.star,
    Icons.music_note,
    Icons.favorite,
    Icons.headset_mic,
    Icons.emoji_emotions,
    Icons.local_fire_department,
    Icons.diamond,
  ];

  static int indexFor(String presetId, int fallbackSeed) {
    final index = ids.indexOf(presetId);
    if (index >= 0) return index;
    return fallbackSeed.abs() % ids.length;
  }

  static bool isValid(String presetId) =>
      presetId.isEmpty || ids.contains(presetId);
}
