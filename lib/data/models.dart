/// Plain data models matching the SQLite schema.
library;

class MealEntry {
  final int? id;
  final String date; // yyyy-MM-dd
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String? photoPath;
  final String source; // manual | camera | dish
  final String createdAt;

  const MealEntry({
    this.id,
    required this.date,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.photoPath,
    this.source = 'manual',
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'date': date,
        'name': name,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'photo_path': photoPath,
        'source': source,
        'created_at': createdAt,
      };

  factory MealEntry.fromMap(Map<String, Object?> m) => MealEntry(
        id: m['id'] as int?,
        date: m['date'] as String,
        name: m['name'] as String,
        calories: (m['calories'] as num).toDouble(),
        protein: (m['protein'] as num).toDouble(),
        carbs: (m['carbs'] as num).toDouble(),
        fat: (m['fat'] as num).toDouble(),
        photoPath: m['photo_path'] as String?,
        source: (m['source'] as String?) ?? 'manual',
        createdAt: m['created_at'] as String,
      );
}

/// A known dish (Egyptian table), values per serving.
class Dish {
  final String nameAr;
  final String nameEn;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final String servingAr;
  final String servingEn;

  const Dish({
    required this.nameAr,
    required this.nameEn,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.servingAr,
    required this.servingEn,
  });
}

/// Result of the vision model for one meal photo.
class MealEstimate {
  final String name;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final List<String> items;

  /// Gram equivalent of one unit, when the lookup reported it.
  final double? gramsPerUnit;

  const MealEstimate({
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.items = const [],
    this.gramsPerUnit,
  });

  factory MealEstimate.fromJson(Map<String, dynamic> j) => MealEstimate(
        name: (j['name'] as String?) ?? '',
        calories: (j['calories'] as num?)?.toDouble() ?? 0,
        protein: (j['protein'] as num?)?.toDouble() ?? 0,
        carbs: (j['carbs'] as num?)?.toDouble() ?? 0,
        fat: (j['fat'] as num?)?.toDouble() ?? 0,
        gramsPerUnit: (j['grams_per_unit'] as num?)?.toDouble(),
        items:
            ((j['items'] as List<dynamic>?) ?? const []).map((e) => '$e').toList(),
      );
}

class Exercise {
  final int? id;
  final String nameEn;
  final String nameAr;
  final String muscleGroup; // Arabic key from S.muscleKeys
  final String equipment; // barbell | dumbbell | machine | cable | bodyweight | other
  final bool isCustom;

  /// Original English name of a built-in exercise. It stays fixed when the
  /// user renames the exercise, so the bundled guide and the seeding never
  /// lose track of it.
  final String? seedKey;

  /// Own photo (a file in the app's private storage). Null = bundled photo.
  final String? photoPath;

  /// Extra muscles worked, as Arabic muscle-group keys. Empty = bundled list.
  final List<String> secondary;

  /// Own how-to steps / notes, one step per line. Empty = bundled steps.
  final String notes;

  const Exercise({
    this.id,
    required this.nameEn,
    required this.nameAr,
    required this.muscleGroup,
    this.equipment = '',
    this.isCustom = false,
    this.seedKey,
    this.photoPath,
    this.secondary = const [],
    this.notes = '',
  });

  /// Key of the bundled guide for this exercise, if it can have one.
  String? get guideKey => seedKey ?? (isCustom ? null : nameEn);

  bool get hasGuideOverride =>
      photoPath != null || secondary.isNotEmpty || notes.trim().isNotEmpty;

  Exercise copyWith({
    String? nameEn,
    String? nameAr,
    String? muscleGroup,
    String? equipment,
    String? photoPath,
    bool clearPhoto = false,
    List<String>? secondary,
    String? notes,
  }) =>
      Exercise(
        id: id,
        nameEn: nameEn ?? this.nameEn,
        nameAr: nameAr ?? this.nameAr,
        muscleGroup: muscleGroup ?? this.muscleGroup,
        equipment: equipment ?? this.equipment,
        isCustom: isCustom,
        seedKey: seedKey,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        secondary: secondary ?? this.secondary,
        notes: notes ?? this.notes,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name_en': nameEn,
        'name_ar': nameAr,
        'muscle_group': muscleGroup,
        'equipment': equipment,
        'is_custom': isCustom ? 1 : 0,
        'seed_key': seedKey,
        'photo_path': photoPath,
        'secondary': secondary.join(','),
        'notes': notes,
      };

  factory Exercise.fromMap(Map<String, Object?> m) {
    final sec = (m['secondary'] as String?) ?? '';
    return Exercise(
      // Joined rows (sets, routine items) carry their own `id`; the exercise
      // id is then in `exercise_id`.
      id: (m['exercise_id'] ?? m['id']) as int?,
      nameEn: m['name_en'] as String,
      nameAr: m['name_ar'] as String,
      muscleGroup: m['muscle_group'] as String,
      equipment: (m['equipment'] as String?) ?? '',
      isCustom: (m['is_custom'] as int) == 1,
      seedKey: m['seed_key'] as String?,
      photoPath: m['photo_path'] as String?,
      secondary: sec.isEmpty ? const [] : sec.split(','),
      notes: (m['notes'] as String?) ?? '',
    );
  }
}

/// One finished session of a single exercise, used by the history screen.
class ExerciseSession {
  const ExerciseSession({
    required this.workoutId,
    required this.date,
    required this.startedAt,
    required this.sets,
  });

  final int workoutId;
  final String date;
  final String startedAt;
  final List<WorkoutSet> sets;

  double get volume =>
      sets.fold(0, (sum, s) => sum + (s.done ? s.weightKg * s.reps : 0));
}

class Routine {
  final int? id;
  final String name;
  final String nameAr;
  final String createdAt;
  final List<RoutineExercise> items;

  const Routine({
    this.id,
    required this.name,
    this.nameAr = '',
    required this.createdAt,
    this.items = const [],
  });

  Map<String, Object?> toMap() =>
      {'id': id, 'name': name, 'name_ar': nameAr, 'created_at': createdAt};

  factory Routine.fromMap(Map<String, Object?> m) => Routine(
        id: m['id'] as int?,
        name: m['name'] as String,
        nameAr: (m['name_ar'] as String?) ?? '',
        createdAt: m['created_at'] as String,
      );
}

class RoutineExercise {
  final int? id;
  final int routineId;
  final int exerciseId;
  final int orderIndex;
  final int targetSets;
  final int targetReps;

  /// Non-null when this exercise is part of a superset; items sharing the
  /// same group number are performed back to back.
  final int? supersetGroup;
  final Exercise? exercise; // joined

  const RoutineExercise({
    this.id,
    required this.routineId,
    required this.exerciseId,
    required this.orderIndex,
    this.targetSets = 3,
    this.targetReps = 10,
    this.supersetGroup,
    this.exercise,
  });

  RoutineExercise copyWith({int? supersetGroup, bool clearSuperset = false}) =>
      RoutineExercise(
        id: id,
        routineId: routineId,
        exerciseId: exerciseId,
        orderIndex: orderIndex,
        targetSets: targetSets,
        targetReps: targetReps,
        supersetGroup: clearSuperset ? null : (supersetGroup ?? this.supersetGroup),
        exercise: exercise,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'routine_id': routineId,
        'exercise_id': exerciseId,
        'order_index': orderIndex,
        'target_sets': targetSets,
        'target_reps': targetReps,
        'superset_group': supersetGroup,
      };

  factory RoutineExercise.fromMap(Map<String, Object?> m, {Exercise? exercise}) =>
      RoutineExercise(
        id: m['id'] as int?,
        routineId: m['routine_id'] as int,
        exerciseId: m['exercise_id'] as int,
        orderIndex: m['order_index'] as int,
        targetSets: m['target_sets'] as int,
        targetReps: m['target_reps'] as int,
        supersetGroup: m['superset_group'] as int?,
        exercise: exercise,
      );
}

class Workout {
  final int? id;
  final String date; // yyyy-MM-dd
  final String name;
  final int? routineId;
  final String startedAt;
  final String? finishedAt;
  final String? notes;

  const Workout({
    this.id,
    required this.date,
    required this.name,
    this.routineId,
    required this.startedAt,
    this.finishedAt,
    this.notes,
  });

  bool get isFinished => finishedAt != null;

  Workout copyWith({String? date, String? name, String? notes}) => Workout(
        id: id,
        date: date ?? this.date,
        name: name ?? this.name,
        routineId: routineId,
        startedAt: startedAt,
        finishedAt: finishedAt,
        notes: notes ?? this.notes,
      );

  Duration get duration {
    final end = DateTime.tryParse(finishedAt ?? '');
    final start = DateTime.tryParse(startedAt);
    if (end == null || start == null) return Duration.zero;
    return end.difference(start);
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'date': date,
        'name': name,
        'routine_id': routineId,
        'started_at': startedAt,
        'finished_at': finishedAt,
        'notes': notes,
      };

  factory Workout.fromMap(Map<String, Object?> m) => Workout(
        id: m['id'] as int?,
        date: m['date'] as String,
        name: m['name'] as String,
        routineId: m['routine_id'] as int?,
        startedAt: m['started_at'] as String,
        finishedAt: m['finished_at'] as String?,
        notes: m['notes'] as String?,
      );
}

class WorkoutSet {
  final int? id;
  final int workoutId;
  final int exerciseId;
  final int setIndex;
  final int reps;
  final double weightKg;
  final double? rpe;
  final bool done;
  final Exercise? exercise; // joined

  const WorkoutSet({
    this.id,
    required this.workoutId,
    required this.exerciseId,
    required this.setIndex,
    this.reps = 0,
    this.weightKg = 0,
    this.rpe,
    this.done = false,
    this.exercise,
  });

  WorkoutSet copyWith({int? reps, double? weightKg, bool? done}) => WorkoutSet(
        id: id,
        workoutId: workoutId,
        exerciseId: exerciseId,
        setIndex: setIndex,
        reps: reps ?? this.reps,
        weightKg: weightKg ?? this.weightKg,
        rpe: rpe,
        done: done ?? this.done,
        exercise: exercise,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'workout_id': workoutId,
        'exercise_id': exerciseId,
        'set_index': setIndex,
        'reps': reps,
        'weight_kg': weightKg,
        'rpe': rpe,
        'done': done ? 1 : 0,
      };

  factory WorkoutSet.fromMap(Map<String, Object?> m, {Exercise? exercise}) =>
      WorkoutSet(
        id: m['id'] as int?,
        workoutId: m['workout_id'] as int,
        exerciseId: m['exercise_id'] as int,
        setIndex: m['set_index'] as int,
        reps: m['reps'] as int,
        weightKg: (m['weight_kg'] as num).toDouble(),
        rpe: (m['rpe'] as num?)?.toDouble(),
        done: (m['done'] as int) == 1,
        exercise: exercise,
      );
}

/// One day of calorie totals for charts.
class DayCalories {
  final String date;
  final double calories;
  const DayCalories(this.date, this.calories);
}

/// A logged body-weight entry, one per day.
class WeightEntry {
  final int? id;
  final String date; // yyyy-MM-dd
  final double kg;

  const WeightEntry({this.id, required this.date, required this.kg});

  Map<String, Object?> toMap() => {'id': id, 'date': date, 'kg': kg};

  factory WeightEntry.fromMap(Map<String, Object?> m) => WeightEntry(
        id: m['id'] as int?,
        date: m['date'] as String,
        kg: (m['kg'] as num).toDouble(),
      );
}

/// One weekly adaptive-calorie result, kept so the app can show how the
/// estimate moved over time.
class ExpenditurePoint {
  final int? id;
  final String date; // yyyy-MM-dd of the update
  final double expenditure;
  final double avgIntake;
  final double trendKgWeek;
  final double targetTraining;
  final double targetRest;
  final String confidence;
  final int loggedDays;
  final int weightSpanDays;

  const ExpenditurePoint({
    this.id,
    required this.date,
    required this.expenditure,
    required this.avgIntake,
    required this.trendKgWeek,
    required this.targetTraining,
    required this.targetRest,
    this.confidence = 'low',
    this.loggedDays = 0,
    this.weightSpanDays = 0,
  });

  Map<String, Object?> toMap() => {
        'id': id,
        'date': date,
        'expenditure': expenditure,
        'avg_intake': avgIntake,
        'trend_kg_week': trendKgWeek,
        'target_training': targetTraining,
        'target_rest': targetRest,
        'confidence': confidence,
        'logged_days': loggedDays,
        'weight_span_days': weightSpanDays,
      };

  factory ExpenditurePoint.fromMap(Map<String, Object?> m) => ExpenditurePoint(
        id: m['id'] as int?,
        date: m['date'] as String,
        expenditure: (m['expenditure'] as num).toDouble(),
        avgIntake: (m['avg_intake'] as num).toDouble(),
        trendKgWeek: (m['trend_kg_week'] as num).toDouble(),
        targetTraining: (m['target_training'] as num).toDouble(),
        targetRest: (m['target_rest'] as num).toDouble(),
        confidence: (m['confidence'] as String?) ?? 'low',
        loggedDays: (m['logged_days'] as int?) ?? 0,
        weightSpanDays: (m['weight_span_days'] as int?) ?? 0,
      );
}


/// The set with the same number from a previous session of the same exercise,
/// or null when that session had no such set. Used to open a new set already
/// filled with the numbers the user is about to repeat, so he confirms instead
/// of typing them again.
WorkoutSet? previousSetAt(List<WorkoutSet>? previous, int index) {
  if (previous == null || index < 0 || index >= previous.length) return null;
  return previous[index];
}
