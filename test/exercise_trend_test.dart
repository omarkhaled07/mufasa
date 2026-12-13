import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/exercise_trend.dart';
import 'package:sahha/data/models.dart';

WorkoutSet _set(int workout, double kg, int reps) => WorkoutSet(
    workoutId: workout, exerciseId: 1, setIndex: 0, weightKg: kg, reps: reps);

ExerciseSession _session(int id, String date, List<WorkoutSet> sets) =>
    ExerciseSession(workoutId: id, date: date, startedAt: date, sets: sets);

void main() {
  test('estimated 1RM follows Epley and never dips below the bar', () {
    expect(epley1rm(100, 1), 100);
    expect(epley1rm(100, 10), closeTo(133.33, 0.01));
    expect(epley1rm(0, 10), 0);
  });

  test('the trend keeps one point per session, oldest first', () {
    final trend = buildExerciseTrend([
      _session(2, '2026-12-12', [_set(2, 85, 8)]),
      _session(1, '2026-12-05', [_set(1, 80, 8)]),
    ]);
    expect(trend.points.length, 2);
    expect(trend.points.first.date, '2026-12-05');
    expect(trend.points.last.date, '2026-12-12');
    expect(trend.points.last.e1rm, greaterThan(trend.points.first.e1rm));
  });

  test('a new best in the latest session is flagged, an old one is not', () {
    final newerIsBest = buildExerciseTrend([
      _session(2, '2026-12-12', [_set(2, 90, 5)]),
      _session(1, '2026-12-05', [_set(1, 80, 8)]),
    ]);
    expect(newerIsBest.prWeight, 90);
    expect(newerIsBest.isNewPr, isTrue);

    final olderIsBest = buildExerciseTrend([
      _session(2, '2026-12-12', [_set(2, 75, 8)]),
      _session(1, '2026-12-05', [_set(1, 90, 5)]),
    ]);
    expect(olderIsBest.prWeight, 90);
    expect(olderIsBest.isNewPr, isFalse);
  });

  test('bodyweight-only sessions produce no points', () {
    final trend = buildExerciseTrend([
      _session(1, '2026-12-05', [_set(1, 0, 15)]),
    ]);
    expect(trend.isEmpty, isTrue);
  });
}
