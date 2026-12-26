class MedalStats {
  final int totalGiftSent;
  final int totalGiftReceived;
  final int hostGiftCount;
  final int liveSeconds;
  final bool familyJoined;
  final int followCount;
  final int ownedItemCount;
  final bool dailyCheckInClaimed;
  final int level;
  final int beans;

  const MedalStats({
    this.totalGiftSent = 0,
    this.totalGiftReceived = 0,
    this.hostGiftCount = 0,
    this.liveSeconds = 0,
    this.familyJoined = false,
    this.followCount = 0,
    this.ownedItemCount = 0,
    this.dailyCheckInClaimed = false,
    this.level = 1,
    this.beans = 0,
  });
}

class MedalDefinition {
  final String id;
  final String name;
  final String description;
  final String asset;
  final bool Function(MedalStats stats) isEarned;

  const MedalDefinition({
    required this.id,
    required this.name,
    required this.description,
    required this.asset,
    required this.isEarned,
  });
}

class MedalStatus {
  final MedalDefinition definition;
  final bool earned;

  const MedalStatus({required this.definition, required this.earned});

  String get id => definition.id;
  String get name => definition.name;
  String get description => definition.description;
  String get asset => definition.asset;
}

class MedalCatalog {
  const MedalCatalog._();

  static const List<MedalDefinition> definitions = [
    MedalDefinition(
      id: 'first-gift',
      name: 'First Gift',
      description: 'Send your first gift',
      asset: 'assets/cards/medal-first-gift.webp',
      isEarned: _firstGift,
    ),
    MedalDefinition(
      id: 'gift-receiver',
      name: 'Gift Receiver',
      description: 'Receive your first gift',
      asset: 'assets/cards/medal-gift-receiver.webp',
      isEarned: _giftReceiver,
    ),
    MedalDefinition(
      id: 'generous-gifter',
      name: 'Generous Gifter',
      description: 'Send 1,000 coins in gifts',
      asset: 'assets/cards/medal-generous-gifter.webp',
      isEarned: _generousGifter,
    ),
    MedalDefinition(
      id: 'room-star',
      name: 'Room Star',
      description: 'Receive a gift while hosting',
      asset: 'assets/cards/medal-room-star.webp',
      isEarned: _roomStar,
    ),
    MedalDefinition(
      id: 'voice-starter',
      name: 'Voice Starter',
      description: 'Go live on mic for the first time',
      asset: 'assets/cards/medal-voice-starter.webp',
      isEarned: _voiceStarter,
    ),
    MedalDefinition(
      id: 'voice-king',
      name: 'Voice King',
      description: 'Speak on mic for 10 hours',
      asset: 'assets/cards/medal-voice-king.webp',
      isEarned: _voiceKing,
    ),
    MedalDefinition(
      id: 'family-member',
      name: 'Family Member',
      description: 'Join a family',
      asset: 'assets/cards/medal-family-member.webp',
      isEarned: _familyMember,
    ),
    MedalDefinition(
      id: 'social-star',
      name: 'Social Star',
      description: 'Follow your first host',
      asset: 'assets/cards/medal-social-star.webp',
      isEarned: _socialStar,
    ),
    MedalDefinition(
      id: 'collector',
      name: 'Collector',
      description: 'Own a store item',
      asset: 'assets/cards/medal-collector.webp',
      isEarned: _collector,
    ),
    MedalDefinition(
      id: 'daily-check-in',
      name: 'Daily Check-in',
      description: 'Claim a daily reward',
      asset: 'assets/cards/medal-daily-check-in.webp',
      isEarned: _dailyCheckIn,
    ),
    MedalDefinition(
      id: 'level-up',
      name: 'Level Up',
      description: 'Reach level 5',
      asset: 'assets/cards/medal-level-up.webp',
      isEarned: _levelUp,
    ),
    MedalDefinition(
      id: 'bean-earner',
      name: 'Bean Earner',
      description: 'Earn your first beans',
      asset: 'assets/cards/medal-bean-earner.webp',
      isEarned: _beanEarner,
    ),
  ];

  static bool _firstGift(MedalStats s) => s.totalGiftSent > 0;
  static bool _giftReceiver(MedalStats s) => s.totalGiftReceived > 0;
  static bool _generousGifter(MedalStats s) => s.totalGiftSent >= 1000;
  static bool _roomStar(MedalStats s) => s.hostGiftCount > 0;
  static bool _voiceStarter(MedalStats s) => s.liveSeconds > 0;
  static bool _voiceKing(MedalStats s) => s.liveSeconds >= 10 * 3600;
  static bool _familyMember(MedalStats s) => s.familyJoined;
  static bool _socialStar(MedalStats s) => s.followCount > 0;
  static bool _collector(MedalStats s) => s.ownedItemCount > 0;
  static bool _dailyCheckIn(MedalStats s) => s.dailyCheckInClaimed;
  static bool _levelUp(MedalStats s) => s.level >= 5;
  static bool _beanEarner(MedalStats s) => s.beans > 0;

  static List<MedalStatus> statuses(MedalStats stats) => [
    for (final definition in definitions)
      MedalStatus(definition: definition, earned: definition.isEarned(stats)),
  ];

  static List<MedalStatus> earned(MedalStats stats) =>
      statuses(stats).where((status) => status.earned).toList();
}
