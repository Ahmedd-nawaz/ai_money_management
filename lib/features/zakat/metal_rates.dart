import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Phase 15: today's gold/silver rate, fetched by the app itself so
/// the user never has to tell it (Ahmed: "user khud kabhi nahi
/// bataye ga, AI khud bataye").
///
/// Honest sourcing (researched 28 Dec 2026): there is NO free,
/// no-key, documented API for the official APGJSA Pakistan sarafa
/// rate — the association announces once per working day and news
/// sites republish it. So the app fetches the international spot
/// price + USD/PKR from free no-key sources and converts:
///   primary  https://xaus.com/api/v1/spot?currency=PKR&unit=gram
///            (free, no key, gold PKR/gram + silver USD/oz + FX)
///   fallback https://api.gold-api.com/price/XAU and /price/XAG
///            + https://open.er-api.com/v6/latest/USD for PKR
/// The result is labelled an international-rate estimate; the local
/// sarafa rate usually runs a little higher (premium/making), so
/// manual override stays available everywhere. The app NEVER
/// invents a rate: fetch failure + no same-day cache = ask the user.

const double kGramsPerTola = 11.6638;
const double kGramsPerTroyOunce = 31.1034768;

class MetalRates {
  const MetalRates({
    required this.gold24PerGramPkr,
    required this.silverPerGramPkr,
    required this.source,
    required this.fetchedAt,
    required this.fromCache,
  });

  /// 24K gold, PKR per gram.
  final double gold24PerGramPkr;

  /// Silver, PKR per gram.
  final double silverPerGramPkr;

  /// Human source label shown to the user with the rate.
  final String source;
  final DateTime fetchedAt;
  final bool fromCache;

  double get gold22PerGramPkr => gold24PerGramPkr * 22 / 24;
  double get gold24PerTolaPkr => gold24PerGramPkr * kGramsPerTola;
  double get gold22PerTolaPkr => gold22PerGramPkr * kGramsPerTola;
  double get silverPerTolaPkr => silverPerGramPkr * kGramsPerTola;

  bool get isToday {
    final now = DateTime.now();
    return fetchedAt.year == now.year &&
        fetchedAt.month == now.month &&
        fetchedAt.day == now.day;
  }

  Map<String, Object?> toJson() => {
    'gold24PerGramPkr': gold24PerGramPkr,
    'silverPerGramPkr': silverPerGramPkr,
    'source': source,
    'fetchedAt': fetchedAt.toIso8601String(),
  };

  static MetalRates? fromJson(Map<String, dynamic> json, {bool cache = true}) {
    final gold = (json['gold24PerGramPkr'] as num?)?.toDouble();
    final silver = (json['silverPerGramPkr'] as num?)?.toDouble();
    final fetchedAt = DateTime.tryParse('${json['fetchedAt']}');
    if (gold == null || silver == null || fetchedAt == null) return null;
    if (!validMetalRates(gold, silver)) return null;
    return MetalRates(
      gold24PerGramPkr: gold,
      silverPerGramPkr: silver,
      source: '${json['source'] ?? 'cached rate'}',
      fetchedAt: fetchedAt,
      fromCache: cache,
    );
  }
}

/// Sanity ranges (Dec 2026: gold ~Rs 32k/g, silver ~Rs 400/g).
/// Wide enough for years of movement, tight enough to reject a
/// broken/changed API response instead of computing zakat on junk.
bool validMetalRates(double goldPerGramPkr, double silverPerGramPkr) {
  return goldPerGramPkr > 5000 &&
      goldPerGramPkr < 200000 &&
      silverPerGramPkr > 50 &&
      silverPerGramPkr < 5000 &&
      goldPerGramPkr > silverPerGramPkr * 10;
}

/// Parse the XAUS primary response. Returns null on anything odd.
MetalRates? parseXausRates(String body, {DateTime? now}) {
  try {
    final json = jsonDecode(body) as Map<String, dynamic>;
    final xau = json['xau'] as Map<String, dynamic>?;
    final goldPerGram = (xau?['price'] as num?)?.toDouble();
    final silverUsdOz = (json['silver_usd_oz'] as num?)?.toDouble();
    final fx = (json['fx_rate'] as num?)?.toDouble();
    if (goldPerGram == null || silverUsdOz == null || fx == null) {
      return null;
    }
    if (xau?['currency'] != 'PKR' || xau?['unit'] != 'gram') return null;
    final silverPerGram = silverUsdOz * fx / kGramsPerTroyOunce;
    if (!validMetalRates(goldPerGram, silverPerGram)) return null;
    final updated = DateTime.tryParse('${json['updated_at']}')?.toLocal();
    return MetalRates(
      gold24PerGramPkr: goldPerGram,
      silverPerGramPkr: silverPerGram,
      source: 'xaus.com (international rate, PKR mein)',
      fetchedAt: updated ?? now ?? DateTime.now(),
      fromCache: false,
    );
  } catch (_) {
    return null;
  }
}

/// Parse the fallback trio: gold-api XAU, gold-api XAG, er-api FX.
MetalRates? parseFallbackRates(
  String xauBody,
  String xagBody,
  String fxBody, {
  DateTime? now,
}) {
  try {
    final xau = jsonDecode(xauBody) as Map<String, dynamic>;
    final xag = jsonDecode(xagBody) as Map<String, dynamic>;
    final fxJson = jsonDecode(fxBody) as Map<String, dynamic>;
    final goldUsdOz = (xau['price'] as num?)?.toDouble();
    final silverUsdOz = (xag['price'] as num?)?.toDouble();
    final rates = fxJson['rates'] as Map<String, dynamic>?;
    final pkr = (rates?['PKR'] as num?)?.toDouble();
    if (goldUsdOz == null || silverUsdOz == null || pkr == null) return null;
    final goldPerGram = goldUsdOz * pkr / kGramsPerTroyOunce;
    final silverPerGram = silverUsdOz * pkr / kGramsPerTroyOunce;
    if (!validMetalRates(goldPerGram, silverPerGram)) return null;
    return MetalRates(
      gold24PerGramPkr: goldPerGram,
      silverPerGramPkr: silverPerGram,
      source: 'gold-api.com + exchangerate-api (international rate)',
      fetchedAt: now ?? DateTime.now(),
      fromCache: false,
    );
  } catch (_) {
    return null;
  }
}

typedef MetalRateFetcher = Future<MetalRates?> Function();

class MetalRateService {
  MetalRateService({http.Client? client, this._prefs})
    : _client = client ?? http.Client();

  final http.Client _client;
  SharedPreferences? _prefs;

  static const _cacheKey = 'metal_rates_cache_v1';
  static const _timeout = Duration(seconds: 10);

  Future<SharedPreferences> _preferences() async =>
      _prefs ??= await SharedPreferences.getInstance();

  /// Same-day cache first (one fetch per day is plenty for zakat),
  /// then primary, then fallback, then stale cache (labelled by its
  /// date), else null — the caller asks the user, never guesses.
  Future<MetalRates?> todayRates({bool forceRefresh = false}) async {
    final prefs = await _preferences();
    MetalRates? cached;
    final raw = prefs.getString(_cacheKey);
    if (raw != null) {
      try {
        cached = MetalRates.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        cached = null;
      }
    }
    if (!forceRefresh && cached != null && cached.isToday) return cached;

    final fetched = await _fetchPrimary() ?? await _fetchFallback();
    if (fetched != null) {
      await prefs.setString(_cacheKey, jsonEncode(fetched.toJson()));
      return fetched;
    }
    // Offline: stale cache is better than nothing, but its date is
    // always shown so the user can judge / override manually.
    return cached;
  }

  Future<MetalRates?> _fetchPrimary() async {
    try {
      final response = await _client
          .get(
            Uri.parse('https://xaus.com/api/v1/spot?currency=PKR&unit=gram'),
            headers: {'Accept': 'application/json'},
          )
          .timeout(_timeout);
      if (response.statusCode != 200) return null;
      return parseXausRates(response.body);
    } catch (_) {
      return null;
    }
  }

  Future<MetalRates?> _fetchFallback() async {
    try {
      final responses = await Future.wait([
        _client
            .get(Uri.parse('https://api.gold-api.com/price/XAU'))
            .timeout(_timeout),
        _client
            .get(Uri.parse('https://api.gold-api.com/price/XAG'))
            .timeout(_timeout),
        _client
            .get(Uri.parse('https://open.er-api.com/v6/latest/USD'))
            .timeout(_timeout),
      ]);
      if (responses.any((r) => r.statusCode != 200)) return null;
      return parseFallbackRates(
        responses[0].body,
        responses[1].body,
        responses[2].body,
      );
    } catch (_) {
      return null;
    }
  }
}

/// "28 Dec 2026" style date for rate labels.
String rateDateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
