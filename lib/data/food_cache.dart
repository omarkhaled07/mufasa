import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';
import 'food_units.dart';

/// Nutrition of one food in one [unit]. The values refer to [FoodUnit.base]
/// of that unit: 100 g, 100 ml, or exactly one piece / cup / spoon / slice /
/// serving. [gramsPerUnit] is the gram equivalent of one unit (grams per ml
/// for ml), when known.
class FoodPer {
  const FoodPer({
    this.id,
    required this.key,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.unit = FoodUnit.gram,
    this.gramsPerUnit,
    this.source = 'ai',
    this.isSaved = false,
    this.useCount = 0,
  });

  final int? id;
  final String key;
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final FoodUnit unit;
  final double? gramsPerUnit;

  /// 'ai' (model estimate) or 'user' (values the user typed or corrected).
  final String source;
  final bool isSaved;
  final int useCount;

  /// Values for [qty] of [unit].
  ({double calories, double protein, double carbs, double fat}) scaled(
    double qty,
  ) {
    final f = qty / unit.base;
    return (
      calories: calories * f,
      protein: protein * f,
      carbs: carbs * f,
      fat: fat * f,
    );
  }

  /// Grams for [qty] of [unit], if the gram equivalent is known.
  double? gramsFor(double qty) {
    if (unit == FoodUnit.gram) return qty;
    final g = gramsPerUnit;
    return g == null ? null : g * qty;
  }

  /// Same food from values measured for [qty] of [unit].
  factory FoodPer.fromPortion({
    required String name,
    required double qty,
    required FoodUnit unit,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    double? gramsPerUnit,
    String source = 'user',
    bool isSaved = false,
  }) {
    double p(double v) => v * unit.base / qty;
    return FoodPer(
      key: FoodCache.keyFor(name, unit),
      name: name.trim(),
      calories: p(calories),
      protein: p(protein),
      carbs: p(carbs),
      fat: p(fat),
      unit: unit,
      gramsPerUnit: gramsPerUnit,
      source: source,
      isSaved: isSaved,
    );
  }

  factory FoodPer.fromMap(Map<String, Object?> m) => FoodPer(
    id: m['id'] as int?,
    key: m['key'] as String,
    name: m['name'] as String,
    calories: (m['calories'] as num).toDouble(),
    protein: (m['protein'] as num).toDouble(),
    carbs: (m['carbs'] as num).toDouble(),
    fat: (m['fat'] as num).toDouble(),
    unit: FoodUnit.fromKey(m['unit'] as String?),
    gramsPerUnit: (m['grams_per_unit'] as num?)?.toDouble(),
    source: (m['source'] as String?) ?? 'ai',
    isSaved: (m['is_saved'] as int? ?? 0) == 1,
    useCount: (m['use_count'] as int?) ?? 0,
  );
}

/// Local cache of looked-up foods plus the user's "my foods" list.
class FoodCache {
  /// Lookup key: lowercase, no Arabic diacritics or tatweel, alef / yeh /
  /// teh-marbuta variants unified, whitespace collapsed.
  static String normalize(String name) {
    var t = name.trim().toLowerCase();
    t = t.replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '');
    t = t
        .replaceAll(RegExp('[\u0623\u0625\u0622]'), '\u0627')
        .replaceAll('\u0649', '\u064A')
        .replaceAll('\u0629', '\u0647');
    return t.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Cache key: food and unit together, so "egg" per piece and per gram are
  /// separate entries.
  static String keyFor(String name, FoodUnit unit) =>
      '${normalize(name)}|${unit.key}';

  Future<FoodPer?> find(String name, FoodUnit unit) async {
    if (normalize(name).isEmpty) return null;
    final key = keyFor(name, unit);
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'foods',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : FoodPer.fromMap(rows.first);
  }

  /// Direct key lookup, used by barcode products.
  Future<FoodPer?> byKey(String key) async {
    if (key.isEmpty) return null;
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'foods',
      where: 'key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty ? null : FoodPer.fromMap(rows.first);
  }

  /// Inserts or replaces by key. Keeps the "my foods" flag once it was set,
  /// unless [food] says saved.
  Future<void> put(FoodPer food) async {
    if (food.key.isEmpty || food.key.startsWith('|')) return;
    final database = await DatabaseHelper.instance.db;
    final existing = await database.query(
      'foods',
      where: 'key = ?',
      whereArgs: [food.key],
    );
    final now = DateTime.now().toIso8601String();
    final values = {
      'key': food.key,
      'name': food.name,
      'calories': food.calories,
      'protein': food.protein,
      'carbs': food.carbs,
      'fat': food.fat,
      'unit': food.unit.key,
      'grams_per_unit': food.gramsPerUnit,
      'source': food.source,
      'last_used': now,
    };
    if (existing.isEmpty) {
      await database.insert('foods', {
        ...values,
        'is_saved': food.isSaved ? 1 : 0,
        'use_count': 1,
      });
    } else {
      final old = FoodPer.fromMap(existing.first);
      await database.update(
        'foods',
        {
          ...values,
          'is_saved': (food.isSaved || old.isSaved) ? 1 : 0,
          'use_count': old.useCount + 1,
        },
        where: 'id = ?',
        whereArgs: [old.id],
      );
    }
  }

  Future<void> touch(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.rawUpdate(
      'UPDATE foods SET use_count = use_count + 1, last_used = ? WHERE id = ?',
      [DateTime.now().toIso8601String(), id],
    );
  }

  /// The foods he actually logs, most used first. This is the whole cache by
  /// use count, not just the ones he starred.
  Future<List<FoodPer>> frequent({int limit = 8}) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'foods',
      where: 'use_count > 0',
      orderBy: 'use_count DESC, last_used DESC',
      limit: limit,
    );
    return rows.map(FoodPer.fromMap).toList();
  }

  Future<List<FoodPer>> saved() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'foods',
      where: 'is_saved = 1',
      orderBy: 'use_count DESC, last_used DESC',
    );
    return rows.map(FoodPer.fromMap).toList();
  }

  Future<void> setSaved(int id, bool saved) async {
    final database = await DatabaseHelper.instance.db;
    await database.update(
      'foods',
      {'is_saved': saved ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Removes a food from "my foods". Pure estimates are dropped from the cache
  /// too; foods the user corrected stay cached.
  Future<void> remove(FoodPer food) async {
    final database = await DatabaseHelper.instance.db;
    if (food.id == null) return;
    if (food.source == 'user') {
      await setSaved(food.id!, false);
    } else {
      await database.delete('foods', where: 'id = ?', whereArgs: [food.id]);
    }
  }

  /// The unit the user last used for this food, if any.
  Future<FoodUnit?> preferredUnit(String name) async {
    final key = normalize(name);
    if (key.isEmpty) return null;
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'food_prefs',
      where: 'name_key = ?',
      whereArgs: [key],
    );
    return rows.isEmpty
        ? null
        : FoodUnit.fromKey(rows.first['unit'] as String?);
  }

  Future<void> setPreferredUnit(String name, FoodUnit unit) async {
    final key = normalize(name);
    if (key.isEmpty) return;
    final database = await DatabaseHelper.instance.db;
    await database.insert('food_prefs', {
      'name_key': key,
      'unit': unit.key,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
