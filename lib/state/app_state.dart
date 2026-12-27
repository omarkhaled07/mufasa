import 'package:flutter/foundation.dart';

import '../data/adaptive_calories.dart';
import '../data/adaptive_repository.dart';
import '../data/checkin.dart';
import '../data/date_utils.dart';
import '../data/exercise_trend.dart';
import '../data/food_cache.dart';
import '../data/food_repository.dart';
import '../data/gym_repository.dart';
import '../data/models.dart';
import '../data/meal_plan.dart';
import '../data/plan_foods.dart';
import '../data/progression.dart';
import '../data/progress_repository.dart';
import '../data/settings_repository.dart';
import '../data/shift.dart';
import '../data/shift_repository.dart';
import '../data/week_review.dart';
import '../data/weight_repository.dart';

class SettingsState extends ChangeNotifier {
  SettingsState(this._repo);

  final SettingsRepository _repo;
  AppSettings settings = AppSettings.defaults;
  bool ready = false;

  Future<void> load() async {
    settings = await _repo.load();
    ready = true;
    notifyListeners();
  }

  Future<void> save(AppSettings next) async {
    settings = next;
    await _repo.save(next);
    notifyListeners();
  }

  /// Stores the note generated for this week, so it is only asked for once.
  Future<void> saveCoachNote(String note) async {
    await save(settings.copyWith(
      coachNote: note,
      coachNoteWeek: mondayKey(DateTime.now()),
    ));
  }

  /// Records this week's check-in answer and moves both calorie goals for the
  /// week that follows. Called only from the check-in card, never on its own.
  Future<void> applyCheckIn(String answer) async {
    final delta = checkInAdjustment(answer);
    await save(
      settings.copyWith(
        calorieGoal: (settings.calorieGoal + delta).clamp(1200, 6000),
        restCalorieGoal: (settings.restCalorieGoal + delta).clamp(1200, 6000),
        checkInWeek: mondayKey(DateTime.now()),
      ),
    );
  }

  /// Switches the UI language ('en' or 'ar') and remembers the choice.
  Future<void> setLanguage(String language) async {
    if (settings.language == language) return;
    await save(settings.copyWith(language: language));
  }
}

class FoodState extends ChangeNotifier {
  FoodState(this._repo);

  final FoodRepository _repo;

  DateTime day = dayOnly(DateTime.now());
  List<MealEntry> meals = [];
  List<DayCalories> last7 = [];
  List<DayCalories> last14 = [];
  bool loading = true;

  double get calories => meals.fold(0, (sum, m) => sum + m.calories);
  double get protein => meals.fold(0, (sum, m) => sum + m.protein);
  double get carbs => meals.fold(0, (sum, m) => sum + m.carbs);
  double get fat => meals.fold(0, (sum, m) => sum + m.fat);

  /// Most-logged foods, shown on the food screen itself.
  List<FoodPer> frequent = [];

  /// Dates with at least one logged meal, for the streak calendar.
  Set<String> mealDays = {};

  /// Last seven days of totals, for the weekly review card.
  List<DayTotals> weekTotals = [];

  final FoodCache _cache = FoodCache();

  bool get isToday => dateKey(day) == dateKey(DateTime.now());

  Future<void> load() async {
    meals = await _repo.mealsForDate(dateKey(day));
    last7 = await _repo.caloriesForLastDays(7);
    last14 = await _repo.caloriesForLastDays(14);
    frequent = await _cache.frequent();
    mealDays = await _repo.mealDaysSince(
      dateKey(DateTime.now().subtract(const Duration(days: 180))),
    );
    weekTotals = await _repo.totalsForLastDays(7);
    loading = false;
    notifyListeners();
  }

  Future<void> setDay(DateTime next) async {
    day = dayOnly(next);
    loading = true;
    notifyListeners();
    await load();
  }

  Future<void> shiftDay(int days) => setDay(day.add(Duration(days: days)));

  Future<void> add(MealEntry meal) async {
    await _repo.addMeal(meal);
    await load();
  }

  Future<void> remove(int id) async {
    await _repo.deleteMeal(id);
    await load();
  }

  /// Copies [meal] into the day being viewed, one tap from any meal row.
  /// Returns the new entry's id so the caller can offer an undo.
  Future<int> repeat(MealEntry meal) async {
    final id = await _repo.addMeal(
      MealEntry(
        date: dateKey(day),
        name: meal.name,
        calories: meal.calories,
        protein: meal.protein,
        carbs: meal.carbs,
        fat: meal.fat,
        photoPath: meal.photoPath,
        source: meal.source,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    await load();
    return id;
  }
}

class GymState extends ChangeNotifier {
  GymState(this._repo);

  final GymRepository _repo;

  List<Exercise> exercises = [];
  List<Routine> routines = [];
  List<Workout> history = [];
  List<double> weeklyVolume = List<double>.filled(8, 0);
  Workout? active;
  List<WorkoutSet> activeSets = [];
  bool loading = true;

  Set<String> workoutDates = {};
  Map<String, int> muscleSets = {};
  int weekStreak = 0;

  bool get hasActiveWorkout => active != null;

  /// Superset group of an exercise in the active workout (from its routine).
  int? supersetGroupFor(int exerciseId) {
    final routineId = active?.routineId;
    if (routineId == null) return null;
    for (final r in routines) {
      if (r.id != routineId) continue;
      for (final item in r.items) {
        if (item.exerciseId == exerciseId) return item.supersetGroup;
      }
    }
    return null;
  }

  /// Starts a new workout pre-filled with the last finished one.
  Future<void> repeatLastWorkout() async {
    final last = await _repo.lastFinishedWorkout();
    if (last?.id == null) return;
    final sets = await _repo.setsForWorkout(last!.id!);
    final id = await _repo.startWorkout(
      name: last.name,
      routineId: last.routineId,
    );
    for (final set in sets) {
      await _repo.addSet(
        WorkoutSet(
          workoutId: id,
          exerciseId: set.exerciseId,
          setIndex: set.setIndex,
          reps: set.reps,
          weightKg: set.weightKg,
        ),
      );
    }
    await load();
  }

  /// Exercise ids in the order they were first added to the active workout.
  List<int> get activeExerciseIds {
    final ids = <int>[];
    for (final set in activeSets) {
      if (!ids.contains(set.exerciseId)) ids.add(set.exerciseId);
    }
    return ids;
  }

  Exercise? exerciseFor(int id) {
    for (final e in exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  List<WorkoutSet> setsFor(int exerciseId) =>
      activeSets.where((s) => s.exerciseId == exerciseId).toList();

  Future<void> load() async {
    exercises = await _repo.allExercises();
    routines = await _repo.routines();
    history = await _repo.finishedWorkouts(limit: 40);
    weeklyVolume = await _repo.weeklyVolume(8);
    workoutDates = await _repo.workoutDatesSince(
      dateKey(DateTime.now().subtract(const Duration(days: 60))),
    );
    muscleSets = await _repo.weeklyMuscleSets();
    weekStreak = await _repo.consecutiveTrainingWeeks();
    active = await _repo.activeWorkout();
    activeSets = active?.id == null
        ? <WorkoutSet>[]
        : await _repo.setsForWorkout(active!.id!);
    loading = false;
    notifyListeners();
    if (active != null) await loadPreviousSets();
  }

  Future<void> searchExercises(String query) async {
    exercises = await _repo.allExercises(query: query);
    notifyListeners();
  }

  Future<void> addExercise(Exercise exercise) async {
    await _repo.addExercise(exercise);
    await load();
  }

  Future<void> deleteRoutine(int id) async {
    await _repo.deleteRoutine(id);
    await load();
  }

  Future<void> createRoutine(String name, List<RoutineExercise> items) async {
    await _repo.createRoutine(name, items);
    await load();
  }

  /// Starts a workout. When [prefillFrom] is given, its exercises are added
  /// with their target number of empty sets.
  Future<void> startWorkout({
    required String name,
    int? routineId,
    List<RoutineExercise>? prefillFrom,
  }) async {
    final workoutId = await _repo.startWorkout(
      name: name,
      routineId: routineId,
    );
    if (prefillFrom != null) {
      for (final item in prefillFrom) {
        // Last session's numbers for this exercise, so the sets open filled in
        // and he only confirms them. Same set number, never a guess.
        final previous = await _repo.previousSetsFor(item.exerciseId);
        for (var i = 0; i < item.targetSets; i++) {
          final from = previousSetAt(previous, i);
          await _repo.addSet(
            WorkoutSet(
              workoutId: workoutId,
              exerciseId: item.exerciseId,
              setIndex: i,
              reps: from?.reps ?? item.targetReps,
              weightKg: from?.weightKg ?? 0,
            ),
          );
        }
      }
    }
    await load();
  }

  /// Target reps for an exercise: the routine's target when the workout came
  /// from a routine, otherwise what he did on the first set last time.
  int targetRepsFor(int exerciseId) {
    final routineId = active?.routineId;
    if (routineId != null) {
      for (final routine in routines) {
        if (routine.id != routineId) continue;
        for (final item in routine.items) {
          if (item.exerciseId == exerciseId) return item.targetReps;
        }
      }
    }
    final previous = previousSets[exerciseId];
    if (previous != null && previous.isNotEmpty) return previous.first.reps;
    return 0;
  }

  /// A step to try on this exercise, or null when last session missed target.
  ProgressionSuggestion? suggestionFor(int exerciseId) {
    final previous = previousSets[exerciseId];
    if (previous == null || previous.isEmpty) return null;
    return suggestProgression(
      previous: previous,
      targetReps: targetRepsFor(exerciseId),
    );
  }

  /// Fills every set of the exercise with the suggestion. Only ever called from
  /// the hint on the card, so nothing changes without a tap.
  Future<void> applySuggestion(
    int exerciseId,
    ProgressionSuggestion suggestion,
  ) async {
    for (final set in setsFor(exerciseId)) {
      if (set.id == null) continue;
      await _repo.updateSet(
        set.copyWith(reps: suggestion.reps, weightKg: suggestion.weightKg),
      );
    }
    final workout = active;
    if (workout?.id == null) return;
    activeSets = await _repo.setsForWorkout(workout!.id!);
    notifyListeners();
  }

  Future<void> addSetFor(int exerciseId) async {
    final workout = active;
    if (workout?.id == null) return;
    final count = setsFor(exerciseId).length;
    // Copy the same set number from the most recent finished session for this
    // exercise, so the row opens with the numbers he is about to repeat.
    var previous = previousSets[exerciseId];
    if (previous == null) {
      final fetched = await _repo.previousSetsFor(exerciseId);
      if (fetched.isNotEmpty) {
        previous = fetched;
        previousSets[exerciseId] = fetched;
      }
    }
    final from = previousSetAt(previous, count);
    await _repo.addSet(
      WorkoutSet(
        workoutId: workout!.id!,
        exerciseId: exerciseId,
        setIndex: count,
        weightKg: from?.weightKg ?? 0,
        reps: from?.reps ?? 0,
      ),
    );
    activeSets = await _repo.setsForWorkout(workout.id!);
    notifyListeners();
  }

  Future<void> updateSet(WorkoutSet set) async {
    await _repo.updateSet(set);
    final workout = active;
    if (workout?.id == null) return;
    activeSets = await _repo.setsForWorkout(workout!.id!);
    notifyListeners();
  }

  Future<void> deleteSet(int id) async {
    await _repo.deleteSet(id);
    final workout = active;
    if (workout?.id == null) return;
    activeSets = await _repo.setsForWorkout(workout!.id!);
    notifyListeners();
  }

  Future<void> finishWorkout() async {
    final workout = active;
    if (workout?.id == null) return;
    await _repo.finishWorkout(workout!.id!);
    await load();
  }

  Future<void> discardWorkout() async {
    final workout = active;
    if (workout?.id == null) return;
    await _repo.deleteWorkout(workout!.id!);
    await load();
  }

  /// Total weight moved in the active workout (kg).
  double get activeVolume =>
      activeSets.fold(0, (sum, s) => sum + (s.done ? s.weightKg * s.reps : 0));

  // --- editing past workouts and exercises --------------------------------
  Future<Workout?> workoutById(int id) => _repo.workoutById(id);

  Future<List<WorkoutSet>> setsOfWorkout(int workoutId) =>
      _repo.setsForWorkout(workoutId);

  Future<void> saveWorkout(Workout workout) async {
    await _repo.updateWorkout(workout);
    await load();
  }

  Future<void> deleteWorkout(int id) async {
    await _repo.deleteWorkout(id);
    await load();
  }

  Future<void> saveSet(WorkoutSet set) => _repo.updateSet(set);

  Future<void> addSetTo(WorkoutSet set) => _repo.addSet(set);

  Future<void> removeSet(int id) => _repo.deleteSet(id);

  Future<List<ExerciseSession>> sessionsFor(int exerciseId) =>
      _repo.sessionsForExercise(exerciseId);

  Future<WorkoutSet?> bestSetFor(int exerciseId) =>
      _repo.bestSetFor(exerciseId);

  /// Estimated 1RM per session, the all-time best set and whether the last
  /// session set a new best, for one exercise.
  Future<ExerciseTrend> trendFor(int exerciseId) async {
    final sessions = await _repo.sessionsForExercise(exerciseId, limit: 40);
    return buildExerciseTrend(sessions);
  }

  Future<List<WorkoutSet>> previousSetsFor(int exerciseId) =>
      _repo.previousSetsFor(exerciseId);

  Future<void> updateExercise(Exercise exercise) async {
    await _repo.updateExercise(exercise);
    await load();
  }

  Future<Exercise?> exerciseById(int id) => _repo.exerciseById(id);

  Future<bool> exerciseNameTaken(Exercise e) =>
      _repo.nameTaken(e.nameEn, e.nameAr, excludeId: e.id);

  Future<void> deleteExercise(int id) async {
    await _repo.deleteExercise(id);
    await load();
  }

  Future<void> saveRoutine(
    int id,
    String name,
    List<RoutineExercise> items,
  ) async {
    await _repo.updateRoutine(id, name, items);
    await load();
  }

  Future<void> duplicateRoutine(int id) async {
    await _repo.duplicateRoutine(id);
    await load();
  }

  Future<Routine?> routineById(int id) => _repo.routineById(id);

  /// Last session's sets per exercise, shown as "previous" while logging.
  Map<int, List<WorkoutSet>> previousSets = {};

  Future<void> loadPreviousSets() async {
    final map = <int, List<WorkoutSet>>{};
    for (final id in activeExerciseIds) {
      final previous = await _repo.previousSetsFor(id);
      if (previous.isNotEmpty) map[id] = previous;
    }
    previousSets = map;
    notifyListeners();
  }
}

class WeightState extends ChangeNotifier {
  WeightState(this._repo);

  final WeightRepository _repo;
  List<WeightEntry> entries = []; // newest first

  Future<void> load() async {
    entries = await _repo.entries();
    notifyListeners();
  }

  Future<void> log(double kg) async {
    await _repo.log(kg);
    await load();
  }

  Future<void> remove(int id) async {
    await _repo.delete(id);
    await load();
  }
}

/// Weekly adaptive calorie target: works out the daily burn from the food log
/// and the weight trend, then moves the goals once a week.
class AdaptiveState extends ChangeNotifier {
  AdaptiveState(this._settings);

  final SettingsState _settings;
  final FoodRepository _food = FoodRepository();
  final WeightRepository _weight = WeightRepository();
  final AdaptiveRepository _repo = AdaptiveRepository();

  /// Latest calculation, ready or not.
  AdaptiveResult? result;

  /// Last applied weekly update, if any.
  ExpenditurePoint? latest;
  bool loading = true;

  AppSettings get settings => _settings.settings;

  /// Runs once at startup: makes sure the settings are loaded, then applies a
  /// weekly update when one is due.
  Future<void> boot() async {
    if (!_settings.ready) await _settings.load();
    await maybeWeeklyUpdate();
  }

  Future<AdaptiveResult> compute() async {
    final days = await _food.caloriesForLastDays(adaptiveWindowDays);
    final weights = await _weight.entries(limit: 200);
    return computeAdaptive(days: days, weights: weights, settings: settings);
  }

  Future<void> refresh() async {
    result = await compute();
    latest = await _repo.latest();
    loading = false;
    notifyListeners();
  }

  /// Applies a new target when the estimate is ready and a week has passed
  /// since the last one. Returns true when the goals changed.
  Future<bool> maybeWeeklyUpdate() async {
    result = await compute();
    latest = await _repo.latest();
    loading = false;
    final current = settings;
    final r = result;
    if (r == null || !current.adaptiveEnabled || !r.ready) {
      notifyListeners();
      return false;
    }
    final today = dateKey(DateTime.now());
    final last = latest;
    if (last != null) {
      final since = DateTime.parse(today)
          .difference(DateTime.parse(last.date))
          .inDays;
      if (since < 7) {
        notifyListeners();
        return false;
      }
    }
    await _repo.save(
      ExpenditurePoint(
        date: today,
        expenditure: r.expenditure!,
        avgIntake: r.avgIntake ?? 0,
        trendKgWeek: r.trendKgPerWeek ?? 0,
        targetTraining: r.targetTraining!,
        targetRest: r.targetRest!,
        confidence: r.confidence,
        loggedDays: r.loggedDays,
        weightSpanDays: r.weightSpanDays,
      ),
    );
    latest = await _repo.latest();
    await _settings.save(
      current.copyWith(
        calorieGoal: r.targetTraining,
        restCalorieGoal: r.targetRest,
      ),
    );
    notifyListeners();
    return true;
  }

  /// Weekly change the goals in use should produce, in kg.
  double? get expectedKgPerWeek {
    final burn = result?.expenditure;
    if (burn == null) return null;
    return kgPerWeekForGoals(
      trainingGoal: settings.calorieGoal,
      restGoal: settings.restCalorieGoal,
      trainingDays: settings.trainingDays.length,
      expenditure: burn,
    );
  }
}

/// Progress photos and tape measurements, both kept on the phone.
class ProgressState extends ChangeNotifier {
  ProgressState(this._repo);

  final ProgressRepository _repo;

  List<ProgressPhoto> photos = [];
  List<Measurement> measurements = [];
  bool loading = true;

  Future<void> load() async {
    photos = await _repo.photos();
    measurements = await _repo.measurements();
    loading = false;
    notifyListeners();
  }

  Future<void> addPhoto(ProgressPhoto photo) async {
    await _repo.addPhoto(photo);
    await load();
  }

  Future<void> deletePhoto(ProgressPhoto photo) async {
    if (photo.id == null) return;
    await _repo.deletePhoto(photo.id!);
    await load();
  }

  Future<void> addMeasurement(Measurement measurement) async {
    if (measurement.isEmpty) return;
    await _repo.addMeasurement(measurement);
    await load();
  }
}


/// Shift mode: the shift he picked for each date, and the meals that follow
/// from it. Per day on purpose: a change to one date never rewrites another.
class PlanState extends ChangeNotifier {
  PlanState(this._settings);

  final SettingsState _settings;
  final ShiftRepository _repo = ShiftRepository();

  DateTime day = dayOnly(DateTime.now());

  /// date -> shift id. A date with no entry is a day off.
  Map<String, String> shifts = {};
  Map<String, Map<MealSlot, String>> choices = {};
  bool loading = true;

  AppSettings get settings => _settings.settings;

  ShiftSettings get shiftSettings => settings.shift;

  /// The shifts he can pick from, in his order.
  List<ShiftDef> get shiftList => shiftSettings.shifts;

  Future<void> load() async {
    final from = dateKey(day.subtract(const Duration(days: 7)));
    final to = dateKey(day.add(const Duration(days: 13)));
    shifts = await _repo.shiftsBetween(from, to);
    choices = {};
    for (final d in [day, day.add(const Duration(days: 1))]) {
      choices[dateKey(d)] = await _repo.choicesFor(dateKey(d));
    }
    loading = false;
    notifyListeners();
  }

  String? shiftIdFor(DateTime d) => shifts[dateKey(d)];

  /// The shift definition for a date, or null when the day is off. A day that
  /// points at a shift he has since deleted reads as a day off.
  ShiftDef? shiftFor(DateTime d) => shiftSettings.byId(shifts[dateKey(d)]);

  bool hasShift(DateTime d) => shiftFor(d) != null;

  /// The timeline for a date, built from that date's own shift.
  DayTimeline timelineFor(DateTime d) => buildDayTimeline(
    day: d,
    shift: shiftFor(d),
    settings: shiftSettings,
    baseKcal: settings.calorieGoalFor(d),
  );

  /// The meals for a date, built against that date's target.
  DayMeals mealsFor(DateTime d) => buildDayMeals(
    timeline: timelineFor(d),
    foods: PlanFoods.all,
    options: PlanFoods.options,
    proteinGoal: settings.proteinGoal,
    chosenOptionIds: choices[dateKey(d)] ?? const {},
  );

  Future<void> setDay(DateTime d) async {
    day = dayOnly(d);
    loading = true;
    notifyListeners();
    await load();
  }

  /// Writes the shift for one date only. Null means a day off.
  Future<void> setShift(DateTime d, String? shiftId) async {
    final key = dateKey(d);
    if (shiftId == null) {
      await _repo.clearShift(key);
      shifts.remove(key);
    } else {
      await _repo.setShift(key, shiftId);
      shifts[key] = shiftId;
    }
    notifyListeners();
  }

  /// Remembers a swap for one slot of one date only.
  Future<void> choose(DateTime d, MealSlot slot, String optionId) async {
    final key = dateKey(d);
    await _repo.setChoice(key, slot, optionId);
    choices[key] = {...(choices[key] ?? const {}), slot: optionId};
    notifyListeners();
  }

  /// Drops the swap for one slot, back to the automatic pick.
  Future<void> clearChoice(DateTime d, MealSlot slot) async {
    final key = dateKey(d);
    final next = {...(choices[key] ?? const <MealSlot, String>{})}
      ..remove(slot);
    choices[key] = next;
    await _repo.clearChoices(key);
    for (final e in next.entries) {
      await _repo.setChoice(key, e.key, e.value);
    }
    notifyListeners();
  }
}
