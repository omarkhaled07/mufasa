import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/week_review.dart';

DayTotals _d(String date, double cal, double pro) =>
    DayTotals(date: date, calories: cal, protein: pro);

void main() {
  test('a half-logged day is left out of the averages', () {
    final review = buildWeekReview(
      days: [
        _d('2026-12-07', 2100, 150),
        _d('2026-12-08', 2000, 140),
        _d('2026-12-09', 300, 10), // one forgotten meal
        _d('2026-12-10', 0, 0),
      ],
      weights: const [],
      workouts: 3,
    );
    expect(review.daysLogged, 2);
    expect(review.avgCalories, 2050);
    expect(review.avgProtein, 145);
    expect(review.workouts, 3);
    expect(review.weightChangeKg, isNull);
  });

  test('weight change needs two weigh-ins in the week', () {
    final review = buildWeekReview(
      days: [_d('2026-12-07', 2000, 140)],
      weights: const [
        (date: '2026-12-08', kg: 82.4),
        (date: '2026-12-12', kg: 81.9),
      ],
      workouts: 4,
    );
    expect(review.weightChangeKg, closeTo(-0.5, 0.001));
  });

  test('an empty week does not divide by zero', () {
    final review = buildWeekReview(
      days: const [],
      weights: const [],
      workouts: 0,
    );
    expect(review.daysLogged, 0);
    expect(review.avgCalories, 0);
    expect(review.avgProtein, 0);
  });
}
