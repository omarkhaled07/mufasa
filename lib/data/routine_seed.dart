/// Turns a seeded routine into the rows the database needs, so the seeding can
/// be tested without a database.
///
/// The seeding used to skip an item whose exercise name did not resolve, which
/// would quietly leave a routine with fewer movements than it should have (or
/// none at all). [routineItemRows] reports what it could not resolve instead,
/// and the tests check that every seeded routine resolves every one of its
/// movements.
library;

import 'arnold_program.dart';

class RoutineSeedResult {
  const RoutineSeedResult({required this.rows, required this.missing});

  /// One row per routine exercise, ready to insert.
  final List<Map<String, Object?>> rows;

  /// Names that were not found in the exercise library. Empty is the only
  /// acceptable value for a shipped routine.
  final List<String> missing;

  bool get isComplete => missing.isEmpty;
}

/// Builds the routine_exercises rows for [routine], resolving exercise names
/// through [idByName] (English name -> exercise id).
RoutineSeedResult routineItemRows(
  SeedRoutine routine,
  Map<String, int> idByName,
) {
  final rows = <Map<String, Object?>>[];
  final missing = <String>[];
  var order = 0;
  for (final item in routine.items) {
    final exerciseId = idByName[item.exerciseEn];
    if (exerciseId == null) {
      missing.add(item.exerciseEn);
      continue;
    }
    rows.add({
      'exercise_id': exerciseId,
      'order_index': order++,
      'target_sets': item.sets,
      'target_reps': item.reps,
      'superset_group': item.supersetGroup,
    });
  }
  return RoutineSeedResult(rows: rows, missing: missing);
}
