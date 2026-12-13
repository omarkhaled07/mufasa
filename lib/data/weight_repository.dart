import 'database_helper.dart';
import 'date_utils.dart';
import 'models.dart';

/// Body-weight log: one entry per day, kept fully on-device.
class WeightRepository {
  Future<List<WeightEntry>> entries({int limit = 90}) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'body_weights',
      orderBy: 'date DESC',
      limit: limit,
    );
    return rows.map(WeightEntry.fromMap).toList();
  }

  /// Inserts or replaces the entry for [date].
  Future<void> log(double kg, {DateTime? day}) async {
    final database = await DatabaseHelper.instance.db;
    final date = dateKey(dayOnly(day ?? DateTime.now()));
    await database.rawInsert(
      'INSERT INTO body_weights(date, kg) VALUES(?, ?) '
      'ON CONFLICT(date) DO UPDATE SET kg = excluded.kg',
      [date, kg],
    );
  }

  Future<void> delete(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.delete('body_weights', where: 'id = ?', whereArgs: [id]);
  }
}
