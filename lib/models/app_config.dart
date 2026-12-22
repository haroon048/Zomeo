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
      badWords: _badWords(data['badWords']),
    );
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
  GiftModel pricedGift(GiftModel gift) => gift.copyWith(price: giftPrice(gift));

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
