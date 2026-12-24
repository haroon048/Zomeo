import 'package:flutter/material.dart';

import '../models/game_model.dart';

class CountryOption {
  final String name;
  final String flag;
  final Color dotColor;
  final bool isHot;

  const CountryOption({
    required this.name,
    this.flag = '',
    required this.dotColor,
    this.isHot = false,
  });
}

class PromoBanner {
  final String line1;
  final String line2;
  final String goLabel;
  final String target;

  const PromoBanner({
    required this.line1,
    required this.line2,
    required this.goLabel,
    required this.target,
  });
}

class RoomThemeOption {
  final String name;
  final List<Color> colors;

  const RoomThemeOption({required this.name, required this.colors});
}

class AppCatalog {
  static const List<CountryOption> countries = [
    CountryOption(name: 'Hot', dotColor: Color(0xFFFF8A3D), isHot: true),
    CountryOption(name: 'Pakistan', flag: '🇵🇰', dotColor: Color(0xFF22A06B)),
    CountryOption(name: 'UAE', flag: '🇦🇪', dotColor: Color(0xFFD42B2B)),
    CountryOption(
      name: 'Saudi Arabia',
      flag: '🇸🇦',
      dotColor: Color(0xFF22A06B),
    ),
    CountryOption(
      name: 'Afghanistan',
      flag: '🇦🇫',
      dotColor: Color(0xFFD42B2B),
    ),
    CountryOption(name: 'India', flag: '🇮🇳', dotColor: Color(0xFFFF8A3D)),
    CountryOption(name: 'USA', flag: '🇺🇸', dotColor: Color(0xFF2E7CF6)),
    CountryOption(name: 'UK', flag: '🇬🇧', dotColor: Color(0xFF2E7CF6)),
    CountryOption(name: 'Turkey', flag: '🇹🇷', dotColor: Color(0xFFD42B2B)),
    CountryOption(
      name: 'Bangladesh',
      flag: '🇧🇩',
      dotColor: Color(0xFF22A06B),
    ),
  ];

  static const List<String> roomCategories = [
    'All',
    'Chat',
    'Music',
    'Singing',
    'Games',
    'Study',
    'Poetry',
    'Comedy',
  ];

  static List<String> get createRoomCategories =>
      roomCategories.skip(1).toList();

  static const List<PromoBanner> promoBanners = [
    PromoBanner(
      line1: 'Come and get your',
      line2: 'Custom Gift !',
      goLabel: 'GO',
      target: 'rankings',
    ),
    PromoBanner(
      line1: 'Check your',
      line2: 'Wallet & Beans',
      goLabel: 'GO',
      target: 'wallet',
    ),
  ];

  static const int defaultRoomThemeIndex = 6;

  static const List<RoomThemeOption> roomThemes = [
    RoomThemeOption(
      name: 'Purple Stage',
      colors: [Color(0xFF2A1B4E), Color(0xFF6B3FA0)],
    ),
    RoomThemeOption(
      name: 'Midnight Blue',
      colors: [Color(0xFF0F1B3D), Color(0xFF2E5AAC)],
    ),
    RoomThemeOption(
      name: 'Rose Night',
      colors: [Color(0xFF4E1B2A), Color(0xFF9B2C4A)],
    ),
    RoomThemeOption(
      name: 'Emerald Night',
      colors: [Color(0xFF0F3D2E), Color(0xFF1F7A5C)],
    ),
    RoomThemeOption(
      name: 'Royal Amethyst',
      colors: [Color(0xFF24033F), Color(0xFF6D28D9)],
    ),
    RoomThemeOption(
      name: 'Lavender Dream',
      colors: [Color(0xFF3D2A5C), Color(0xFF7B5CFF)],
    ),
    // Default: the same royal background as Home/Me.
    RoomThemeOption(
      name: 'Mini Voice Party',
      colors: [Color(0xFF4A060D), Color(0xFF7A0E18)],
    ),
  ];

  static final List<GameModel> games = [
    GameModel(
      name: 'Bounty football',
      icon: Icons.sports_soccer,
      colors: [const Color(0xFF7B5CFF), const Color(0xFFB388FF)],
    ),
    GameModel(
      name: 'Luxury car',
      icon: Icons.directions_car,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Greedy Pro',
      icon: Icons.eco,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Fast & Furious',
      icon: Icons.bolt,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Super Lucky 777',
      icon: Icons.star,
      colors: [const Color(0xFF7B5CFF), const Color(0xFF4A90E2)],
    ),
    GameModel(
      name: 'Tiger Battle Dragon',
      icon: Icons.pets,
      colors: [const Color(0xFF4A90E2), const Color(0xFF50C9C3)],
    ),
    GameModel(
      name: 'Gem slot',
      icon: Icons.diamond,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
    GameModel(
      name: 'Fruit turntable 2',
      icon: Icons.local_florist,
      colors: [const Color(0xFFFF6B9D), const Color(0xFF9B5CFF)],
    ),
    GameModel(
      name: 'Original777',
      icon: Icons.casino,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Olympus',
      icon: Icons.temple_buddhist,
      colors: [const Color(0xFF4A90E2), const Color(0xFF9B5CFF)],
    ),
    GameModel(
      name: 'Bounty FIFA',
      icon: Icons.sports_soccer,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Lucky Gem',
      icon: Icons.workspace_premium,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Greedy King',
      icon: Icons.emoji_events,
      colors: [const Color(0xFF4A90E2), const Color(0xFF50C9C3)],
    ),
    GameModel(
      name: 'Fishing Jackpot',
      icon: Icons.phishing,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
    GameModel(
      name: 'Jackpot',
      icon: Icons.stars,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Golden shark',
      icon: Icons.waves,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
    GameModel(
      name: 'Lucky Slot',
      icon: Icons.casino,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Destroy monsters',
      icon: Icons.bug_report,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Sphinx Slot',
      icon: Icons.sports_esports,
      colors: [const Color(0xFF7B5CFF), const Color(0xFFB388FF)],
    ),
    GameModel(
      name: 'Big hammer',
      icon: Icons.construction,
      colors: [const Color(0xFF4A90E2), const Color(0xFF50C9C3)],
    ),
    GameModel(
      name: 'Fruits Legend',
      icon: Icons.sports_esports,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
    GameModel(
      name: 'Prince Slot',
      icon: Icons.sports_esports,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
    GameModel(
      name: '777',
      icon: Icons.casino,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Roulette Star',
      icon: Icons.sports_esports,
      colors: [const Color(0xFF7B5CFF), const Color(0xFFB388FF)],
    ),
    GameModel(
      name: 'Cleopatra Slot',
      icon: Icons.sports_esports,
      colors: [const Color(0xFF7B5CFF), const Color(0xFFB388FF)],
    ),
    GameModel(
      name: 'Lava slot',
      icon: Icons.local_fire_department,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Hunting Dino',
      icon: Icons.pets,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Greedy Cat',
      icon: Icons.sports_esports,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
    GameModel(
      name: 'ZUMA',
      icon: Icons.circle,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Royal Fishing',
      icon: Icons.sports_esports,
      colors: [const Color(0xFF2EC4B6), const Color(0xFF7ED957)],
    ),
    GameModel(
      name: 'Fishing Joy',
      icon: Icons.phishing,
      colors: [const Color(0xFFFF6B9D), const Color(0xFFFF9A3D)],
    ),
    GameModel(
      name: 'Tiger VS Eagle',
      icon: Icons.sports_esports,
      colors: [const Color(0xFF4A90E2), const Color(0xFF50C9C3)],
    ),
    GameModel(
      name: 'Crazy fishing',
      icon: Icons.phishing,
      colors: [const Color(0xFFD9B36A), const Color(0xFFB8A88A)],
    ),
  ];
}
