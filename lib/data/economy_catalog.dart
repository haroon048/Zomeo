import 'package:flutter/material.dart';

import '../models/gift_model.dart';
import '../models/store_item.dart';

class EconomyCatalog {
  static const welcomeCoins = 100000;
  static const testTopUpCoins = 100000;
  static const dailyRewardCoins = 50;
  static const hostBeansPercent = 70;
  static const rentalDays = 7;

  static int beansForGift(int totalCoins) =>
      (totalCoins * hostBeansPercent) ~/ 100;

  static String pktDateKey(DateTime nowUtc) {
    final pkt = nowUtc.toUtc().add(const Duration(hours: 5));
    final month = pkt.month.toString().padLeft(2, '0');
    final day = pkt.day.toString().padLeft(2, '0');
    return '${pkt.year}-$month-$day';
  }

  static const gifts = <GiftModel>[
    GiftModel(
      id: 'rose',
      name: 'Rose',
      icon: 'heart',
      price: 10,
      category: 'Popular',
    ),
    GiftModel(
      id: 'star',
      name: 'Star',
      icon: 'star',
      price: 50,
      category: 'Popular',
    ),
    GiftModel(
      id: 'spark',
      name: 'Spark',
      icon: 'bolt',
      price: 100,
      category: 'Popular',
    ),
    GiftModel(
      id: 'mic-drop',
      name: 'Mic drop',
      icon: 'mic',
      price: 200,
      category: 'Popular',
    ),
    GiftModel(
      id: 'crown',
      name: 'Crown',
      icon: 'crown',
      price: 999,
      category: 'Luxury',
    ),
    GiftModel(
      id: 'diamond',
      name: 'Diamond',
      icon: 'gem',
      price: 1999,
      category: 'Luxury',
    ),
    GiftModel(
      id: 'trophy',
      name: 'Trophy',
      icon: 'trophy',
      price: 4999,
      category: 'Luxury',
    ),
    GiftModel(
      id: 'gold-box',
      name: 'Gold box',
      icon: 'gift',
      price: 9999,
      category: 'Luxury',
    ),
    GiftModel(
      id: 'lucky-coin',
      name: 'Lucky coin',
      icon: 'coin',
      price: 20,
      category: 'Lucky',
    ),
    GiftModel(
      id: 'lucky-star',
      name: 'Lucky star',
      icon: 'star',
      price: 88,
      category: 'Lucky',
    ),
    GiftModel(
      id: 'lucky-bolt',
      name: 'Lucky bolt',
      icon: 'bolt',
      price: 188,
      category: 'Lucky',
    ),
    GiftModel(
      id: 'lucky-box',
      name: 'Lucky box',
      icon: 'gift',
      price: 288,
      category: 'Lucky',
    ),
  ];

  static GiftModel? giftById(String id) {
    for (final gift in gifts) {
      if (gift.id == id) return gift;
    }
    return null;
  }

  static const storeItems = <StoreItem>[
    StoreItem(
      id: 'golden-suv',
      name: 'Imperial SUV',
      price: 2999,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
    ),
    StoreItem(
      id: 'bomber',
      name: 'Midnight Bomber',
      price: 1850,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
    ),
    StoreItem(
      id: 'magic-lamp',
      name: 'Royal Lamp',
      price: 2500,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'cp-swan',
      name: 'Platinum Swan',
      price: 2477,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
    ),
    StoreItem(
      id: 'golden-knight',
      name: 'Imperial Knight',
      price: 4100,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFF5B942), Color(0xFFFF8A3D)],
    ),
    StoreItem(
      id: 'queen-descends',
      name: 'Royal Queen',
      price: 2977,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFFFC1CC), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'hero-descends',
      name: 'Imperial Hero',
      price: 3300,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFF5D76E), Color(0xFFFF8A3D)],
    ),
    StoreItem(
      id: 'golden-lambor',
      name: 'Imperial Lambor',
      price: 2300,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFF7ED957), Color(0xFF22A06B)],
    ),
    StoreItem(
      id: 'spaceship',
      name: 'Elite Starship',
      price: 1600,
      category: 'Car',
      icon: Icons.rocket_launch,
      colors: [Color(0xFFB388FF), Color(0xFF4A90E2)],
    ),
    StoreItem(
      id: 'golden-frame',
      name: 'Imperial Gold',
      price: 1200,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFD4AF37), Color(0xFF7A4D00)],
    ),
    StoreItem(
      id: 'rose-frame',
      name: 'Ruby Crystal',
      price: 900,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFC21847), Color(0xFF6D0F2B)],
    ),
    StoreItem(
      id: 'royal-frame',
      name: 'Royal Amethyst',
      price: 2500,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFF7C4DFF), Color(0xFF3B1D7A)],
    ),
    StoreItem(
      id: 'star-frame',
      name: 'Neon Elite',
      price: 1500,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFF00D4FF), Color(0xFF064E63)],
    ),
    StoreItem(
      id: 'night-frame',
      name: 'Platinum Swan',
      price: 1800,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFC0C8D8), Color(0xFF3A4356)],
    ),
    StoreItem(
      id: 'cherry-frame',
      name: 'Phoenix Fire',
      price: 750,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFFF7A18), Color(0xFF7A2403)],
    ),
    StoreItem(
      id: 'gold-seat',
      name: 'Imperial Gold Seat',
      price: 2000,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFFD4AF37), Color(0xFF7A4D00)],
    ),
    StoreItem(
      id: 'throne-seat',
      name: 'Ruby Throne',
      price: 4500,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFFC21847), Color(0xFF2B0714)],
    ),
    StoreItem(
      id: 'ocean-seat',
      name: 'Emerald Crystal Seat',
      price: 1400,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFF10B981), Color(0xFF065F46)],
    ),
    StoreItem(
      id: 'flower-seat',
      name: 'Diamond Platinum Seat',
      price: 1100,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFFEEF2F8), Color(0xFF3A4356)],
    ),
    StoreItem(
      id: 'fire-wave',
      name: 'Phoenix Wave',
      price: 1600,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFFFF7A18), Color(0xFF7A2403)],
    ),
    StoreItem(
      id: 'rainbow-wave',
      name: 'Neon Elite Wave',
      price: 2200,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFF00D4FF), Color(0xFF7C4DFF)],
    ),
    StoreItem(
      id: 'gold-wave',
      name: 'Imperial Gold Wave',
      price: 1900,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFFD4AF37), Color(0xFF7A4D00)],
    ),
    StoreItem(
      id: 'ice-wave',
      name: 'Crystal Wave',
      price: 1300,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFF38BDF8), Color(0xFF155E8A)],
    ),
    StoreItem(
      id: 'cp-love-card',
      name: 'CP love card',
      price: 20777,
      category: 'Special',
      icon: Icons.favorite,
      colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
      perDay: false,
    ),
    StoreItem(
      id: 'cp-separation-card',
      name: 'CP separation card',
      price: 4000,
      category: 'Special',
      icon: Icons.heart_broken,
      colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
      perDay: false,
    ),
    StoreItem(
      id: 'brother-relation',
      name: 'Brother Relation',
      price: 10000,
      category: 'Special',
      icon: Icons.handshake,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
      perDay: false,
    ),
    StoreItem(
      id: 'brother-separation',
      name: 'Brother Separation',
      price: 3000,
      category: 'Special',
      icon: Icons.people_outline,
      colors: [Color(0xFFB388FF), Color(0xFF9B5CFF)],
      perDay: false,
    ),
    StoreItem(
      id: 'lucky-id-8888',
      name: 'Lucky ID 8888',
      price: 50000,
      category: 'Unique ID',
      icon: Icons.badge,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
      perDay: false,
    ),
    StoreItem(
      id: 'vip-id-1111',
      name: 'VIP ID 1111',
      price: 30000,
      category: 'Unique ID',
      icon: Icons.badge,
      colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
      perDay: false,
    ),
    StoreItem(
      id: 'star-id-7777',
      name: 'Star ID 7777',
      price: 40000,
      category: 'Unique ID',
      icon: Icons.badge,
      colors: [Color(0xFFE84393), Color(0xFF9B5CFF)],
      perDay: false,
    ),
  ];

  static List<StoreItem> storeItemsFor(String category) =>
      storeItems.where((item) => item.category == category).toList();

  static const svipPrices = <int>[
    12600,
    42000,
    94500,
    210000,
    420000,
    630000,
    980000,
    1400000,
  ];
  static const svipDays = 30;

  static StoreItem svipItem(int tier) => StoreItem(
    id: 'svip-$tier',
    name: 'SVIP $tier',
    price: svipPrices[tier - 1],
    category: 'SVIP',
    icon: Icons.workspace_premium,
    colors: const [Color(0xFFFFD76A), Color(0xFFB8860B)],
  );

  static StoreItem? storeItemById(String id) {
    for (final item in storeItems) {
      if (item.id == id) return item;
    }
    return null;
  }
}
