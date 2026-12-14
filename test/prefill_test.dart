import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/models.dart';

WorkoutSet _set(int index, double kg, int reps) => WorkoutSet(
  workoutId: 1,
  exerciseId: 7,
  setIndex: index,
  weightKg: kg,
  reps: reps,
);

void main() {
  test('a new set opens with the same set number from last session', () {
    final last = [_set(0, 80, 10), _set(1, 82.5, 8), _set(2, 85, 6)];
    expect(previousSetAt(last, 0)?.weightKg, 80);
    expect(previousSetAt(last, 0)?.reps, 10);
    expect(previousSetAt(last, 1)?.weightKg, 82.5);
    expect(previousSetAt(last, 2)?.reps, 6);
  });

  test('no prefill beyond the sets he actually did last time', () {
    final last = [_set(0, 80, 10), _set(1, 82.5, 8)];
    expect(previousSetAt(last, 2), isNull);
    expect(previousSetAt(last, 99), isNull);
  });

  test('no prefill when there is no previous session at all', () {
    expect(previousSetAt(null, 0), isNull);
    expect(previousSetAt(const [], 0), isNull);
    expect(previousSetAt([_set(0, 80, 10)], -1), isNull);
  });
}
