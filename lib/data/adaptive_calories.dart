import 'dart:math' as math;

import 'models.dart';
import 'settings_repository.dart';

/// Energy in one kilogram of body-weight change (roughly 7700 kcal).
const double kcalPerKg = 7700;

/// The estimate looks at the last three weeks.
const int adaptiveWindowDays = 21;

/// A day below this many kcal is treated as a day that was not fully logged.
const double minLoggedDayKcal = 600;

/// Data needed before any goal is changed.
const int minLoggedDays = 10;
const int minWeightSpanDays = 10;

/// A weekly update never moves the goal by more than this.
const double maxWeeklyStep = 200;

/// The goal never drops below this, or below 60% of the burn.
const double minGoalKcal = 1200;

/// Outcome of one adaptive-calorie calculation.
///
/// [ready] is false while there is not enough data; the counts are kept so the
/// screen can say exactly what is missing.
class AdaptiveResult {
  const AdaptiveResult({
    required this.ready,
    required this.windowDays,
    required this.loggedDays,
    required this.weightEntries,
    required this.weightSpanDays,
    this.ignoredDays = 0,
    this.expenditure,
    this.avgIntake,
    this.trendKgPerWeek,
    this.targetTraining,
    this.targetRest,
    this.expectedKgPerWeek,
    this.confidence = 'low',
  });

  final bool ready;
  final int windowDays;

  /// Days in the window with a full-looking food log.
  final int loggedDays;
  final int weightEntries;

  /// Days between the first and the last weight entry inside the window.
  final int weightSpanDays;

  /// Days in the window that had some food logged but too little to count, so
  /// the estimate left them out instead of averaging them in.
  final int ignoredDays;

  /// Estimated daily burn (maintenance) in kcal.
  final double? expenditure;
  final double? avgIntake;
  final double? trendKgPerWeek;
  final double? targetTraining;
  final double? targetRest;
  final double? expectedKgPerWeek;

  /// 'low', 'medium' or 'high'.
  final String confidence;

  bool get needsIntake => loggedDays < minLoggedDays;
  bool get needsWeight =>
      weightEntries < 2 || weightSpanDays < minWeightSpanDays;
}

/// Works out the daily burn from the food log and the weight trend, then the
/// calorie target that produces the change the user picked.
///
/// Pure on purpose: no database, no clock beyond [now], so it can be tested.
AdaptiveResult computeAdaptive({
  required List<DayCalories> days,
  required List<WeightEntry> weights,
  required AppSettings settings,
  DateTime? now,
}) {
  final windowDays = days.isEmpty ? adaptiveWindowDays : days.length;

  final logged = days.where((d) => d.calories >= minLoggedDayKcal).toList();
  final loggedDays = logged.length;
  final ignoredDays = days
      .where((d) => d.calories > 0 && d.calories < minLoggedDayKcal)
      .length;
  final avgIntake = loggedDays == 0
      ? 0.0
      : logged.fold<double>(0, (sum, d) => sum + d.calories) / loggedDays;

  // Weight entries inside the window, oldest first.
  final windowStart = days.isEmpty ? '' : days.first.date;
  final inWindow =
      weights
          .where(
            (w) => windowStart.isEmpty || w.date.compareTo(windowStart) >= 0,
          )
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  final weightEntries = inWindow.length;
  var weightSpanDays = 0;
  if (weightEntries >= 2) {
    weightSpanDays = DateTime.parse(inWindow.last.date)
        .difference(DateTime.parse(inWindow.first.date))
        .inDays;
  }

  final ready =
      loggedDays >= minLoggedDays &&
      weightEntries >= 2 &&
      weightSpanDays >= minWeightSpanDays;
  if (!ready) {
    return AdaptiveResult(
      ready: false,
      windowDays: windowDays,
      loggedDays: loggedDays,
      weightEntries: weightEntries,
      weightSpanDays: weightSpanDays,
      avgIntake: avgIntake,
      ignoredDays: ignoredDays,
    );
  }

  // kg per day from a straight line through the weight entries.
  final slope = _slopeKgPerDay(inWindow);
  final trendKgPerWeek = slope * 7;

  // Energy balance: what he ate, minus what the weight change implies.
  var expenditure = avgIntake - slope * kcalPerKg;
  expenditure = expenditure.clamp(900.0, 6000.0);

  // The latest weight caps how fast the target may move him.
  final latestKg = inWindow.last.kg;
  var pace = settings.paceKgPerWeek.abs();
  if (latestKg > 30) pace = math.min(pace, latestKg * 0.01);
  final sign = settings.goalMode == 'gain'
      ? 1
      : (settings.goalMode == 'maintain' ? 0 : -1);
  final dailyBalance = sign * pace * kcalPerKg / 7;

  var neededAvg = expenditure + dailyBalance;
  final floor = math.max(minGoalKcal, expenditure * 0.6);
  if (neededAvg < floor) neededAvg = floor;

  // Keep the training/rest-day difference the user already set.
  final delta = math.max(0.0, settings.calorieGoal - settings.restCalorieGoal);
  final restShare = (7 - settings.trainingDays.length.clamp(0, 7)) / 7;
  var training = neededAvg + restShare * delta;
  var rest = training - delta;

  // Move slowly, so a single week cannot swing the goal.
  final current = settings.calorieGoal;
  if ((training - current).abs() > maxWeeklyStep) {
    training = current + (training > current ? maxWeeklyStep : -maxWeeklyStep);
    rest = training - delta;
  }
  if (rest < minGoalKcal) rest = minGoalKcal;

  training = (training / 10).round() * 10.0;
  rest = (rest / 10).round() * 10.0;

  final expected = kgPerWeekForGoals(
    trainingGoal: training,
    restGoal: rest,
    trainingDays: settings.trainingDays.length,
    expenditure: expenditure,
  );

  return AdaptiveResult(
    ready: true,
    windowDays: windowDays,
    loggedDays: loggedDays,
    weightEntries: weightEntries,
    weightSpanDays: weightSpanDays,
    expenditure: expenditure,
    avgIntake: avgIntake,
    trendKgPerWeek: trendKgPerWeek,
    targetTraining: training,
    ignoredDays: ignoredDays,
    targetRest: rest,
    expectedKgPerWeek: expected,
    confidence: _confidence(loggedDays, weightEntries, weightSpanDays),
  );
}

/// Weekly weight change the given goals should produce.
double kgPerWeekForGoals({
  required double trainingGoal,
  required double restGoal,
  required int trainingDays,
  required double expenditure,
}) {
  final share = trainingDays.clamp(0, 7) / 7;
  final avg = share * trainingGoal + (1 - share) * restGoal;
  return (avg - expenditure) * 7 / kcalPerKg;
}

String _confidence(int loggedDays, int weightEntries, int weightSpanDays) {
  if (loggedDays >= 16 && weightEntries >= 4 && weightSpanDays >= 14) {
    return 'high';
  }
  if (loggedDays >= 12 && weightEntries >= 2 && weightSpanDays >= 10) {
    return 'medium';
  }
  return 'low';
}

/// Least-squares slope in kg per day; with two points it is the line between
/// them.
double _slopeKgPerDay(List<WeightEntry> points) {
  if (points.length < 2) return 0;
  final t0 = DateTime.parse(points.first.date);
  final xs = [
    for (final p in points) DateTime.parse(p.date).difference(t0).inDays * 1.0,
  ];
  final ys = [for (final p in points) p.kg];
  if (points.length == 2) {
    final span = xs[1] - xs[0];
    return span == 0 ? 0 : (ys[1] - ys[0]) / span;
  }
  final n = points.length;
  final mx = xs.reduce((a, b) => a + b) / n;
  final my = ys.reduce((a, b) => a + b) / n;
  var num = 0.0;
  var den = 0.0;
  for (var i = 0; i < n; i++) {
    num += (xs[i] - mx) * (ys[i] - my);
    den += (xs[i] - mx) * (xs[i] - mx);
  }
  return den == 0 ? 0 : num / den;
}
