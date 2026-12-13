import 'database_helper.dart';
import 'date_utils.dart';
import 'models.dart';
import 'week_review.dart';

class FoodRepository {
  Future<int> addMeal(MealEntry meal) async {
    final database = await DatabaseHelper.instance.db;
    return database.insert('meal_entries', meal.toMap()..remove('id'));
  }

  Future<List<MealEntry>> mealsForDate(String date) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'meal_entries',
      where: 'date = ?',
      whereArgs: [date],
      orderBy: 'created_at ASC',
    );
    return rows.map(MealEntry.fromMap).toList();
  }

  Future<void> deleteMeal(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.delete('meal_entries', where: 'id = ?', whereArgs: [id]);
  }

  /// Calories per day for the last [days] days, oldest first.
  /// Every date that has at least one logged meal, from [fromKey] onwards.
  /// Used by the streak calendar, where a day either has food or does not.
  Future<Set<String>> mealDaysSince(String fromKey) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT DISTINCT date FROM meal_entries WHERE date >= ?',
      [fromKey],
    );
    return {for (final r in rows) r['date'] as String};
  }

  Future<List<DayCalories>> caloriesForLastDays(int days) async {
    final database = await DatabaseHelper.instance.db;
    final today = DateTime.now();
    final out = <DayCalories>[];
    final rows = await database.rawQuery(
      'SELECT date, SUM(calories) AS total FROM meal_entries '
      'WHERE date >= ? GROUP BY date',
      [dateKey(today.subtract(Duration(days: days - 1)))],
    );
    final byDate = {
      for (final r in rows)
        r['date'] as String: (r['total'] as num?)?.toDouble() ?? 0,
    };
    for (var i = days - 1; i >= 0; i--) {
      final d = dateKey(today.subtract(Duration(days: i)));
      out.add(DayCalories(d, byDate[d] ?? 0));
    }
    return out;
  }

  /// Calories and protein per day for the last [days] days, oldest first.
  /// Days with no meals come back as zero.
  Future<List<DayTotals>> totalsForLastDays(int days) async {
    final database = await DatabaseHelper.instance.db;
    final today = DateTime.now();
    final rows = await database.rawQuery(
      'SELECT date, SUM(calories) AS cal, SUM(protein) AS pro FROM meal_entries '
      'WHERE date >= ? GROUP BY date',
      [dateKey(today.subtract(Duration(days: days - 1)))],
    );
    final byDate = {
      for (final r in rows)
        r['date'] as String: (
          cal: (r['cal'] as num?)?.toDouble() ?? 0,
          pro: (r['pro'] as num?)?.toDouble() ?? 0,
        ),
    };
    final out = <DayTotals>[];
    for (var i = days - 1; i >= 0; i--) {
      final key = dateKey(today.subtract(Duration(days: i)));
      final v = byDate[key];
      out.add(
        DayTotals(date: key, calories: v?.cal ?? 0, protein: v?.pro ?? 0),
      );
    }
    return out;
  }

  Future<int> totalMealsCount() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS c FROM meal_entries',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Calorie totals per day for one month, keyed by yyyy-MM-dd.
  Future<Map<String, double>> caloriesForMonth(int year, int month) async {
    final database = await DatabaseHelper.instance.db;
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final rows = await database.rawQuery(
      'SELECT date, SUM(calories) AS total FROM meal_entries '
      'WHERE date LIKE ? GROUP BY date',
      ['$prefix-%'],
    );
    return {
      for (final r in rows)
        r['date'] as String: (r['total'] as num?)?.toDouble() ?? 0,
    };
  }
}
