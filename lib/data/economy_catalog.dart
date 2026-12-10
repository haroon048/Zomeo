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
      name: 'Golden SUV',
      price: 2999,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
    ),
    StoreItem(
      id: 'bomber',
      name: 'Bomber',
      price: 1850,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
    ),
    StoreItem(
      id: 'magic-lamp',
      name: 'Magic lamp',
      price: 2500,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'cp-swan',
      name: 'CP Swan',
      price: 2477,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
    ),
    StoreItem(
      id: 'golden-knight',
      name: 'Golden Knight',
      price: 4100,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFF5B942), Color(0xFFFF8A3D)],
    ),
    StoreItem(
      id: 'queen-descends',
      name: 'Queen Descends',
      price: 2977,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFFFC1CC), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'hero-descends',
      name: 'Hero Descends',
      price: 3300,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFFF5D76E), Color(0xFFFF8A3D)],
    ),
    StoreItem(
      id: 'golden-lambor',
      name: 'Golden Lambor',
      price: 2300,
      category: 'Car',
      icon: Icons.directions_car,
      colors: [Color(0xFF7ED957), Color(0xFF22A06B)],
    ),
    StoreItem(
      id: 'spaceship',
      name: 'SpaceShip',
      price: 1600,
      category: 'Car',
      icon: Icons.rocket_launch,
      colors: [Color(0xFFB388FF), Color(0xFF4A90E2)],
    ),
    StoreItem(
      id: 'golden-frame',
      name: 'Golden Frame',
      price: 1200,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
    ),
    StoreItem(
      id: 'rose-frame',
      name: 'Rose Frame',
      price: 900,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'royal-frame',
      name: 'Royal Frame',
      price: 2500,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFF7B5CFF), Color(0xFF4A90E2)],
    ),
    StoreItem(
      id: 'star-frame',
      name: 'Star Frame',
      price: 1500,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFF7ED6F2), Color(0xFF22A06B)],
    ),
    StoreItem(
      id: 'night-frame',
      name: 'Night Frame',
      price: 1800,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFF2E3A66), Color(0xFF7B5CFF)],
    ),
    StoreItem(
      id: 'cherry-frame',
      name: 'Cherry Frame',
      price: 750,
      category: 'Frame',
      icon: Icons.crop_portrait,
      colors: [Color(0xFFFF6A88), Color(0xFFD42B2B)],
    ),
    StoreItem(
      id: 'gold-seat',
      name: 'Gold Seat',
      price: 2000,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
    ),
    StoreItem(
      id: 'throne-seat',
      name: 'Throne Seat',
      price: 4500,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFFD42B2B), Color(0xFF8E1B1B)],
    ),
    StoreItem(
      id: 'ocean-seat',
      name: 'Ocean Seat',
      price: 1400,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFF4A90E2), Color(0xFF50C9C3)],
    ),
    StoreItem(
      id: 'flower-seat',
      name: 'Flower Seat',
      price: 1100,
      category: 'Seat Frame',
      icon: Icons.event_seat,
      colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'fire-wave',
      name: 'Fire Wave',
      price: 1600,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFFFF8A3D), Color(0xFFD42B2B)],
    ),
    StoreItem(
      id: 'rainbow-wave',
      name: 'Rainbow Wave',
      price: 2200,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFF7B5CFF), Color(0xFFE84393)],
    ),
    StoreItem(
      id: 'gold-wave',
      name: 'Gold Wave',
      price: 1900,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
    ),
    StoreItem(
      id: 'ice-wave',
      name: 'Ice Wave',
      price: 1300,
      category: 'Mic Wave',
      icon: Icons.graphic_eq,
      colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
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

  static StoreItem? storeItemById(String id) {
    for (final item in storeItems) {
      if (item.id == id) return item;
    }
    return null;
  }
}
