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
  });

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

  bool get hasBanner =>
      bannerEnabled &&
      (bannerTitle.isNotEmpty || bannerText.isNotEmpty || notice.isNotEmpty);

  String get maintenanceText => maintenanceMessage.isNotEmpty
      ? maintenanceMessage
      : 'Zomeo is under maintenance right now. '
            'Please try again in a little while.';
}
