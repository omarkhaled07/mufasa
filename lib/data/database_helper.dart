import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'arnold_program.dart';
import 'home_program.dart';
import 'routine_seed.dart';
import 'seed_data.dart';

/// Local-only SQLite database. No accounts, no server.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const int _version = 10;

  static Database? _db;

  Future<Database> get db async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'sahha.db'),
      version: _version,
      onConfigure: (database) async {
        await database.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE meal_entries(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            name TEXT NOT NULL,
            calories REAL NOT NULL DEFAULT 0,
            protein REAL NOT NULL DEFAULT 0,
            carbs REAL NOT NULL DEFAULT 0,
            fat REAL NOT NULL DEFAULT 0,
            photo_path TEXT,
            source TEXT NOT NULL DEFAULT 'manual',
            created_at TEXT NOT NULL
          )
        ''');
        await database.execute(
          'CREATE INDEX idx_meal_date ON meal_entries(date)',
        );
        await database.execute('''
          CREATE TABLE exercises(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name_en TEXT NOT NULL,
            name_ar TEXT NOT NULL,
            muscle_group TEXT NOT NULL,
            equipment TEXT NOT NULL DEFAULT '',
            is_custom INTEGER NOT NULL DEFAULT 0,
            seed_key TEXT,
            photo_path TEXT,
            secondary TEXT NOT NULL DEFAULT '',
            notes TEXT NOT NULL DEFAULT ''
          )
        ''');
        await database.execute('''
          CREATE TABLE routines(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            name_ar TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE routine_exercises(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            routine_id INTEGER NOT NULL REFERENCES routines(id) ON DELETE CASCADE,
            exercise_id INTEGER NOT NULL REFERENCES exercises(id),
            order_index INTEGER NOT NULL,
            target_sets INTEGER NOT NULL DEFAULT 3,
            target_reps INTEGER NOT NULL DEFAULT 10,
            superset_group INTEGER
          )
        ''');
        await database.execute('''
          CREATE TABLE workouts(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            name TEXT NOT NULL,
            routine_id INTEGER,
            started_at TEXT NOT NULL,
            finished_at TEXT,
            notes TEXT
          )
        ''');
        await database.execute('''
          CREATE TABLE workout_sets(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            workout_id INTEGER NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
            exercise_id INTEGER NOT NULL REFERENCES exercises(id),
            set_index INTEGER NOT NULL,
            reps INTEGER NOT NULL DEFAULT 0,
            weight_kg REAL NOT NULL DEFAULT 0,
            rpe REAL,
            done INTEGER NOT NULL DEFAULT 0
          )
        ''');
        await database.execute(
          'CREATE INDEX idx_sets_workout ON workout_sets(workout_id)',
        );
        await database.execute(
          'CREATE INDEX idx_sets_exercise ON workout_sets(exercise_id)',
        );
        await database.execute('''
          CREATE TABLE body_weights(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL UNIQUE,
            kg REAL NOT NULL
          )
        ''');
        await database.execute('''
          CREATE TABLE IF NOT EXISTS progress_photos(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            path TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT ''
          )
        ''');
        await database.execute('''
          CREATE TABLE IF NOT EXISTS measurements(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            waist REAL,
            chest REAL,
            arm REAL,
            thigh REAL
          )
        ''');
        await database.execute('''
            CREATE TABLE IF NOT EXISTS foods(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              key TEXT NOT NULL UNIQUE,
              name TEXT NOT NULL,
              calories REAL NOT NULL,
              protein REAL NOT NULL,
              carbs REAL NOT NULL,
              fat REAL NOT NULL,
              unit TEXT NOT NULL DEFAULT 'g',
              grams_per_unit REAL,
              source TEXT NOT NULL DEFAULT 'ai',
              is_saved INTEGER NOT NULL DEFAULT 0,
              use_count INTEGER NOT NULL DEFAULT 0,
              last_used TEXT NOT NULL
            )
        ''');
        await database.execute('''
            CREATE TABLE IF NOT EXISTS food_prefs(
              name_key TEXT PRIMARY KEY,
              unit TEXT NOT NULL
            )
        ''');
        await database.execute('''
            CREATE TABLE IF NOT EXISTS expenditure_log(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL UNIQUE,
              expenditure REAL NOT NULL,
              avg_intake REAL NOT NULL,
              trend_kg_week REAL NOT NULL,
              target_training REAL NOT NULL,
              target_rest REAL NOT NULL,
              confidence TEXT NOT NULL DEFAULT 'low',
              logged_days INTEGER NOT NULL DEFAULT 0,
              weight_span_days INTEGER NOT NULL DEFAULT 0
            )
        ''');
        await _createShiftTables(database);
        await _seedExercises(database);
        await _seedRoutines(database);
        await _markHomeExercises(database);
        await _seedHomeRoutines(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 10) {
          await _seedExercises(database);
          await _markHomeExercises(database);
          await _seedHomeRoutines(database);
        }
        if (oldVersion < 9) {
          await _createShiftTables(database);
        }
        if (oldVersion < 8) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS progress_photos(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL,
              path TEXT NOT NULL,
              note TEXT NOT NULL DEFAULT ''
            )
          ''');
          await database.execute('''
            CREATE TABLE IF NOT EXISTS measurements(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL,
              waist REAL,
              chest REAL,
              arm REAL,
              thigh REAL
            )
          ''');
        }
        if (oldVersion < 7) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS expenditure_log(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL UNIQUE,
              expenditure REAL NOT NULL,
              avg_intake REAL NOT NULL,
              trend_kg_week REAL NOT NULL,
              target_training REAL NOT NULL,
              target_rest REAL NOT NULL,
              confidence TEXT NOT NULL DEFAULT 'low',
              logged_days INTEGER NOT NULL DEFAULT 0,
              weight_span_days INTEGER NOT NULL DEFAULT 0
            )
          ''');
        }
        if (oldVersion < 6) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS food_prefs(
              name_key TEXT PRIMARY KEY,
              unit TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 5) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS foods(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              key TEXT NOT NULL UNIQUE,
              name TEXT NOT NULL,
              calories REAL NOT NULL,
              protein REAL NOT NULL,
              carbs REAL NOT NULL,
              fat REAL NOT NULL,
              unit TEXT NOT NULL DEFAULT 'g',
              grams_per_unit REAL,
              source TEXT NOT NULL DEFAULT 'ai',
              is_saved INTEGER NOT NULL DEFAULT 0,
              use_count INTEGER NOT NULL DEFAULT 0,
              last_used TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 4) {
          final cols = (await database.rawQuery('PRAGMA table_info(exercises)'))
              .map((c) => c['name'])
              .toSet();
          Future<void> add(String name, String ddl) async {
            if (!cols.contains(name)) {
              await database.execute('ALTER TABLE exercises ADD COLUMN $ddl');
            }
          }

          await add('seed_key', 'seed_key TEXT');
          await add('photo_path', 'photo_path TEXT');
          await add('secondary', "secondary TEXT NOT NULL DEFAULT ''");
          await add('notes', "notes TEXT NOT NULL DEFAULT ''");
          // Built-in exercises remember their original name from now on.
          await database.execute(
            'UPDATE exercises SET seed_key = name_en WHERE is_custom = 0 AND seed_key IS NULL',
          );
        }
        if (oldVersion < 2) {
          final routineColumns = await database.rawQuery(
            'PRAGMA table_info(routines)',
          );
          if (!routineColumns.any((c) => c['name'] == 'name_ar')) {
            await database.execute(
              "ALTER TABLE routines ADD COLUMN name_ar TEXT NOT NULL DEFAULT ''",
            );
          }
          final columns = await database.rawQuery(
            'PRAGMA table_info(exercises)',
          );
          final hasEquipment = columns.any((c) => c['name'] == 'equipment');
          if (!hasEquipment) {
            await database.execute(
              "ALTER TABLE exercises ADD COLUMN equipment TEXT NOT NULL DEFAULT ''",
            );
          }
          await _seedExercises(database);
          await _seedRoutines(database);
        }
        if (oldVersion < 3) {
          final reColumns = await database.rawQuery(
            'PRAGMA table_info(routine_exercises)',
          );
          if (!reColumns.any((c) => c['name'] == 'superset_group')) {
            await database.execute(
              'ALTER TABLE routine_exercises ADD COLUMN superset_group INTEGER',
            );
          }
          await database.execute('''
            CREATE TABLE IF NOT EXISTS body_weights(
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              date TEXT NOT NULL UNIQUE,
              kg REAL NOT NULL
            )
          ''');
          await _seedExercises(database);
          await _upgradeArnoldRoutines(database);
        }
        if (oldVersion < 6) {
          final cols = (await database.rawQuery('PRAGMA table_info(foods)'))
              .map((c) => c['name'])
              .toSet();
          if (!cols.contains('unit')) {
            await database.execute(
              "ALTER TABLE foods ADD COLUMN unit TEXT NOT NULL DEFAULT 'g'",
            );
          }
          if (!cols.contains('grams_per_unit')) {
            await database.execute(
              'ALTER TABLE foods ADD COLUMN grams_per_unit REAL',
            );
          }
          // Earlier cache rows were per 100 g: key them as food + unit.
          await database.execute(
            "UPDATE foods SET key = key || '|g' WHERE key NOT LIKE '%|%'",
          );
        }
      },
    );
  }

  /// Inserts the built-in exercise library plus the exercises used by the
  /// preloaded routines. Existing names are skipped, so this is safe to run
  /// again on upgrade.
  /// Shift mode: one shift per date, and the meal he swapped in per slot.
  Future<void> _createShiftTables(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS day_shifts(
        date TEXT PRIMARY KEY,
        shift TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await database.execute('''
      CREATE TABLE IF NOT EXISTS plan_choices(
        date TEXT NOT NULL,
        slot TEXT NOT NULL,
        option_id TEXT NOT NULL,
        PRIMARY KEY(date, slot)
      )
    ''');
  }

  Future<void> _seedExercises(Database database) async {
    final existing = await database.query(
      'exercises',
      columns: ['name_en', 'seed_key'],
    );
    final names = {
      for (final r in existing) ...[
        r['name_en'] as String,
        if (r['seed_key'] != null) r['seed_key'] as String,
      ],
    };
    final batch = database.batch();
    for (final e in [
      ...SeedData.defaultExercises,
      ...ArnoldProgram.extraExercises,
      ...HomeProgram.exercises,
    ]) {
      if (names.contains(e.nameEn)) continue;
      batch.insert(
        'exercises',
        e.toMap()
          ..remove('id')
          ..['seed_key'] = e.nameEn,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Marks the bodyweight movements that were stored without an equipment
  /// value, so home mode and the library filter can find them.
  Future<void> _markHomeExercises(Database database) async {
    final names = HomeProgram.existingHomeNames;
    if (names.isEmpty) return;
    final placeholders = List.filled(names.length, '?').join(',');
    await database.rawUpdate(
      "UPDATE exercises SET equipment = 'bodyweight' "
      "WHERE name_en IN ($placeholders) AND (equipment IS NULL OR equipment = '')",
      names,
    );
  }

  /// Adds the home sessions as ordinary routines, once each, by name. A
  /// routine he already has under the same name is left alone.
  Future<void> _seedHomeRoutines(Database database) async {
    final rows = await database.query('exercises', columns: ['id', 'name_en']);
    final idByName = {
      for (final r in rows) r['name_en'] as String: r['id'] as int,
    };
    final existing = await database.query('routines', columns: ['name']);
    final taken = {for (final r in existing) r['name'] as String};
    final now = DateTime.now().toIso8601String();
    for (final routine in HomeProgram.sessions) {
      if (taken.contains(routine.nameEn)) continue;
      final routineId = await database.insert('routines', {
        'name': routine.nameEn,
        'name_ar': routine.nameAr,
        'created_at': now,
      });
      final seed = routineItemRows(routine, idByName);
      for (final row in seed.rows) {
        await database.insert('routine_exercises', {
          'routine_id': routineId,
          ...row,
        });
      }
      // A routine that lost a movement is worse than none: drop it rather than
      // leave an empty shell he would open and find nothing in.
      if (!seed.isComplete) {
        await database.delete(
          'routine_exercises',
          where: 'routine_id = ?',
          whereArgs: [routineId],
        );
        await database.delete(
          'routines',
          where: 'id = ?',
          whereArgs: [routineId],
        );
        taken.remove(routine.nameEn);
      }
    }
  }

  /// Preloads Omar's Arnold split the first time only.
  Future<void> _seedRoutines(Database database) async {
    final count =
        Sqflite.firstIntValue(
          await database.rawQuery('SELECT COUNT(*) FROM routines'),
        ) ??
        0;
    if (count > 0) return;

    final rows = await database.query('exercises', columns: ['id', 'name_en']);
    final idByName = {
      for (final r in rows) r['name_en'] as String: r['id'] as int,
    };
    final now = DateTime.now().toIso8601String();
    for (var i = 0; i < ArnoldProgram.routines.length; i++) {
      final routine = ArnoldProgram.routines[i];
      final routineId = await database.insert('routines', {
        'name': routine.nameEn,
        'name_ar': routine.nameAr,
        'created_at': now,
      });
      var order = 0;
      for (final item in routine.items) {
        final exerciseId = idByName[item.exerciseEn];
        if (exerciseId == null) continue;
        await database.insert('routine_exercises', {
          'routine_id': routineId,
          'exercise_id': exerciseId,
          'order_index': order++,
          'target_sets': item.sets,
          'target_reps': item.reps,
          'superset_group': item.supersetGroup,
        });
      }
    }
  }

  /// Adds the 0.4.0 warmup blocks and the Day-5 superset to Arnold routines
  /// that were seeded by 0.3.0. Routines the user already edited (item count
  /// changed) are left alone, and the whole step is idempotent.
  Future<void> _upgradeArnoldRoutines(Database database) async {
    final rows = await database.query('exercises', columns: ['id', 'name_en']);
    final idByName = {
      for (final r in rows) r['name_en'] as String: r['id'] as int,
    };
    final warmupIds = ArnoldProgram.warmupNames
        .map((n) => idByName[n])
        .whereType<int>()
        .toSet();
    for (final seed in ArnoldProgram.routines) {
      final routineRows = await database.query(
        'routines',
        where: 'name = ?',
        whereArgs: [seed.nameEn],
      );
      if (routineRows.isEmpty) continue;
      final routineId = routineRows.first['id'] as int;
      final items = await database.query(
        'routine_exercises',
        where: 'routine_id = ?',
        whereArgs: [routineId],
        orderBy: 'order_index ASC',
      );
      if (items.isEmpty) continue;
      final hasWarmup = items.any((m) => warmupIds.contains(m['exercise_id']));
      final seedWithoutWarmups = seed.items
          .where((i) => !ArnoldProgram.warmupNames.contains(i.exerciseEn))
          .length;
      if (!hasWarmup && items.length == seedWithoutWarmups) {
        final warmups = seed.items
            .where((i) => ArnoldProgram.warmupNames.contains(i.exerciseEn))
            .toList();
        await database.rawUpdate(
          'UPDATE routine_exercises SET order_index = order_index + ? '
          'WHERE routine_id = ?',
          [warmups.length, routineId],
        );
        var order = 0;
        for (final w in warmups) {
          final exerciseId = idByName[w.exerciseEn];
          if (exerciseId == null) continue;
          await database.insert('routine_exercises', {
            'routine_id': routineId,
            'exercise_id': exerciseId,
            'order_index': order++,
            'target_sets': w.sets,
            'target_reps': w.reps,
            'superset_group': null,
          });
        }
      }
      // Day-5 superset: link the two partners when nothing is linked yet.
      if (seed.nameEn.startsWith('Arnold Day 5')) {
        final partnerIds = ArnoldProgram.day5Superset
            .map((n) => idByName[n])
            .whereType<int>()
            .toList();
        if (partnerIds.length == 2) {
          await database.rawUpdate(
            'UPDATE routine_exercises SET superset_group = 1 '
            'WHERE routine_id = ? AND superset_group IS NULL '
            'AND exercise_id IN (?, ?)',
            [routineId, partnerIds[0], partnerIds[1]],
          );
        }
      }
    }
  }
}
