import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../data/progression.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import 'elapsed_timer.dart';
import 'exercise_detail_screen.dart';
import 'exercise_library_screen.dart';
import 'rest_timer.dart';
import '../../widgets/set_row.dart';

class ActiveWorkoutScreen extends StatefulWidget {
  const ActiveWorkoutScreen({super.key});

  @override
  State<ActiveWorkoutScreen> createState() => _ActiveWorkoutScreenState();
}

class _ActiveWorkoutScreenState extends State<ActiveWorkoutScreen> {
  final GlobalKey<RestTimerState> _timerKey = GlobalKey<RestTimerState>();

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymState>();
    final workout = gym.active;
    if (workout == null) {
      return Scaffold(
        appBar: AppBar(title: Text(S.activeWorkout)),
        body: Center(child: Text(S.noExercisesInWorkout)),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(workout.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: S.discardWorkout,
            onPressed: () async {
              final navigator = Navigator.of(context);
              await gym.discardWorkout();
              navigator.pop();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Timers stay pinned here; only the exercise list scrolls, so the
          // rest countdown is always in view.
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, 0),
            child: Column(
              children: [
                ElapsedTimer(startedAt: workout.startedAt),
                const SizedBox(height: Gap.m),
                RestTimer(key: _timerKey),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(Gap.l),
              children: [
                if (gym.activeExerciseIds.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(child: Text(S.noExercisesInWorkout)),
                  ),
                const SizedBox(height: Gap.m),
                for (final id in gym.activeExerciseIds) ...[
                  _exerciseCard(gym, id),
                  const SizedBox(height: Gap.m),
                ],
                OutlinedButton.icon(
                  icon: const Icon(Icons.add),
                  label: Text(S.addToWorkout),
                  onPressed: _pickExercise,
                ),
                const SizedBox(height: Gap.l),
                FilledButton(
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    await gym.finishWorkout();
                    navigator.pop();
                  },
                  child: Text(S.finishWorkout),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pickExercise() {
    final gym = context.read<GymState>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (pickContext) => Scaffold(
          appBar: AppBar(title: Text(S.exercises)),
          body: ExerciseLibraryScreen(
            onPick: (e) async {
              final navigator = Navigator.of(pickContext);
              await gym.addSetFor(e.id!);
              navigator.pop();
            },
          ),
        ),
      ),
    );
  }

  String? _previousText(GymState gym, int exerciseId, int index) {
    final previous = gym.previousSets[exerciseId];
    if (previous == null || index >= previous.length) return null;
    final set = previous[index];
    if (set.weightKg == 0 && set.reps == 0) return null;
    final weight = set.weightKg == set.weightKg.roundToDouble()
        ? set.weightKg.round().toString()
        : set.weightKg.toString();
    return '$weight ${S.kgCol} × ${set.reps}';
  }

  /// The hint under the exercise name: "Suggested next: 85 kg x 10".
  String _suggestionText(ProgressionSuggestion suggestion) {
    if (!suggestion.addsWeight) {
      return '${S.suggestNext}: ${suggestion.reps} ${S.repsCol}';
    }
    final weight = suggestion.weightKg == suggestion.weightKg.roundToDouble()
        ? suggestion.weightKg.round().toString()
        : suggestion.weightKg.toString();
    return '${S.suggestNext}: $weight ${S.kgCol} × ${suggestion.reps}';
  }

  Widget _exerciseCard(GymState gym, int exerciseId) {
    final theme = Theme.of(context);
    final exercise = gym.exerciseFor(exerciseId);
    final sets = gym.setsFor(exerciseId);
    final suggestion = gym.suggestionFor(exerciseId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: exercise == null
                        ? null
                        : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  ExerciseDetailScreen(exercise: exercise),
                            ),
                          ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              exercise == null ? '' : exerciseName(exercise),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: Gap.xs),
                          Icon(
                            Icons.info_outline,
                            size: 16,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (gym.supersetGroupFor(exerciseId) != null)
                  Chip(
                    avatar: const Icon(Icons.link, size: 16),
                    label: Text(
                      '${S.t('supersetLabel')} ${gym.supersetGroupFor(exerciseId)}',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            if (suggestion != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => gym.applySuggestion(exerciseId, suggestion),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.trending_up,
                          size: 16,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _suggestionText(suggestion),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            for (var i = 0; i < sets.length; i++)
              SetRow(
                key: ValueKey('set-${sets[i].id}'),
                index: i,
                set: sets[i],
                previous: _previousText(gym, exerciseId, i),
                onChanged: gym.updateSet,
                onDelete: () => gym.deleteSet(sets[i].id!),
                onDone: () => _timerKey.currentState?.startTimer(),
              ),
            TextButton(
              onPressed: () => gym.addSetFor(exerciseId),
              child: Text(S.addSet),
            ),
          ],
        ),
      ),
    );
  }
}
