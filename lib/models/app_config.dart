import 'gift_model.dart';

/// One gift's panel setting: a price override and/or ON/OFF.
/// A null [price] keeps the catalog price.
class GiftOverride {
  final int? price;
  final bool enabled;

  const GiftOverride({this.price, this.enabled = true});
}

/// Global app settings written by the Global Manager Panel to the
/// Firestore document `appConfig/global` and read by every signed-in
/// user. Missing or invalid values fall back to the built-in defaults,
/// so the app behaves exactly as before until a manager changes a
/// setting in the panel.
class AppConfig {
  final Map<int, int> vipPrices;
  final Map<int, int> svipPrices;
  final Map<int, bool> vipEntryEnabled;
  final Map<int, bool> svipEntryEnabled;
  final bool entryEffectsEnabled;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final bool bannerEnabled;
  final String bannerTitle;
  final String bannerText;
  final String notice;
  final Map<String, GiftOverride> giftOverrides;
  final Map<int, int> senderLevelThresholds;
  final Map<int, int> receiverLevelThresholds;

  /// Words masked in room chat and private chat. When the panel has
  /// never saved a list, [defaultBadWords] apply; a saved list (even
  /// an empty one) is used exactly as the manager left it.
  final List<String> badWords;

  const AppConfig({
    this.vipPrices = const {},
    this.svipPrices = const {},
    this.vipEntryEnabled = const {},
    this.svipEntryEnabled = const {},
    this.entryEffectsEnabled = true,
    this.maintenanceMode = false,
    this.maintenanceMessage = '',
    this.bannerEnabled = true,
    this.bannerTitle = '',
    this.bannerText = '',
    this.notice = '',
    this.giftOverrides = const {},
    this.senderLevelThresholds = const {},
    this.receiverLevelThresholds = const {},
    this.badWords = defaultBadWords,
  });

  static const List<String> defaultBadWords = [
    'fuck',
    'fucking',
    'motherfucker',
    'shit',
    'bitch',
    'bastard',
    'asshole',
    'madarchod',
    'behnchod',
    'bhenchod',
    'chutiya',
    'gandu',
    'gaandu',
    'randi',
    'kanjar',
    'haramzada',
    'harami',
    'beghairat',
    'kamina',
    'kutti',
  ];

  static Map<int, int> _priceMap(Object? value, int maxTier) {
    final result = <int, int>{};
    if (value is Map) {
      for (final entry in value.entries) {
        final tier = int.tryParse('${entry.key}');
        final price = entry.value is num
            ? (entry.value as num).toInt()
            : int.tryParse('${entry.value}');
        if (tier != null &&
            tier >= 1 &&
            tier <= maxTier &&
            price != null &&
            price > 0) {
          result[tier] = price;
        }
      }
    }
    return result;
  }

  static const int maxLevel = 70;
  static const int maxLevelThreshold = 200000000000;

  static Map<int, int> _thresholdMap(Object? value) {
    final result = <int, int>{};
    if (value is Map) {
      for (final entry in value.entries) {
        final level = int.tryParse('${entry.key}');
        final coins = entry.value is num
            ? (entry.value as num).toInt()
            : int.tryParse('${entry.value}');
        if (level != null &&
            level >= 1 &&
            level <= maxLevel &&
            coins != null &&
            coins >= 0 &&
            coins <= maxLevelThreshold) {
          result[level] = coins;
        }
      }
    }
    return result;
  }

  static Map<int, bool> _boolMap(Object? value, int maxTier) {
    final result = <int, bool>{};
    if (value is Map) {
      for (final entry in value.entries) {
        final tier = int.tryParse('${entry.key}');
        if (tier != null &&
            tier >= 1 &&
            tier <= maxTier &&
            entry.value is bool) {
          result[tier] = entry.value as bool;
        }
      }
    }
    return result;
  }

  static String _text(Object? value) => value is String ? value.trim() : '';

  static Map<String, GiftOverride> _giftOverrides(Object? value) {
    final result = <String, GiftOverride>{};
    if (value is Map) {
      for (final entry in value.entries) {
        final id = '${entry.key}'.trim();
        final raw = entry.value;
        if (id.isEmpty || raw is! Map) continue;
        final price = raw['price'] is num
            ? (raw['price'] as num).toInt()
            : int.tryParse('${raw['price']}');
        result[id] = GiftOverride(
          price: price != null && price > 0 ? price : null,
          enabled: raw['enabled'] != false,
        );
      }
    }
    return result;
  }

  static List<String> _badWords(Object? value) {
    if (value is! List) return defaultBadWords;
    final words = <String>[];
    for (final raw in value) {
      if (raw is! String) continue;
      final word = raw.trim().toLowerCase();
      if (word.isNotEmpty && word.length <= 40 && !words.contains(word)) {
        words.add(word);
      }
      if (words.length >= 200) break;
    }
    return words;
  }

  factory AppConfig.fromMap(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) return const AppConfig();
    return AppConfig(
      vipPrices: _priceMap(data['vipPrices'], 8),
      svipPrices: _priceMap(data['svipPrices'], 5),
      vipEntryEnabled: _boolMap(data['vipEntryEnabled'], 8),
      svipEntryEnabled: _boolMap(data['svipEntryEnabled'], 5),
      entryEffectsEnabled: data['entryEffectsEnabled'] != false,
      maintenanceMode: data['maintenanceMode'] == true,
      maintenanceMessage: _text(data['maintenanceMessage']),
      bannerEnabled: data['bannerEnabled'] != false,
      bannerTitle: _text(data['bannerTitle']),
      bannerText: _text(data['bannerText']),
      notice: _text(data['notice']),
      giftOverrides: _giftOverrides(data['giftOverrides']),
      senderLevelThresholds: _thresholdMap(data['senderLevelThresholds']),
      receiverLevelThresholds: _thresholdMap(data['receiverLevelThresholds']),
      badWords: _badWords(data['badWords']),
    );
  }

  /// Client milestone list: lifetime gift coins needed to earn
  /// each Sending (LV) badge, levels 1-70.
  static const List<int> defaultSenderLevelThresholds = [
    30000,
    38000,
    47000,
    59000,
    73000,
    92000,
    110000,
    140000,
    180000,
    220000,
    280000,
    350000,
    440000,
    550000,
    690000,
    860000,
    1100000,
    1300000,
    1700000,
    2100000,
    2600000,
    3300000,
    4100000,
    5100000,
    6400000,
    8000000,
    10000000,
    13000000,
    16000000,
    20000000,
    25000000,
    31000000,
    38000000,
    48000000,
    60000000,
    75000000,
    94000000,
    120000000,
    150000000,
    180000000,
    230000000,
    290000000,
    360000000,
    450000000,
    560000000,
    700000000,
    880000000,
    1100000000,
    1370000000,
    1720000000,
    2150000000,
    2680000000,
    3350000000,
    4190000000,
    5250000000,
    6560000000,
    8200000000,
    10260000000,
    12830000000,
    16040000000,
    20060000000,
    25080000000,
    31370000000,
    39230000000,
    49050000000,
    61340000000,
    76710000000,
    95920000000,
    119950000000,
    150000000000,
  ];

  /// Client milestone list: lifetime gift coins needed to earn
  /// each Receiving (heart) badge, levels 1-70.
  static const List<int> defaultReceiverLevelThresholds = [
    50000,
    62000,
    77000,
    96000,
    120000,
    150000,
    190000,
    230000,
    290000,
    360000,
    450000,
    550000,
    690000,
    860000,
    1100000,
    1300000,
    1700000,
    2100000,
    2600000,
    3200000,
    4000000,
    4900000,
    6200000,
    7700000,
    9500000,
    12000000,
    15000000,
    18000000,
    23000000,
    28000000,
    35000000,
    44000000,
    55000000,
    68000000,
    85000000,
    110000000,
    130000000,
    160000000,
    200000000,
    250000000,
    320000000,
    390000000,
    490000000,
    610000000,
    760000000,
    940000000,
    1170000000,
    1460000000,
    1820000000,
    2260000000,
    2820000000,
    3510000000,
    4360000000,
    5430000000,
    6760000000,
    8410000000,
    10470000000,
    13030000000,
    16220000000,
    20190000000,
    25120000000,
    31270000000,
    38920000000,
    48430000000,
    60280000000,
    75020000000,
    93370000000,
    116210000000,
    144630000000,
    180000000000,
  ];

  /// Built-in milestone until the panel saves its own value.
  static int defaultLevelThreshold({
    required bool receiving,
    required int level,
  }) {
    final safe = level.clamp(1, maxLevel);
    return (receiving
        ? defaultReceiverLevelThresholds
        : defaultSenderLevelThresholds)[safe - 1];
  }

  /// Coins needed to reach [level]. Sending uses total gift coins
  /// sent; receiving uses total gift coins received. Panel values
  /// override defaults, and effective thresholds never go backwards
  /// if a neighbouring panel value is out of order.
  int levelThreshold({required bool receiving, required int level}) {
    final safe = level.clamp(1, maxLevel);
    final overrides = receiving
        ? receiverLevelThresholds
        : senderLevelThresholds;
    var threshold = 0;
    for (var current = 1; current <= safe; current++) {
      final value =
          overrides[current] ??
          defaultLevelThreshold(receiving: receiving, level: current);
      // Strictly increasing: equal effective thresholds would let
      // one coin total skip several levels at once. Level 1 needs
      // at least 1 coin, so an assigned Level 0 (0 Exp) always
      // reads back as Level 0, never Level 1.
      final minimum = current == 1 ? 1 : threshold + 1;
      threshold = value > minimum ? value : minimum;
    }
    return threshold;
  }

  /// Earned badge level for a lifetime coin total. Returns 0
  /// before the Level 1 milestone, so no LV/heart badge shows
  /// until that milestone is actually reached.
  int levelForCoins({required bool receiving, required int coins}) {
    final safeCoins = coins < 0 ? 0 : coins;
    var level = 0;
    for (var current = 1; current <= maxLevel; current++) {
      if (safeCoins < levelThreshold(receiving: receiving, level: current)) {
        break;
      }
      level = current;
    }
    return level;
  }

  /// Panel price for a tier, or [fallback] (the catalog price) when the
  /// panel has not changed it.
  int priceFor({required bool svip, required int tier, required int fallback}) {
    final prices = svip ? svipPrices : vipPrices;
    return prices[tier] ?? fallback;
  }

  /// True when the VIP/SVIP entry effect for this level may show.
  /// The master switch and the per-level switch both apply; a level
  /// with no saved setting is ON.
  bool entryEnabled({required bool svip, required int tier}) {
    if (!entryEffectsEnabled || tier < 1) return false;
    final levels = svip ? svipEntryEnabled : vipEntryEnabled;
    return levels[tier] != false;
  }

  /// False when the panel switched this gift OFF. A gift with no
  /// saved setting is ON.
  bool giftEnabled(String giftId) => giftOverrides[giftId]?.enabled != false;

  /// Panel price for a gift, or its catalog price when unchanged.
  int giftPrice(GiftModel gift) => giftOverrides[gift.id]?.price ?? gift.price;

  /// The gift as it should be shown and charged right now.
  /// Custom gifts keep their panel price exactly; catalog
  /// overrides never reprice them.
  GiftModel pricedGift(GiftModel gift) =>
      gift.isCustom ? gift : gift.copyWith(price: giftPrice(gift));

  /// Catalog gifts the gift panel may show: OFF gifts removed, panel
  /// prices applied. Art, name and category stay as in the catalog.
  List<GiftModel> visibleGifts(List<GiftModel> catalog) => [
    for (final gift in catalog)
      if (giftEnabled(gift.id)) pricedGift(gift),
  ];

  static RegExp _badWordPattern(String word) => RegExp(
    '(?<![A-Za-z0-9])${RegExp.escape(word)}(?![A-Za-z0-9])',
    caseSensitive: false,
  );

  bool containsBadWord(String text) {
    if (text.isEmpty) return false;
    for (final word in badWords) {
      if (_badWordPattern(word).hasMatch(text)) return true;
    }
    return false;
  }

  /// Replaces every listed word with `***`, whole words only, so a
  /// normal word that merely contains a listed word is untouched.
  String maskBadWords(String text) {
    var result = text;
    for (final word in badWords) {
      result = result.replaceAll(_badWordPattern(word), '***');
    }
    return result;
  }

  static const badWordNotice =
      'A word in your message was hidden because it is not allowed on Mini Voice Party.';

  bool get hasBanner =>
      bannerEnabled &&
      (bannerTitle.isNotEmpty || bannerText.isNotEmpty || notice.isNotEmpty);

  String get maintenanceText => maintenanceMessage.isNotEmpty
      ? maintenanceMessage
      : 'Mini Voice Party is under maintenance right now. '
            'Please try again in a little while.';
}
