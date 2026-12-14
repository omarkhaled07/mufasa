import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/models.dart';
import 'package:sahha/data/progression.dart';

WorkoutSet _s(int index, double kg, int reps) => WorkoutSet(
  workoutId: 1,
  exerciseId: 5,
  setIndex: index,
  weightKg: kg,
  reps: reps,
);

void main() {
  test('every set at target adds 2.5 kg on the lightest set', () {
    final last = [_s(0, 80, 10), _s(1, 80, 10), _s(2, 80, 10)];
    final s = suggestProgression(previous: last, targetReps: 10)!;
    expect(s.addsWeight, isTrue);
    expect(s.weightKg, 82.5);
    expect(s.reps, 10);
  });

  test('a set that missed target means no suggestion', () {
    final last = [_s(0, 80, 10), _s(1, 80, 8), _s(2, 80, 7)];
    expect(suggestProgression(previous: last, targetReps: 10), isNull);
  });

  test('bodyweight work suggests one more rep instead of weight', () {
    final last = [_s(0, 0, 12), _s(1, 0, 12)];
    final s = suggestProgression(previous: last, targetReps: 12)!;
    expect(s.addsWeight, isFalse);
    expect(s.reps, 13);
    expect(s.weightKg, 0);
  });

  test('nothing to suggest without a previous session or a target', () {
    expect(suggestProgression(previous: const [], targetReps: 10), isNull);
    expect(
      suggestProgression(previous: [_s(0, 80, 10)], targetReps: 0),
      isNull,
    );
  });

  test('a session above target still steps by one increment', () {
    final last = [_s(0, 60, 12), _s(1, 60, 12), _s(2, 60, 12)];
    final s = suggestProgression(previous: last, targetReps: 10)!;
    expect(s.weightKg, 62.5);
  });
}
