import 'database_helper.dart';
import 'models.dart';

/// Weekly adaptive-calorie snapshots, kept on the device only.
class AdaptiveRepository {
  static const _table = 'expenditure_log';

  Future<ExpenditurePoint?> latest() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(_table, orderBy: 'date DESC', limit: 1);
    if (rows.isEmpty) return null;
    return ExpenditurePoint.fromMap(rows.first);
  }

  /// Newest first.
  Future<List<ExpenditurePoint>> history({int limit = 26}) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      _table,
      orderBy: 'date DESC',
      limit: limit,
    );
    return rows.map(ExpenditurePoint.fromMap).toList();
  }

  /// One row per day: a second update on the same day replaces the first.
  Future<void> save(ExpenditurePoint point) async {
    final database = await DatabaseHelper.instance.db;
    final map = point.toMap()..remove('id');
    await database.rawInsert(
      'INSERT INTO $_table(date, expenditure, avg_intake, trend_kg_week, '
      'target_training, target_rest, confidence, logged_days, weight_span_days) '
      'VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(date) DO UPDATE SET expenditure = excluded.expenditure, '
      'avg_intake = excluded.avg_intake, trend_kg_week = excluded.trend_kg_week, '
      'target_training = excluded.target_training, '
      'target_rest = excluded.target_rest, confidence = excluded.confidence, '
      'logged_days = excluded.logged_days, '
      'weight_span_days = excluded.weight_span_days',
      [
        map['date'],
        map['expenditure'],
        map['avg_intake'],
        map['trend_kg_week'],
        map['target_training'],
        map['target_rest'],
        map['confidence'],
        map['logged_days'],
        map['weight_span_days'],
      ],
    );
  }
}
