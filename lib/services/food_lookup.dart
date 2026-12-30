import '../data/food_cache.dart';
import '../data/food_units.dart';
import '../data/models.dart';
import 'vision_service.dart';

/// Result of looking a food up and where it came from.
class FoodLookupResult {
  const FoodLookupResult(this.food, {required this.fromCache});

  final FoodPer food;

  /// True when it came from the phone (instant, works offline).
  final bool fromCache;
}

/// Name + unit to nutrition: phone cache first, then the Gemini model chain.
/// Every model answer is cached for next time, keyed by food and unit.
class FoodLookupService {
  FoodLookupService({
    required this.apiKey,
    required this.models,
    FoodCache? cache,
  }) : cache = cache ?? FoodCache();

  final String apiKey;
  final List<String> models;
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
    final MealEstimate e = await VisionService(
      apiKey: apiKey,
      models: models,
    ).estimateFood(name, unit);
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
    return FoodLookupResult(food, fromCache: false);
  }

  static double _clamp(double v, double max) =>
      v.isNaN ? 0 : v.clamp(0, max).toDouble();

  Future<void> remember(FoodPer food) => cache.put(food);

  Future<void> forget(FoodPer food) => cache.remove(food);
}
