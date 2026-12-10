import 'package:flutter/material.dart';
import '../models/app_user.dart';
import '../models/room_model.dart';
import '../models/gift_model.dart';
import '../models/transaction_model.dart';
import '../models/mission_model.dart';
import '../models/coin_pack.dart';
import '../models/game_model.dart';
import '../models/game_room_model.dart';
import '../models/store_item.dart';

class MockData {
  static const List<List<int>> tones = [
    [0xFFFF9A8B, 0xFFFFFFFF],
    [0xFF7B5CFF, 0xFFFFFFFF],
    [0xFF2EC4B6, 0xFFFFFFFF],
    [0xFFF5B942, 0xFF1A1405],
    [0xFFE84393, 0xFFFFFFFF],
    [0xFF4A90E2, 0xFFFFFFFF],
  ];
  static List<AppUser> users() => [
    AppUser(
      id: 1,
      name: 'Hira',
      level: 24,
      country: 'PK',
      bio: 'Poetry nights and strong chai.',
    ),
    AppUser(
      id: 2,
      name: 'Zayn',
      level: 31,
      country: 'AE',
      bio: 'Host of Midnight Lounge. Say salaam.',
    ),
    AppUser(
      id: 3,
      name: 'Maya',
      level: 18,
      country: 'IN',
      bio: 'Here to make friends.',
    ),
    AppUser(
      id: 4,
      name: 'Omar',
      level: 27,
      country: 'SA',
      bio: 'Karaoke every Friday.',
    ),
    AppUser(
      id: 5,
      name: 'Sana',
      level: 22,
      country: 'PK',
      bio: 'Study buddy, coffee addict.',
    ),
    AppUser(
      id: 6,
      name: 'Leo',
      level: 15,
      country: 'UK',
      bio: 'Board games and bad puns.',
    ),
    AppUser(
      id: 7,
      name: 'Aiza',
      level: 29,
      country: 'PK',
      bio: 'Urdu shayari on the mic.',
    ),
    AppUser(
      id: 8,
      name: 'Dani',
      level: 20,
      country: 'US',
      bio: 'Stand-up open mic regular.',
    ),
    AppUser(
      id: 9,
      name: 'Rayan',
      level: 12,
      country: 'EG',
      bio: 'New here, be nice.',
    ),
    AppUser(
      id: 10,
      name: 'Noor',
      level: 16,
      country: 'BD',
      bio: 'Late night talker.',
    ),
    AppUser(
      id: 11,
      name: 'Kabir',
      level: 25,
      country: 'IN',
      bio: 'Guitar and gossip.',
    ),
    AppUser(
      id: 12,
      name: 'Lina',
      level: 19,
      country: 'JO',
      bio: 'Language exchange host.',
    ),
    AppUser(
      id: 13,
      name: 'Ayesha',
      level: 36,
      country: 'PK',
      bio: 'Gupshup queen. Mostly welcome.',
    ),
    AppUser(
      id: 14,
      name: 'Bilal',
      level: 21,
      country: 'PK',
      bio: 'Singing and poetry nights.',
    ),
    AppUser(
      id: 15,
      name: 'Layla',
      level: 30,
      country: 'SA',
      bio: 'Arabic songs and stories.',
    ),
    AppUser(
      id: 16,
      name: 'Yusuf',
      level: 17,
      country: 'EG',
      bio: 'Cairo nights, open mic.',
    ),
    AppUser(
      id: 17,
      name: 'Zara',
      level: 40,
      country: 'AF',
      bio: 'Chandni raatein, soft talks.',
    ),
    AppUser(
      id: 18,
      name: 'Farnich',
      level: 12,
      country: 'PK',
      bio: 'New host, come say hi.',
    ),
  ];
  static List<RoomModel> rooms() => [
    RoomModel(
      id: '48213',
      title: 'Midnight Lounge',
      hostId: 2,
      category: 'Chat',
      online: 2431,
    ),
    RoomModel(
      id: '51877',
      title: 'Ghazal and Chai',
      hostId: 1,
      category: 'Music',
      online: 1204,
    ),
    RoomModel(
      id: '60342',
      title: 'Study Together',
      hostId: 5,
      category: 'Study',
      online: 812,
    ),
    RoomModel(
      id: '33190',
      title: 'Karaoke Kings',
      hostId: 4,
      category: 'Singing',
      online: 1987,
    ),
    RoomModel(
      id: '72045',
      title: 'Late Night Games',
      hostId: 6,
      category: 'Games',
      online: 640,
      locked: true,
    ),
    RoomModel(
      id: '18462',
      title: 'Urdu Poetry Circle',
      hostId: 7,
      category: 'Poetry',
      online: 423,
    ),
    RoomModel(
      id: '90517',
      title: 'Make New Friends',
      hostId: 3,
      category: 'Chat',
      online: 355,
    ),
    RoomModel(
      id: '27730',
      title: 'Stand-up Corner',
      hostId: 8,
      category: 'Comedy',
      online: 289,
    ),
  ];
  static const List<String> categories = [
    'All',
    'Chat',
    'Music',
    'Singing',
    'Games',
    'Study',
    'Poetry',
    'Comedy',
  ];
  static List<GiftModel> gifts() => [
    GiftModel(name: 'Rose', icon: 'heart', price: 10, category: 'Popular'),
    GiftModel(name: 'Star', icon: 'star', price: 50, category: 'Popular'),
    GiftModel(name: 'Spark', icon: 'bolt', price: 100, category: 'Popular'),
    GiftModel(name: 'Mic drop', icon: 'mic', price: 200, category: 'Popular'),
    GiftModel(name: 'Crown', icon: 'crown', price: 999, category: 'Luxury'),
    GiftModel(name: 'Diamond', icon: 'gem', price: 1999, category: 'Luxury'),
    GiftModel(name: 'Trophy', icon: 'trophy', price: 4999, category: 'Luxury'),
    GiftModel(name: 'Gold box', icon: 'gift', price: 9999, category: 'Luxury'),
    GiftModel(name: 'Lucky coin', icon: 'coin', price: 20, category: 'Lucky'),
    GiftModel(name: 'Lucky star', icon: 'star', price: 88, category: 'Lucky'),
    GiftModel(name: 'Lucky bolt', icon: 'bolt', price: 188, category: 'Lucky'),
    GiftModel(name: 'Lucky box', icon: 'gift', price: 288, category: 'Lucky'),
  ];
  static List<CoinPack> packs() => [
    CoinPack(coins: 600, price: 0.99),
    CoinPack(coins: 3500, price: 4.99),
    CoinPack(coins: 7000, price: 9.99),
    CoinPack(coins: 21000, price: 29.99),
    CoinPack(coins: 35000, price: 49.99),
  ];
  static const List<String> paymentMethods = [
    'Google Play',
    'Debit or credit card',
    'JazzCash',
    'Easypaisa',
  ];
  static List<TransactionModel> transactions() => [
    TransactionModel(label: 'Recharge', amount: 3500, date: 'Today, 10:12'),
    TransactionModel(
      label: 'Gift: Rose x7',
      amount: -70,
      date: 'Yesterday, 21:40',
    ),
    TransactionModel(
      label: 'Check-in reward',
      amount: 20,
      date: 'Yesterday, 09:01',
    ),
    TransactionModel(label: 'Recharge', amount: 600, date: '12 Nov, 18:22'),
  ];
  static List<MissionModel> missions() => [
    MissionModel(title: 'Join 3 rooms', progress: 1, target: 3, reward: 30),
    MissionModel(title: 'Send a gift', progress: 0, target: 1, reward: 20),
    MissionModel(
      title: 'Stay in a room for 10 minutes',
      progress: 4,
      target: 10,
      reward: 50,
    ),
    MissionModel(title: 'Follow 2 hosts', progress: 2, target: 2, reward: 40),
  ];
  static const List<String> chatLines = [
    'Salaam everyone',
    'Love this vibe',
    'Anyone up for a song?',
    'Mic is clear today',
    'Welcome in!',
    'That was beautiful',
    'Sending good energy',
    'Haha exactly this',
    'Can we get one more?',
    'Sound is perfect tonight',
  ];
  static const List<Map<String, String>> banners = [
    {
      'title': 'Weekly gift race',
      'subtitle': 'Send gifts, climb the board, win a gold frame.',
      'go': 'rank',
    },
    {
      'title': 'Check in daily',
      'subtitle': 'Seven days in a row unlocks a bonus chest.',
      'go': 'tasks',
    },
    {
      'title': 'Go VIP',
      'subtitle': 'Entry effects, gold badge and a private room lock.',
      'go': 'vip',
    },
  ];
  static List<RoomModel> homeRooms() => [
    RoomModel(
      id: '395173',
      title: '80 yar 11 dy',
      hostId: 2,
      category: 'Chat',
      online: 400,
      hostLine: 'Come and join the fun',
      coins: 12400,
    ),
    RoomModel(
      id: '1486041',
      title: 'MT MODEL TOWN CAFE',
      hostId: 1,
      category: 'Music',
      online: 160,
      hostLine: 'Apply to b host code s4arkjd9',
      coins: 8200,
    ),
    RoomModel(
      id: '694652',
      title: 'Skd Friends Club',
      hostId: 5,
      category: 'Games',
      online: 360,
      hostLine: 'HOST CODE: 8wesx8qf',
      coins: 31000,
    ),
    RoomModel(
      id: '615626',
      title: 'Late Night Gupshup',
      hostId: 13,
      category: 'Chat',
      online: 480,
      hostLine: 'MOSTLY WELL COME',
      coins: 200300,
    ),
    RoomModel(
      id: '8106437',
      title: 'Dil Diyan Gallan',
      hostId: 13,
      category: 'Chat',
      online: 360,
      hostLine: 'Respect for all, only mute please',
      coins: 96400,
    ),
    RoomModel(
      id: '6122788',
      title: 'JM WORLD',
      hostId: 14,
      category: 'Chat',
      online: 360,
      hostLine: 'Mic 8 & 9 only for girls',
      coins: 88200,
    ),
    RoomModel(
      id: '8435572',
      title: 'Sindhi Club',
      hostId: 5,
      category: 'Chat',
      online: 280,
      hostLine: 'Loyalty in my DNA and EGO in my mind',
      coins: 44100,
    ),
    RoomModel(
      id: '8213953',
      title: 'Malashia to Dubai Official',
      hostId: 15,
      category: 'Chat',
      online: 200,
      hostLine: 'Bd code: tqw4b6rcb host code: kwvre9t2',
      coins: 37900,
    ),
    RoomModel(
      id: '6408226',
      title: 'Gossip Gang',
      hostId: 1,
      category: 'Chat',
      online: 240,
      hostLine: 'Wlcm everyone, host code: sdye59ye',
      coins: 51200,
    ),
    RoomModel(
      id: '5536513',
      title: 'Best friends forever',
      hostId: 5,
      category: 'Chat',
      online: 280,
      hostLine: 'MY EJENCY CODE: 4A7KCHR MY HOST CODE: x8vfyf5',
      coins: 67400,
    ),
    RoomModel(
      id: '956521',
      title: 'Pashto Wror Jani',
      hostId: 17,
      category: 'Chat',
      online: 560,
      hostLine: 'MOSTLY WELL COME',
      coins: 128000,
    ),
    RoomModel(
      id: '1258989',
      title: 'Teri Meri Kahani',
      hostId: 13,
      category: 'Chat',
      online: 240,
      hostLine: 'Apply for host, apply for bd',
      coins: 45800,
    ),
    RoomModel(
      id: '989810',
      title: 'Chandni Mahal',
      hostId: 17,
      category: 'Chat',
      online: 920,
      hostLine: 'Get BD a88sefjgh, Agency 73f9jyj, Host cysq3f3b',
      coins: 301500,
    ),
    RoomModel(
      id: '959971',
      title: 'Shab-e-Ghazal',
      hostId: 16,
      category: 'Music',
      online: 480,
      hostLine: 'Allah o akbar, shairi ki mehfil',
      coins: 110200,
    ),
    RoomModel(
      id: '766303',
      title: 'Malika-e-Husn',
      hostId: 15,
      category: 'Music',
      online: 160,
      hostLine: 'Fikar jida qail an tfel kli la tndm',
      coins: 22400,
    ),
    RoomModel(
      id: '3933746',
      title: 'Dastan-e-Dil',
      hostId: 16,
      category: 'Chat',
      online: 640,
      hostLine: 'Har zamana badalta hai, hum nahi',
      coins: 156700,
    ),
    RoomModel(
      id: '8410512',
      title: 'Star Night',
      hostId: 15,
      category: 'Chat',
      online: 320,
      hostLine: 'Welcome everyone, enjoy the night',
      coins: 58900,
    ),
    RoomModel(
      id: '2306323',
      title: 'Mehfil-e-Sukhan',
      hostId: 7,
      category: 'Poetry',
      online: 440,
      hostLine: 'Shayari, ghazal aur geet',
      coins: 91300,
    ),
    RoomModel(
      id: '3472930',
      title: 'Duniya-e-Mohabbat',
      hostId: 14,
      category: 'Chat',
      online: 280,
      hostLine: 'Dil se dil tak',
      coins: 47200,
    ),
    RoomModel(
      id: '6560781',
      title: 'Raat Ki Baatein',
      hostId: 13,
      category: 'Chat',
      online: 120,
      hostLine: 'Halki phulki gupshup',
      coins: 19800,
    ),
    RoomModel(
      id: '427737',
      title: 'VIP Lounge Live',
      hostId: 15,
      category: 'Video',
      online: 280,
      hostLine: 'Video room, come say hi',
      isVideo: true,
      coins: 76800,
    ),
    RoomModel(
      id: '6296159',
      title: 'Sur Bahar',
      hostId: 16,
      category: 'Video',
      online: 280,
      hostLine: 'Songs and smiles',
      isVideo: true,
      coins: 62400,
    ),
    RoomModel(
      id: '2640667',
      title: 'Chai aur Baatein',
      hostId: 14,
      category: 'Video',
      online: 280,
      hostLine: 'Video room, everyone welcome',
      isVideo: true,
      coins: 55100,
    ),
    RoomModel(
      id: '4365118',
      title: 'Official Devil Squad',
      hostId: 11,
      category: 'Video',
      online: 160,
      hostLine: 'COME EVERYONE IN DEVIL SQUAD ENJOY HERE',
      isVideo: true,
      coins: 28900,
    ),
    RoomModel(
      id: '9088511',
      title: 'Friends Circle',
      hostId: 3,
      category: 'Video',
      online: 160,
      hostLine: 'Welcome to our lovely room, agency code: qr4t5g',
      isVideo: true,
      coins: 31200,
    ),
    RoomModel(
      id: '759273',
      title: 'Delhi Capitals',
      hostId: 3,
      category: 'Video',
      online: 80,
      hostLine: 'WELCOME INDIA TO PAKISTAN AGENCY',
      isVideo: true,
      coins: 12400,
    ),
    RoomModel(
      id: '6710795',
      title: 'Zindagi Haseen Hai',
      hostId: 5,
      category: 'Video',
      online: 80,
      hostLine: 'Welcome, enjoy the music',
      isVideo: true,
      coins: 9800,
    ),
    RoomModel(
      id: '2640221',
      title: 'Farnich Live',
      hostId: 18,
      category: 'Chat',
      online: 12,
      hostLine: 'New room, be kind',
      coins: 0,
    ),
  ];
  static const List<Map<String, dynamic>> countries = [
    {'name': 'Hot', 'dot': 0xFFFF8A3D, 'flame': true},
    {'name': 'Pakistan', 'dot': 0xFF22A06B, 'flame': false},
    {'name': 'UAE', 'dot': 0xFFD42B2B, 'flame': false},
    {'name': 'Saudi Arabia', 'dot': 0xFF22A06B, 'flame': false},
    {'name': 'Afghanistan', 'dot': 0xFFD42B2B, 'flame': false},
  ];
  static const List<Map<String, String>> promoBanners = [
    {'line1': 'Come and get your', 'line2': 'Custom Gift!', 'go': 'GO'},
    {'line1': 'Recharge', 'line2': 'Bonus', 'go': 'GO'},
  ];
  static const List<Map<String, String>> rankingCards = [
    {'title': 'Lucky Gift', 'badge': 'TOP 1', 'kind': 'gift'},
    {'title': 'Charm', 'badge': 'TOP 1', 'kind': 'charm'},
    {'title': 'Game', 'badge': 'TOP 1', 'kind': 'game'},
    {'title': 'CP', 'badge': 'TOP 3 CP', 'kind': 'cp'},
    {'title': 'Family', 'badge': 'TOP 1', 'kind': 'family'},
  ];
  static List<GameModel> games() => [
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
  static List<GameRoomModel> gameRooms() => [
    GameRoomModel(
      title: '❤️ SUKOON KI DUNIYA ❤️',
      game: 'Ludo',
      hostId: 6,
      status: 'Waiting',
      players: 2,
      heat: 80,
    ),
    GameRoomModel(
      title: 'Hum ❤️',
      game: 'Ludo',
      hostId: 4,
      status: 'Waiting',
      players: 1,
      heat: 40,
    ),
    GameRoomModel(
      title: 'بادشاہ',
      game: 'Ludo',
      hostId: 8,
      status: 'Waiting',
      players: 0,
      heat: 40,
    ),
    GameRoomModel(
      title: 'so cute baby 💯',
      game: 'Ludo',
      hostId: 3,
      status: 'Waiting',
      players: 1,
      heat: 40,
    ),
    GameRoomModel(
      title: 'Lofar • SK',
      game: 'Ludo',
      hostId: 11,
      status: 'Waiting',
      players: 0,
      heat: 0,
    ),
    GameRoomModel(
      title: 'HEER WORLD 🌍',
      game: 'Ludo',
      hostId: 5,
      status: 'Playing',
      players: 4,
      heat: 200,
    ),
  ];
  static List<StoreItem> storeItems(String category) {
    const cars = [
      StoreItem(
        name: 'Golden SUV',
        price: 2999,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
      ),
      StoreItem(
        name: 'Bomber',
        price: 1850,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
      ),
      StoreItem(
        name: 'Magic lamp',
        price: 2500,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
      ),
      StoreItem(
        name: 'CP Swan',
        price: 2477,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
      ),
      StoreItem(
        name: 'Golden Knight',
        price: 4100,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFFF5B942), Color(0xFFFF8A3D)],
      ),
      StoreItem(
        name: 'Queen Descends',
        price: 2977,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFFFFC1CC), Color(0xFFE84393)],
      ),
      StoreItem(
        name: 'Hero Descends',
        price: 3300,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFFF5D76E), Color(0xFFFF8A3D)],
      ),
      StoreItem(
        name: 'Golden Lambor',
        price: 2300,
        category: 'Car',
        icon: Icons.directions_car,
        colors: [Color(0xFF7ED957), Color(0xFF22A06B)],
      ),
      StoreItem(
        name: 'SpaceShip',
        price: 1600,
        category: 'Car',
        icon: Icons.rocket_launch,
        colors: [Color(0xFFB388FF), Color(0xFF4A90E2)],
      ),
    ];
    const frames = [
      StoreItem(
        name: 'Golden Frame',
        price: 1200,
        category: 'Frame',
        icon: Icons.crop_portrait,
        colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
      ),
      StoreItem(
        name: 'Rose Frame',
        price: 900,
        category: 'Frame',
        icon: Icons.crop_portrait,
        colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
      ),
      StoreItem(
        name: 'Royal Frame',
        price: 2500,
        category: 'Frame',
        icon: Icons.crop_portrait,
        colors: [Color(0xFF7B5CFF), Color(0xFF4A90E2)],
      ),
      StoreItem(
        name: 'Star Frame',
        price: 1500,
        category: 'Frame',
        icon: Icons.crop_portrait,
        colors: [Color(0xFF7ED6F2), Color(0xFF22A06B)],
      ),
      StoreItem(
        name: 'Night Frame',
        price: 1800,
        category: 'Frame',
        icon: Icons.crop_portrait,
        colors: [Color(0xFF2E3A66), Color(0xFF7B5CFF)],
      ),
      StoreItem(
        name: 'Cherry Frame',
        price: 750,
        category: 'Frame',
        icon: Icons.crop_portrait,
        colors: [Color(0xFFFF6A88), Color(0xFFD42B2B)],
      ),
    ];
    const seatFrames = [
      StoreItem(
        name: 'Gold Seat',
        price: 2000,
        category: 'Seat Frame',
        icon: Icons.event_seat,
        colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
      ),
      StoreItem(
        name: 'Throne Seat',
        price: 4500,
        category: 'Seat Frame',
        icon: Icons.event_seat,
        colors: [Color(0xFFD42B2B), Color(0xFF8E1B1B)],
      ),
      StoreItem(
        name: 'Ocean Seat',
        price: 1400,
        category: 'Seat Frame',
        icon: Icons.event_seat,
        colors: [Color(0xFF4A90E2), Color(0xFF50C9C3)],
      ),
      StoreItem(
        name: 'Flower Seat',
        price: 1100,
        category: 'Seat Frame',
        icon: Icons.event_seat,
        colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
      ),
    ];
    const micWaves = [
      StoreItem(
        name: 'Fire Wave',
        price: 1600,
        category: 'Mic Wave',
        icon: Icons.graphic_eq,
        colors: [Color(0xFFFF8A3D), Color(0xFFD42B2B)],
      ),
      StoreItem(
        name: 'Rainbow Wave',
        price: 2200,
        category: 'Mic Wave',
        icon: Icons.graphic_eq,
        colors: [Color(0xFF7B5CFF), Color(0xFFE84393)],
      ),
      StoreItem(
        name: 'Gold Wave',
        price: 1900,
        category: 'Mic Wave',
        icon: Icons.graphic_eq,
        colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
      ),
      StoreItem(
        name: 'Ice Wave',
        price: 1300,
        category: 'Mic Wave',
        icon: Icons.graphic_eq,
        colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
      ),
    ];
    const special = [
      StoreItem(
        name: 'CP love card',
        price: 20777,
        category: 'Special',
        icon: Icons.favorite,
        colors: [Color(0xFFFF9A8B), Color(0xFFE84393)],
        perDay: false,
      ),
      StoreItem(
        name: 'CP separation card',
        price: 4000,
        category: 'Special',
        icon: Icons.heart_broken,
        colors: [Color(0xFFB388FF), Color(0xFF7B5CFF)],
        perDay: false,
      ),
      StoreItem(
        name: 'Brother Relation',
        price: 10000,
        category: 'Special',
        icon: Icons.handshake,
        colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
        perDay: false,
      ),
      StoreItem(
        name: 'Brother Separation',
        price: 3000,
        category: 'Special',
        icon: Icons.people_outline,
        colors: [Color(0xFFB388FF), Color(0xFF9B5CFF)],
        perDay: false,
      ),
    ];
    const uniqueIds = [
      StoreItem(
        name: 'Lucky ID 8888',
        price: 50000,
        category: 'Unique ID',
        icon: Icons.badge,
        colors: [Color(0xFFF5D76E), Color(0xFFD9A514)],
        perDay: false,
      ),
      StoreItem(
        name: 'VIP ID 1111',
        price: 30000,
        category: 'Unique ID',
        icon: Icons.badge,
        colors: [Color(0xFF7ED6F2), Color(0xFF4A90E2)],
        perDay: false,
      ),
      StoreItem(
        name: 'Star ID 7777',
        price: 40000,
        category: 'Unique ID',
        icon: Icons.badge,
        colors: [Color(0xFFE84393), Color(0xFF9B5CFF)],
        perDay: false,
      ),
    ];
    switch (category) {
      case 'Frame':
        return frames;
      case 'Seat Frame':
        return seatFrames;
      case 'Mic Wave':
        return micWaves;
      case 'Special':
        return special;
      case 'Unique ID':
        return uniqueIds;
      default:
        return cars;
    }
  }

  static const List<Map<String, dynamic>> familyRanking = [
    {'name': 'Sweet Family', 'score': 982400, 'members': 128},
    {'name': 'Royal Family', 'score': 745300, 'members': 96},
    {'name': 'Star Family', 'score': 610800, 'members': 84},
    {'name': 'Moon Family', 'score': 498200, 'members': 72},
    {'name': 'Gold Family', 'score': 377900, 'members': 65},
    {'name': 'Dream Family', 'score': 301500, 'members': 58},
    {'name': 'Rose Family', 'score': 254000, 'members': 51},
    {'name': 'Lion Family', 'score': 198600, 'members': 44},
  ];
  static const List<Map<String, dynamic>> medals = [
    {
      'name': 'First Gift',
      'desc': 'Send your first gift',
      'icon': Icons.card_giftcard,
      'locked': false,
    },
    {
      'name': 'Top Gifter',
      'desc': 'Reach the top 10 gifters',
      'icon': Icons.emoji_events,
      'locked': false,
    },
    {
      'name': 'Room Star',
      'desc': 'Host a room with 100 listeners',
      'icon': Icons.star,
      'locked': false,
    },
    {
      'name': 'Night Owl',
      'desc': 'Stay in a room past midnight',
      'icon': Icons.nightlight_round,
      'locked': false,
    },
    {
      'name': 'Lucky 777',
      'desc': 'Win 777 in a game',
      'icon': Icons.casino,
      'locked': true,
    },
    {
      'name': 'CP Star',
      'desc': 'Form a CP with another user',
      'icon': Icons.favorite,
      'locked': true,
    },
    {
      'name': 'Family Hero',
      'desc': 'Join a family for 30 days',
      'icon': Icons.family_restroom,
      'locked': true,
    },
    {
      'name': 'Voice King',
      'desc': 'Speak on mic for 10 hours',
      'icon': Icons.mic,
      'locked': true,
    },
    {
      'name': 'Early Bird',
      'desc': 'Check in 7 days in a row',
      'icon': Icons.wb_sunny,
      'locked': false,
    },
  ];
  static const List<Map<String, dynamic>> roomThemes = [
    {
      'name': 'Purple Stage',
      'colors': [0xFF2A1B4E, 0xFF6B3FA0],
    },
    {
      'name': 'Midnight Blue',
      'colors': [0xFF0F1B3D, 0xFF2E5AAC],
    },
    {
      'name': 'Rose Night',
      'colors': [0xFF4E1B2A, 0xFF9B2C4A],
    },
    {
      'name': 'Emerald Night',
      'colors': [0xFF0F3D2E, 0xFF1F7A5C],
    },
    {
      'name': 'Golden Palace',
      'colors': [0xFF4A2F00, 0xFFB8860B],
    },
    {
      'name': 'Lavender Dream',
      'colors': [0xFF3D2A5C, 0xFF7B5CFF],
    },
  ];
  static const List<Map<String, String>> winBanners = [
    {'name': 'MR;JUTT', 'amount': '24000', 'game': 'Slots'},
    {'name': 'Parwej Kha5472', 'amount': '25200', 'game': 'Bounty Football'},
    {'name': '_MAX_GAME_S..', 'amount': '12000', 'game': 'Lucky 777'},
    {'name': 'Ayesha', 'amount': '18000', 'game': 'Tiger Battle'},
  ];
  static const String broadcastMessage =
      'Welcome to the live broadcast! Official 24-hour online inspection of the room\'s contents. Any spread of illegal, vulgar, violent and other bad information will be closed.';
}
