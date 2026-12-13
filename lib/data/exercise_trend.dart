import 'models.dart';

/// Estimated one-rep max from a set, Epley formula. Close enough for a trend,
/// and it never claims more than the weight actually lifted.
double epley1rm(double weightKg, int reps) {
  if (weightKg <= 0) return 0;
  if (reps <= 1) return weightKg;
  return weightKg * (1 + reps / 30);
}

class TrendPoint {
  const TrendPoint({
    required this.date,
    required this.e1rm,
    required this.topWeight,
    required this.topReps,
  });

  final String date;
  final double e1rm;
  final double topWeight;
  final int topReps;
}

/// One exercise over time: the best estimated 1RM per session, the all-time
/// best set, and whether the newest session is the best one yet.
class ExerciseTrend {
  const ExerciseTrend({
    required this.points,
    required this.prWeight,
    required this.prReps,
    required this.isNewPr,
    required this.bestE1rm,
  });

  final List<TrendPoint> points; // oldest first
  final double prWeight;
  final int prReps;
  final bool isNewPr;
  final double bestE1rm;

  bool get isEmpty => points.isEmpty;
}

/// [sessions] come newest first, the way the repository returns them.
ExerciseTrend buildExerciseTrend(List<ExerciseSession> sessions) {
  final points = <TrendPoint>[];
  var prWeight = 0.0;
  var prReps = 0;
  var prWorkoutId = -1;
  var bestE1rm = 0.0;

  for (final session in sessions.reversed) {
    var topWeight = 0.0;
    var topReps = 0;
    var topE1rm = 0.0;
    for (final set in session.sets) {
      if (set.weightKg <= 0) continue;
      final e = epley1rm(set.weightKg, set.reps);
      if (e > topE1rm) {
        topE1rm = e;
        topWeight = set.weightKg;
        topReps = set.reps;
      }
      final better =
          set.weightKg > prWeight ||
          (set.weightKg == prWeight && set.reps > prReps);
      if (better) {
        prWeight = set.weightKg;
        prReps = set.reps;
        prWorkoutId = session.workoutId;
      }
      if (e > bestE1rm) bestE1rm = e;
    }
    if (topE1rm > 0) {
      points.add(
        TrendPoint(
          date: session.date,
          e1rm: topE1rm,
          topWeight: topWeight,
          topReps: topReps,
        ),
      );
    }
  }

  final newest = sessions.isEmpty ? null : sessions.first;
  final isNewPr =
      newest != null && prWorkoutId == newest.workoutId && prWeight > 0;

  return ExerciseTrend(
    points: points,
    prWeight: prWeight,
    prReps: prReps,
    isNewPr: isNewPr,
    bestE1rm: bestE1rm,
  );
}
