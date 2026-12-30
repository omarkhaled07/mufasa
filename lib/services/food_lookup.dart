import '../data/food_cache.dart';
import '../data/food_units.dart';
import '../data/models.dart';
import 'groq_service.dart';
import 'vision_service.dart';

/// Result of looking a food up and where it came from.
class FoodLookupResult {
  const FoodLookupResult(
    this.food, {
    required this.fromCache,
    this.provider = 'gemini',
    this.note,
  });

  final FoodPer food;

  /// True when it came from the phone (instant, works offline).
  final bool fromCache;

  /// Which provider answered: 'groq', 'gemini' or 'cache'.
  final String provider;

  /// Why the first provider did not answer, when a second one did.
  final String? note;
}

/// Name + unit to nutrition: phone cache first, then the Gemini model chain.
/// Every model answer is cached for next time, keyed by food and unit.
class FoodLookupService {
  FoodLookupService({
    required this.apiKey,
    required this.models,
    this.groqApiKey = '',
    FoodCache? cache,
    GroqService? groq,
  }) : cache = cache ?? FoodCache(),
       _groq = groq;

  final String apiKey;
  final List<String> models;

  /// Optional second provider, tried first when it has a key.
  final String groqApiKey;
  final GroqService? _groq;
  final FoodCache cache;

  Future<List<FoodPer>> savedFoods() => cache.saved();

  /// Whether Google is reachable at all, asked separately from the lookup so
  /// a failed fill can say which part broke.
  Future<ReachabilityResult> reachability() =>
      VisionService(apiKey: apiKey, models: models).reachability();

  /// Unit to start with for [name]: the one used last time, else a guess
  /// from the name (eggs in pieces, milk in ml), else grams.
  Future<FoodUnit> suggestUnit(String name) async {
    final pref = await cache.preferredUnit(name);
    return pref ?? FoodUnit.suggest(name);
  }

  Future<void> rememberUnit(String name, FoodUnit unit) =>
      cache.setPreferredUnit(name, unit);

  Future<FoodLookupResult> lookup(String name, FoodUnit unit) async {
    final hit = await cache.find(name, unit);
    if (hit != null) {
      if (hit.id != null) await cache.touch(hit.id!);
      return FoodLookupResult(hit, fromCache: true);
    }
    final MealEstimate e = await _estimate(name, unit);
    final gramsPerUnit = e.gramsPerUnit;
    final food = FoodPer(
      key: FoodCache.keyFor(name, unit),
      name: name.trim(),
      calories: _clamp(e.calories, unit.isMeasure ? 900 : 5000),
      protein: _clamp(e.protein, unit.isMeasure ? 100 : 500),
      carbs: _clamp(e.carbs, unit.isMeasure ? 100 : 800),
      fat: _clamp(e.fat, unit.isMeasure ? 100 : 500),
      unit: unit,
      gramsPerUnit: (gramsPerUnit != null && gramsPerUnit > 0)
          ? gramsPerUnit
          : null,
    );
    await cache.put(food);
    return FoodLookupResult(
      food,
      fromCache: false,
      provider: _provider,
      note: _note,
    );
  }

  /// The second provider first when it has a key: a Gemini-side abort or a
  /// slow model then costs one fast failure instead of the whole lookup.
  /// The provider that answered the last lookup, and the note explaining why a
  /// provider was skipped.
  String _provider = 'gemini';
  String? _note;

  Future<MealEstimate> _estimate(String name, FoodUnit unit) async {
    final groq =
        _groq ??
        (groqApiKey.trim().isEmpty ? null : GroqService(apiKey: groqApiKey));
    _provider = 'gemini';
    _note = groq == null ? 'Groq: no key in Settings' : null;
    if (groq != null) {
      try {
        final e = await groq.estimateFood(name, unit);
        _provider = 'groq';
        return e;
      } on ScanException catch (e) {
        _note =
            'Groq: ${e.kind.name}'
            '${e.statusCode == null ? '' : ' (HTTP ${e.statusCode})'}'
            '${e.model == null ? '' : ' · ${e.model}'}'
            '${(e.cause ?? '').trim().isEmpty ? '' : ' · ${e.cause!.trim()}'}'
            '${(e.rawBody ?? '').trim().isEmpty ? '' : ' · ${_snippet(e.rawBody!)}'}';
        final fallThrough =
            e.kind == ScanErrorKind.network ||
            e.kind == ScanErrorKind.timeout ||
            e.kind == ScanErrorKind.server ||
            e.kind == ScanErrorKind.quota ||
            e.kind == ScanErrorKind.modelNotFound;
        if (!fallThrough) {
          throw ScanException(
            e.kind,
            statusCode: e.statusCode,
            rawBody: e.rawBody,
            model: e.model,
            version: e.version,
            cause: e.cause,
            providerNote: _note,
          );
        }
      }
    }
    try {
      return await VisionService(
        apiKey: apiKey,
        models: models,
      ).estimateFood(name, unit);
    } on ScanException catch (e) {
      if (_note == null) rethrow;
      throw ScanException(
        e.kind,
        statusCode: e.statusCode,
        rawBody: e.rawBody,
        model: e.model,
        version: e.version,
        cause: e.cause,
        providerNote: _note,
      );
    }
  }

  /// First line of a provider's answer, short enough for the details box.
  static String _snippet(String body) {
    final clean = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    return clean.length <= 160 ? clean : '${clean.substring(0, 160)}...';
  }

  static double _clamp(double v, double max) =>
      v.isNaN ? 0 : v.clamp(0, max).toDouble();

  Future<void> remember(FoodPer food) => cache.put(food);

  Future<void> forget(FoodPer food) => cache.remove(food);
}
