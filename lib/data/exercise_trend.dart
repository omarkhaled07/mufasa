import 'models.dart';

/// Estimated one-rep max from a set, Epley formula. Close enough for a trend,
/// and it never claims more than the weight actually lifted.
double epley1rm(double weightKg, int reps) {
  if (weightKg <= 0) return 0;
  if (reps <= 1) return weightKg;
  return weightKg * (1 + reps / 30);
}

/// One session's numbers for one exercise.
class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.e1rm,
    required this.topWeight,
    required this.topReps,
    required this.volume,
    required this.sets,
  });

  final String date;
  final double e1rm;
  final double topWeight;
  final int topReps;

  /// Weight times reps summed over the exercise's sets in that session.
  final double volume;
  final int sets;
}

/// The best of each thing he has done on this exercise, with the day it
/// happened. Empty strings and zeros when there is nothing yet.
class ExerciseRecords {
  const ExerciseRecords({
    this.maxWeightKg = 0,
    this.maxWeightReps = 0,
    this.maxWeightDate = '',
    this.maxReps = 0,
    this.maxRepsWeight = 0,
    this.maxRepsDate = '',
    this.maxVolume = 0,
    this.maxVolumeDate = '',
    this.bestE1rm = 0,
    this.bestE1rmDate = '',
    this.bestSetWeight = 0,
    this.bestSetReps = 0,
    this.bestSetDate = '',
  });

  final double maxWeightKg;
  final int maxWeightReps;
  final String maxWeightDate;

  final int maxReps;
  final double maxRepsWeight;
  final String maxRepsDate;

  final double maxVolume;
  final String maxVolumeDate;

  final double bestE1rm;
  final String bestE1rmDate;

  final double bestSetWeight;
  final int bestSetReps;
  final String bestSetDate;

  bool get isEmpty => maxWeightKg <= 0 && maxReps <= 0;
}

/// One exercise over time: the best estimated 1RM per session, the records,
/// and whether the newest session is the best one yet.
class ExerciseTrend {
  const ExerciseTrend({
    required this.points,
    required this.records,
    required this.prWeight,
    required this.prReps,
    required this.isNewPr,
    required this.bestE1rm,
  });

  final List<TrendPoint> points; // oldest first
  final ExerciseRecords records;

  /// The best set ever: heaviest weight, more reps to break a tie.
  final double prWeight;
  final int prReps;
  final bool isNewPr;
  final double bestE1rm;

  bool get isEmpty => points.isEmpty;

  /// Session volume over time, oldest first, for the progress chart.
  List<double> get volumeSeries => [for (final p in points) p.volume];

  /// Estimated 1RM over time, oldest first, for the progress chart.
  List<double> get e1rmSeries => [for (final p in points) p.e1rm];
}

/// [sessions] come newest first, the way the repository returns them.
ExerciseTrend buildExerciseTrend(List<ExerciseSession> sessions) {
  final points = <TrendPoint>[];
  var prWeight = 0.0;
  var prReps = 0;
  var prWorkoutId = -1;
  var prDate = '';

  var maxWeight = 0.0, maxWeightReps = 0;
  var maxWeightDate = '';
  var maxReps = 0;
  var maxRepsWeight = 0.0;
  var maxRepsDate = '';
  var maxVolume = 0.0;
  var maxVolumeDate = '';
  var bestE1rm = 0.0;
  var bestE1rmDate = '';

  for (final session in sessions.reversed) {
    var topWeight = 0.0;
    var topReps = 0;
    var topE1rm = 0.0;
    var volume = 0.0;
    for (final set in session.sets) {
      volume += set.weightKg * set.reps;
      // Reps count even on bodyweight work, which has no weight to record.
      if (set.reps > maxReps) {
        maxReps = set.reps;
        maxRepsWeight = set.weightKg;
        maxRepsDate = session.date;
      }
      if (set.weightKg <= 0) continue;
      final e = epley1rm(set.weightKg, set.reps);
      if (e > topE1rm) {
        topE1rm = e;
        topWeight = set.weightKg;
        topReps = set.reps;
      }
      final betterSet =
          set.weightKg > prWeight ||
          (set.weightKg == prWeight && set.reps > prReps);
      if (betterSet) {
        prWeight = set.weightKg;
        prReps = set.reps;
        prWorkoutId = session.workoutId;
        prDate = session.date;
      }
      final heavier =
          set.weightKg > maxWeight ||
          (set.weightKg == maxWeight && set.reps > maxWeightReps);
      if (heavier) {
        maxWeight = set.weightKg;
        maxWeightReps = set.reps;
        maxWeightDate = session.date;
      }
      if (e > bestE1rm) {
        bestE1rm = e;
        bestE1rmDate = session.date;
      }
    }
    if (volume > maxVolume) {
      maxVolume = volume;
      maxVolumeDate = session.date;
    }
    // Only loaded sessions go on the charts; a bodyweight session has no 1RM
    // and no volume to plot, but its reps still count towards the records.
    if (topE1rm > 0) {
      points.add(
        TrendPoint(
          date: session.date,
          e1rm: topE1rm,
          topWeight: topWeight,
          topReps: topReps,
          volume: volume,
          sets: session.sets.length,
        ),
      );
    }
  }

  final newest = sessions.isEmpty ? null : sessions.first;
  final isNewPr =
      newest != null && prWorkoutId == newest.workoutId && prWeight > 0;

  return ExerciseTrend(
    points: points,
    records: ExerciseRecords(
      maxWeightKg: maxWeight,
      maxWeightReps: maxWeightReps,
      maxWeightDate: maxWeightDate,
      maxReps: maxReps,
      maxRepsWeight: maxRepsWeight,
      maxRepsDate: maxRepsDate,
      maxVolume: maxVolume,
      maxVolumeDate: maxVolumeDate,
      bestE1rm: bestE1rm,
      bestE1rmDate: bestE1rmDate,
      bestSetWeight: prWeight,
      bestSetReps: prReps,
      bestSetDate: prDate,
    ),
    prWeight: prWeight,
    prReps: prReps,
    isNewPr: isNewPr,
    bestE1rm: bestE1rm,
  );
}
