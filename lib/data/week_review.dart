/// One day's totals, as the weekly review needs them.
class DayTotals {
  const DayTotals({
    required this.date,
    required this.calories,
    required this.protein,
  });

  final String date;
  final double calories;
  final double protein;
}

/// What one week actually looked like, in five numbers.
class WeekReview {
  const WeekReview({
    required this.daysLogged,
    required this.daysInWeek,
    required this.avgCalories,
    required this.avgProtein,
    required this.workouts,
    this.weightChangeKg,
  });

  /// Days with a log that looks complete (not a half-logged day).
  final int daysLogged;
  final int daysInWeek;
  final double avgCalories;
  final double avgProtein;
  final int workouts;

  /// Change across the week, positive is up. Null without two weigh-ins.
  final double? weightChangeKg;
}

/// A day below this many kcal counts as not really logged, so one forgotten
/// meal cannot drag the averages down.
const double weekMinLoggedKcal = 600;

/// Builds the review from the last seven days of totals, the weigh-ins inside
/// the same window and the number of finished workouts.
WeekReview buildWeekReview({
  required List<DayTotals> days,
  required List<({String date, double kg})> weights,
  required int workouts,
  int windowDays = 7,
}) {
  final logged = days.where((d) => d.calories >= weekMinLoggedKcal).toList();
  var calories = 0.0;
  var protein = 0.0;
  for (final day in logged) {
    calories += day.calories;
    protein += day.protein;
  }
  double? change;
  if (weights.length >= 2) {
    change = weights.last.kg - weights.first.kg;
  }
  return WeekReview(
    daysLogged: logged.length,
    daysInWeek: windowDays,
    avgCalories: logged.isEmpty ? 0 : calories / logged.length,
    avgProtein: logged.isEmpty ? 0 : protein / logged.length,
    workouts: workouts,
    weightChangeKg: change,
  );
}
