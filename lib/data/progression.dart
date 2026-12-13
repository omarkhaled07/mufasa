import 'models.dart';

/// What to try on the next session of an exercise, worked out from the last one.
class ProgressionSuggestion {
  const ProgressionSuggestion({
    required this.weightKg,
    required this.reps,
    required this.addsWeight,
  });

  final double weightKg;
  final int reps;

  /// True when the step is on the bar (+2.5 kg), false when it is one more rep.
  final bool addsWeight;
}

/// Suggests the next step only when every set of the last session reached its
/// target reps: +2.5 kg on a loaded exercise, one more rep on a bodyweight one.
///
/// Returns null after a session that did not meet the target, and when there is
/// no last session at all, so nothing is suggested from a bad or missing day.
ProgressionSuggestion? suggestProgression({
  required List<WorkoutSet> previous,
  required int targetReps,
  double step = 2.5,
}) {
  if (previous.isEmpty || targetReps <= 0) return null;
  for (final set in previous) {
    if (set.reps < targetReps) return null;
  }
  final loaded = previous.where((s) => s.weightKg > 0).toList();
  if (loaded.isEmpty) {
    var best = 0;
    for (final set in previous) {
      if (set.reps > best) best = set.reps;
    }
    return ProgressionSuggestion(
      weightKg: 0,
      reps: best + 1,
      addsWeight: false,
    );
  }
  var lightest = loaded.first.weightKg;
  for (final set in loaded) {
    if (set.weightKg < lightest) lightest = set.weightKg;
  }
  return ProgressionSuggestion(
    weightKg: lightest + step,
    reps: targetReps,
    addsWeight: true,
  );
}
