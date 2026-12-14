import 'package:flutter_test/flutter_test.dart';
import 'package:sahha/data/adaptive_calories.dart';
import 'package:sahha/data/date_utils.dart';
import 'package:sahha/data/models.dart';
import 'package:sahha/data/settings_repository.dart';

final DateTime _today = DateTime(2026, 12, 5);

/// Oldest first, ending today.
List<DayCalories> _days(List<double> values) => [
  for (var i = 0; i < values.length; i++)
    DayCalories(
      dateKey(_today.subtract(Duration(days: values.length - 1 - i))),
      values[i],
    ),
];

WeightEntry _w(int daysAgo, double kg) => WeightEntry(
  date: dateKey(_today.subtract(Duration(days: daysAgo))),
  kg: kg,
);

List<DayCalories> _steady({
  double kcal = 2000,
  int zeros = 0,
  int length = 21,
}) => _days([for (var i = 0; i < length; i++) i < zeros ? 0.0 : kcal]);

void main() {
  const settings = AppSettings(
    calorieGoal: 2200,
    restCalorieGoal: 2000,
    trainingDays: {1, 3, 5, 6, 7},
    goalMode: 'lose',
    goalPace: 'steady',
  );

  test('losing weight means burning more than the intake', () {
    final result = computeAdaptive(
      days: _steady(zeros: 3),
      weights: [_w(20, 100.0), _w(10, 99.5), _w(1, 99.0)],
      settings: settings,
      now: _today,
    );

    expect(result.ready, isTrue);
    expect(result.loggedDays, 18);
    // 1 kg down over 19 days = 405 kcal a day on top of 2000.
    expect(result.expenditure, closeTo(2405, 15));
    expect(result.confidence, 'medium');
  });

  test('a weekly update never jumps the goal by more than 200', () {
    final result = computeAdaptive(
      days: _steady(zeros: 3),
      weights: [_w(20, 100.0), _w(10, 99.5), _w(1, 99.0)],
      settings: settings,
      now: _today,
    );

    expect(result.targetTraining, 2000);
    expect(result.targetRest, 1800);
  });

  test('the training/rest difference the user set is kept', () {
    final result = computeAdaptive(
      days: _steady(),
      weights: [_w(20, 100.0), _w(1, 100.0)],
      settings: settings,
      now: _today,
    );

    expect(result.ready, isTrue);
    expect((result.targetTraining! - result.targetRest!).round(), 200);
  });

  test('too few logged days means no goal change', () {
    final result = computeAdaptive(
      days: _steady(zeros: 17),
      weights: [_w(20, 100.0), _w(1, 99.0)],
      settings: settings,
      now: _today,
    );

    expect(result.ready, isFalse);
    expect(result.needsIntake, isTrue);
    expect(result.needsWeight, isFalse);
    expect(result.targetTraining, isNull);
  });

  test('one weight entry is not enough', () {
    final result = computeAdaptive(
      days: _steady(),
      weights: [_w(1, 99.0)],
      settings: settings,
      now: _today,
    );

    expect(result.ready, isFalse);
    expect(result.needsIntake, isFalse);
    expect(result.needsWeight, isTrue);
  });

  test('weights closer together than 10 days are not enough', () {
    final result = computeAdaptive(
      days: _steady(),
      weights: [_w(5, 100.0), _w(1, 99.0)],
      settings: settings,
      now: _today,
    );

    expect(result.ready, isFalse);
    expect(result.needsWeight, isTrue);
  });

  test('days under 600 kcal are treated as not logged', () {
    final values = [for (var i = 0; i < 21; i++) i < 5 ? 300.0 : 2000.0];
    final result = computeAdaptive(
      days: _days(values),
      weights: [_w(20, 100.0), _w(1, 100.0)],
      settings: settings,
      now: _today,
    );

    expect(result.loggedDays, 16);
    expect(result.avgIntake, closeTo(2000, 1));
  });

  test('maintaining aims the weekly average at the burn', () {
    final result = computeAdaptive(
      days: _steady(),
      weights: [_w(20, 100.0), _w(1, 100.0)],
      settings: settings.copyWith(
        goalMode: 'maintain',
        calorieGoal: 2050,
        restCalorieGoal: 1850,
      ),
      now: _today,
    );

    final burn = result.expenditure!;
    final avg = (5 * result.targetTraining! + 2 * result.targetRest!) / 7;
    expect(avg, closeTo(burn, 20));
  });

  test('gaining puts the goal above the burn', () {
    final result = computeAdaptive(
      days: _steady(),
      weights: [_w(20, 100.0), _w(1, 100.0)],
      settings: settings.copyWith(goalMode: 'gain', goalPace: 'gentle'),
      now: _today,
    );

    expect(result.targetTraining!, greaterThan(result.expenditure!));
  });

  test('the goal never drops under the floor', () {
    final result = computeAdaptive(
      days: _steady(kcal: 1200),
      weights: [_w(20, 100.0), _w(1, 100.0)],
      settings: settings.copyWith(
        calorieGoal: 1300,
        restCalorieGoal: 1200,
        goalPace: 'fast',
      ),
      now: _today,
    );

    expect(result.targetTraining!, greaterThanOrEqualTo(1200));
    expect(result.targetRest!, greaterThanOrEqualTo(1200));
  });

  test('fast pace is capped at 1% of body weight a week', () {
    final result = computeAdaptive(
      days: _steady(),
      weights: [_w(20, 100.0), _w(1, 100.0)],
      settings: settings.copyWith(
        goalMode: 'lose',
        goalPace: 'fast',
        calorieGoal: 2400,
        restCalorieGoal: 2200,
      ),
      now: _today,
    );

    // 1% of 100 kg is 1 kg a week, so the deficit stays under ~1100 kcal a
    // day and the goal cannot fall through the floor.
    expect(result.targetTraining!, greaterThanOrEqualTo(1200));
  });

  test('half-logged days are reported, not averaged in', () {
    final now = DateTime(2026, 12, 13);
    final days = [
      for (var i = 20; i >= 0; i--)
        DayCalories(
          dateKey(now.subtract(Duration(days: i))),
          i == 3 ? 300 : 2200,
        ),
    ];
    final weights = [
      WeightEntry(
        date: dateKey(now.subtract(const Duration(days: 20))),
        kg: 84,
      ),
      WeightEntry(
        date: dateKey(now.subtract(const Duration(days: 5))),
        kg: 83.4,
      ),
    ];
    final result = computeAdaptive(
      days: days,
      weights: weights,
      settings: AppSettings.defaults,
      now: now,
    );
    expect(result.ignoredDays, 1);
    expect(result.loggedDays, 20);
  });
}
