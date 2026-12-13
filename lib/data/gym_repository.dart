import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';
import 'date_utils.dart';
import 'models.dart';

class GymRepository {
  // Exercises -------------------------------------------------------------
  Future<List<Exercise>> allExercises({String? query}) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'exercises',
      where: (query == null || query.trim().isEmpty)
          ? null
          : 'name_ar LIKE ? OR name_en LIKE ?',
      whereArgs: (query == null || query.trim().isEmpty)
          ? null
          : ['%${query.trim()}%', '%${query.trim()}%'],
      orderBy: 'muscle_group ASC, name_ar ASC',
    );
    return rows.map(Exercise.fromMap).toList();
  }

  Future<int> addExercise(Exercise exercise) async {
    final database = await DatabaseHelper.instance.db;
    return database.insert('exercises', exercise.toMap()..remove('id'));
  }

  /// True when another exercise already has this English or Arabic name.
  Future<bool> nameTaken(String nameEn, String nameAr, {int? excludeId}) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'exercises',
      columns: ['id'],
      where: '(LOWER(name_en) = ? OR name_ar = ?) AND id != ?',
      whereArgs: [nameEn.toLowerCase(), nameAr, excludeId ?? -1],
    );
    return rows.isNotEmpty;
  }

  Future<Exercise?> exerciseById(int id) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'exercises',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    return Exercise.fromMap(rows.first);
  }

  // Routines --------------------------------------------------------------
  Future<List<Routine>> routines() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query('routines', orderBy: 'created_at DESC');
    final out = <Routine>[];
    for (final r in rows) {
      out.add(await _routineWithItems(Routine.fromMap(r)));
    }
    return out;
  }

  Future<Routine> _routineWithItems(Routine routine) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT re.*, e.name_en, e.name_ar, e.muscle_group, e.equipment, e.is_custom, e.seed_key, e.photo_path, e.secondary, e.notes '
      'FROM routine_exercises re JOIN exercises e ON e.id = re.exercise_id '
      'WHERE re.routine_id = ? ORDER BY re.order_index ASC',
      [routine.id],
    );
    final items = rows
        .map((m) => RoutineExercise.fromMap(m, exercise: Exercise.fromMap(m)))
        .toList();
    return Routine(
      id: routine.id,
      name: routine.name,
      nameAr: routine.nameAr,
      createdAt: routine.createdAt,
      items: items,
    );
  }

  Future<int> createRoutine(String name, List<RoutineExercise> items) async {
    final database = await DatabaseHelper.instance.db;
    final id = await database.insert('routines', {
      'name': name,
      'created_at': DateTime.now().toIso8601String(),
    });
    for (var i = 0; i < items.length; i++) {
      final map = items[i].toMap()
        ..remove('id')
        ..['routine_id'] = id
        ..['order_index'] = i;
      await database.insert('routine_exercises', map);
    }
    return id;
  }

  Future<void> deleteRoutine(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.delete(
      'routine_exercises',
      where: 'routine_id = ?',
      whereArgs: [id],
    );
    await database.delete('routines', where: 'id = ?', whereArgs: [id]);
  }

  // Workouts ---------------------------------------------------------------
  Future<int> startWorkout({required String name, int? routineId}) async {
    final database = await DatabaseHelper.instance.db;
    return database.insert('workouts', {
      'date': dateKey(DateTime.now()),
      'name': name,
      'routine_id': routineId,
      'started_at': DateTime.now().toIso8601String(),
      'finished_at': null,
      'notes': null,
    });
  }

  /// The single in-progress workout, if any (only one at a time is allowed).
  Future<Workout?> activeWorkout() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'workouts',
      where: 'finished_at IS NULL',
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Workout.fromMap(rows.first);
  }

  Future<void> finishWorkout(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.update(
      'workouts',
      {'finished_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteWorkout(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.delete(
      'workout_sets',
      where: 'workout_id = ?',
      whereArgs: [id],
    );
    await database.delete('workouts', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Workout>> finishedWorkouts({int limit = 100}) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'workouts',
      where: 'finished_at IS NOT NULL',
      orderBy: 'finished_at DESC',
      limit: limit,
    );
    return rows.map(Workout.fromMap).toList();
  }

  Future<Workout?> lastFinishedWorkout() async {
    final list = await finishedWorkouts(limit: 1);
    return list.isEmpty ? null : list.first;
  }

  Future<int> finishedWorkoutCount() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS c FROM workouts WHERE finished_at IS NOT NULL',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  // Sets --------------------------------------------------------------------
  Future<int> addSet(WorkoutSet set) async {
    final database = await DatabaseHelper.instance.db;
    return database.insert('workout_sets', set.toMap()..remove('id'));
  }

  Future<void> updateSet(WorkoutSet set) async {
    final database = await DatabaseHelper.instance.db;
    await database.update(
      'workout_sets',
      set.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [set.id],
    );
  }

  Future<void> deleteSet(int id) async {
    final database = await DatabaseHelper.instance.db;
    await database.delete('workout_sets', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WorkoutSet>> setsForWorkout(int workoutId) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT ws.*, e.name_en, e.name_ar, e.muscle_group, e.equipment, e.is_custom, e.seed_key, e.photo_path, e.secondary, e.notes '
      'FROM workout_sets ws JOIN exercises e ON e.id = ws.exercise_id '
      'WHERE ws.workout_id = ? ORDER BY ws.id ASC',
      [workoutId],
    );
    return rows
        .map((m) => WorkoutSet.fromMap(m, exercise: Exercise.fromMap(m)))
        .toList();
  }

  /// Total lifted volume (kg = sum of weight*reps) per ISO week label,
  /// for the last [weeks] weeks, oldest first.
  Future<List<double>> weeklyVolume(int weeks) async {
    final database = await DatabaseHelper.instance.db;
    final cutoff = DateTime.now().subtract(Duration(days: 7 * weeks));
    final rows = await database.rawQuery(
      'SELECT w.started_at AS started, SUM(ws.weight_kg * ws.reps) AS vol '
      'FROM workout_sets ws JOIN workouts w ON w.id = ws.workout_id '
      'WHERE w.finished_at IS NOT NULL AND w.started_at >= ? '
      'GROUP BY w.id',
      [cutoff.toIso8601String()],
    );
    final buckets = List<double>.filled(weeks, 0);
    final now = DateTime.now();
    for (final r in rows) {
      final started = DateTime.tryParse(r['started'] as String? ?? '');
      if (started == null) continue;
      final weekIndex =
          weeks - 1 - (now.difference(started).inDays ~/ 7).clamp(0, weeks - 1);
      buckets[weekIndex] += (r['vol'] as num?)?.toDouble() ?? 0;
    }
    return buckets;
  }

  // Exercise editing -------------------------------------------------------
  Future<void> updateExercise(Exercise exercise) async {
    final database = await DatabaseHelper.instance.db;
    await database.update(
      'exercises',
      exercise.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [exercise.id],
    );
  }

  /// Deletes a custom exercise. Refuses when the exercise is already used by a
  /// routine or a logged workout, so history is never orphaned.
  Future<void> deleteExercise(int id) async {
    final database = await DatabaseHelper.instance.db;
    final used =
        Sqflite.firstIntValue(
          await database.rawQuery(
            'SELECT (SELECT COUNT(*) FROM routine_exercises WHERE exercise_id = ?) '
            '+ (SELECT COUNT(*) FROM workout_sets WHERE exercise_id = ?)',
            [id, id],
          ),
        ) ??
        0;
    if (used > 0) {
      throw StateError('exercise-in-use');
    }
    await database.delete('exercises', where: 'id = ?', whereArgs: [id]);
  }

  // Single workouts --------------------------------------------------------
  Future<Workout?> workoutById(int id) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'workouts',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    return Workout.fromMap(rows.first);
  }

  Future<void> updateWorkout(Workout workout) async {
    final database = await DatabaseHelper.instance.db;
    await database.update(
      'workouts',
      workout.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [workout.id],
    );
  }

  /// Every set of one exercise across finished workouts, newest first.
  Future<List<ExerciseSession>> sessionsForExercise(
    int exerciseId, {
    int limit = 20,
  }) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT ws.*, w.date AS w_date, w.started_at AS w_started, '
      'e.name_en, e.name_ar, e.muscle_group, e.equipment, e.is_custom, e.seed_key, e.photo_path, e.secondary, e.notes '
      'FROM workout_sets ws '
      'JOIN workouts w ON w.id = ws.workout_id '
      'JOIN exercises e ON e.id = ws.exercise_id '
      'WHERE ws.exercise_id = ? AND w.finished_at IS NOT NULL '
      'ORDER BY w.started_at DESC, ws.set_index ASC',
      [exerciseId],
    );
    final sessions = <ExerciseSession>[];
    for (final row in rows) {
      final workoutId = row['workout_id'] as int;
      final set = WorkoutSet.fromMap(row, exercise: Exercise.fromMap(row));
      if (sessions.isNotEmpty && sessions.last.workoutId == workoutId) {
        sessions.last.sets.add(set);
      } else {
        if (sessions.length >= limit) break;
        sessions.add(
          ExerciseSession(
            workoutId: workoutId,
            date: row['w_date'] as String,
            startedAt: row['w_started'] as String,
            sets: [set],
          ),
        );
      }
    }
    return sessions;
  }

  /// The heaviest set ever logged for an exercise.
  Future<WorkoutSet?> bestSetFor(int exerciseId) async {
    final sessions = await sessionsForExercise(exerciseId, limit: 200);
    WorkoutSet? best;
    for (final session in sessions) {
      for (final set in session.sets) {
        if (set.weightKg <= 0) continue;
        if (best == null ||
            set.weightKg > best.weightKg ||
            (set.weightKg == best.weightKg && set.reps > best.reps)) {
          best = set;
        }
      }
    }
    return best;
  }

  /// Sets from the most recent finished workout that included this exercise.
  Future<List<WorkoutSet>> previousSetsFor(int exerciseId) async {
    final sessions = await sessionsForExercise(exerciseId, limit: 1);
    return sessions.isEmpty ? const [] : sessions.first.sets;
  }

  // Routines ---------------------------------------------------------------
  Future<Routine?> routineById(int id) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.query(
      'routines',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return null;
    return _routineWithItems(Routine.fromMap(rows.first));
  }

  Future<void> updateRoutine(
    int id,
    String name,
    List<RoutineExercise> items,
  ) async {
    final database = await DatabaseHelper.instance.db;
    await database.update(
      'routines',
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
    await database.delete(
      'routine_exercises',
      where: 'routine_id = ?',
      whereArgs: [id],
    );
    for (var i = 0; i < items.length; i++) {
      final map = items[i].toMap()
        ..remove('id')
        ..['routine_id'] = id
        ..['order_index'] = i;
      await database.insert('routine_exercises', map);
    }
  }

  /// Copies a routine with all its exercises.
  Future<int> duplicateRoutine(int id) async {
    final database = await DatabaseHelper.instance.db;
    final original = await routineById(id);
    if (original == null) throw StateError('routine-not-found');
    final newId = await database.insert('routines', {
      'name': '${original.name} (2)',
      'name_ar': original.nameAr,
      'created_at': DateTime.now().toIso8601String(),
    });
    for (var i = 0; i < original.items.length; i++) {
      final item = original.items[i];
      await database.insert('routine_exercises', {
        'routine_id': newId,
        'exercise_id': item.exerciseId,
        'order_index': i,
        'target_sets': item.targetSets,
        'target_reps': item.targetReps,
        'superset_group': item.supersetGroup,
      });
    }
    return newId;
  }

  /// Done sets per muscle group over the last 7 days (finished workouts).
  Future<Map<String, int>> weeklyMuscleSets() async {
    final database = await DatabaseHelper.instance.db;
    final cutoff = dateKey(DateTime.now().subtract(const Duration(days: 6)));
    final rows = await database.rawQuery(
      'SELECT e.muscle_group AS grp, COUNT(*) AS c '
      'FROM workout_sets ws '
      'JOIN workouts w ON w.id = ws.workout_id '
      'JOIN exercises e ON e.id = ws.exercise_id '
      "WHERE w.finished_at IS NOT NULL AND ws.done = 1 AND w.date >= ? "
      'GROUP BY e.muscle_group',
      [cutoff],
    );
    return {
      for (final r in rows) r['grp'] as String: (r['c'] as num?)?.toInt() ?? 0,
    };
  }

  /// Distinct dates with a finished workout on or after [fromDate].
  Future<Set<String>> workoutDatesSince(String fromDate) async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT DISTINCT date FROM workouts '
      'WHERE finished_at IS NOT NULL AND date >= ?',
      [fromDate],
    );
    return rows.map((r) => r['date'] as String).toSet();
  }

  /// Distinct dates (yyyy-MM-dd) with a finished workout in one month.
  Future<Set<String>> workoutDatesInMonth(int year, int month) async {
    final database = await DatabaseHelper.instance.db;
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';
    final rows = await database.rawQuery(
      'SELECT DISTINCT date FROM workouts '
      "WHERE finished_at IS NOT NULL AND date LIKE ?",
      ['$prefix-%'],
    );
    return rows.map((r) => r['date'] as String).toSet();
  }

  /// How many training weeks in a row, counting back from the current week.
  /// A week counts when it has at least one finished workout.
  Future<int> consecutiveTrainingWeeks() async {
    final database = await DatabaseHelper.instance.db;
    final rows = await database.rawQuery(
      'SELECT DISTINCT date FROM workouts WHERE finished_at IS NOT NULL',
    );
    final weekStarts = <String>{};
    for (final r in rows) {
      final date = DateTime.tryParse(r['date'] as String? ?? '');
      if (date == null) continue;
      final monday = dayOnly(date)
          .subtract(Duration(days: date.weekday - DateTime.monday));
      weekStarts.add(dateKey(monday));
    }
    var cursor = dayOnly(DateTime.now())
        .subtract(Duration(days: DateTime.now().weekday - DateTime.monday));
    // The current week may not have a workout yet; start from it anyway so a
    // fresh week does not reset the streak before it is over.
    var count = 0;
    var first = true;
    while (true) {
      if (weekStarts.contains(dateKey(cursor))) {
        count++;
      } else if (first) {
        // No workout yet this week: look at last week instead.
      } else {
        break;
      }
      first = false;
      cursor = cursor.subtract(const Duration(days: 7));
    }
    return count;
  }
}
