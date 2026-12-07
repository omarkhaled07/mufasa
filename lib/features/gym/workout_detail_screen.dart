import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/date_utils.dart';
import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';
import '../../widgets/set_row.dart';
import 'exercise_detail_screen.dart';
import 'exercise_library_screen.dart';

/// One past workout: every exercise, its sets, volume and duration, editable.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({super.key, required this.workoutId});

  final int workoutId;

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  Workout? _workout;
  List<WorkoutSet> _sets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final gym = context.read<GymState>();
    final workout = await gym.workoutById(widget.workoutId);
    final sets = await gym.setsOfWorkout(widget.workoutId);
    if (!mounted) return;
    setState(() {
      _workout = workout;
      _sets = sets;
      _loading = false;
    });
  }

  List<int> get _exerciseIds {
    final ids = <int>[];
    for (final s in _sets) {
      if (!ids.contains(s.exerciseId)) ids.add(s.exerciseId);
    }
    return ids;
  }

  List<WorkoutSet> _setsFor(int exerciseId) =>
      _sets.where((s) => s.exerciseId == exerciseId).toList();

  double get _volume => _sets.fold(0, (sum, s) => sum + s.weightKg * s.reps);

  Future<void> _saveSet(WorkoutSet set) async {
    await context.read<GymState>().saveSet(set);
    await _reload();
  }

  Future<void> _deleteSet(WorkoutSet set) async {
    await context.read<GymState>().removeSet(set.id!);
    await _reload();
  }

  Future<void> _addSet(int exerciseId) async {
    final gym = context.read<GymState>();
    final count = _setsFor(exerciseId).length;
    await gym.addSetTo(WorkoutSet(
      workoutId: widget.workoutId,
      exerciseId: exerciseId,
      setIndex: count,
    ));
    await _reload();
  }

  Future<void> _addExercise() async {
    final gym = context.read<GymState>();
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (pickContext) => Scaffold(
        appBar: AppBar(title: Text(S.exercises)),
        body: ExerciseLibraryScreen(onPick: (e) async {
          final navigator = Navigator.of(pickContext);
          await gym.addSetTo(WorkoutSet(
            workoutId: widget.workoutId,
            exerciseId: e.id!,
            setIndex: 0,
          ));
          navigator.pop();
        }),
      ),
    ));
    await _reload();
  }

  Future<void> _editDate() async {
    final workout = _workout;
    if (workout == null) return;
    final current = DateTime.tryParse(workout.date) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null || !mounted) return;
    await context
        .read<GymState>()
        .saveWorkout(workout.copyWith(date: dateKey(picked)));
    await _reload();
  }

  Future<void> _editNotes() async {
    final workout = _workout;
    if (workout == null) return;
    final controller = TextEditingController(text: workout.notes ?? '');
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.notes),
        content: TextField(
          controller: controller,
          maxLines: 4,
          autofocus: true,
          decoration: InputDecoration(hintText: S.addNote),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(S.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: Text(S.save)),
        ],
      ),
    );
    controller.dispose();
    if (saved == null || !mounted) return;
    await context.read<GymState>().saveWorkout(workout.copyWith(notes: saved));
    await _reload();
  }

  Future<void> _deleteWorkout() async {
    final gym = context.read<GymState>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.deleteWorkout),
        content: Text(S.deleteWorkoutBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(S.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(S.delete)),
        ],
      ),
    );
    if (confirmed != true) return;
    await gym.deleteWorkout(widget.workoutId);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final workout = _workout;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(S.workoutDetail),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _deleteWorkout,
          ),
        ],
      ),
      body: _loading || workout == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(workout.name, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.event,
                              size: 16, color: theme.colorScheme.primary),
                          const SizedBox(width: 6),
                          Text(workout.date),
                          IconButton(
                            icon: const Icon(Icons.edit, size: 16),
                            onPressed: _editDate,
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      Text(
                          '${S.durationLabel}: ${workout.duration.inMinutes} ${S.minutesShort}'),
                      const SizedBox(height: 4),
                      Text('${S.volumeLabel}: ${_volume.round()} ${S.kgCol}'),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: _editNotes,
                        child: Row(
                          children: [
                            Icon(Icons.notes,
                                size: 16, color: theme.colorScheme.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                (workout.notes == null || workout.notes!.isEmpty)
                                    ? S.addNote
                                    : workout.notes!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final exerciseId in _exerciseIds)
                  _exerciseCard(context, exerciseId),
                OutlinedButton.icon(
                  onPressed: _addExercise,
                  icon: const Icon(Icons.add),
                  label: Text(S.addToWorkout),
                ),
              ],
            ),
    );
  }

  Widget _exerciseCard(BuildContext context, int exerciseId) {
    final gym = context.watch<GymState>();
    final exercise = gym.exerciseFor(exerciseId);
    final sets = _setsFor(exerciseId);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: exercise == null
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => ExerciseDetailScreen(exercise: exercise))),
              child: Row(
                children: [
                  Expanded(
                    child: Text(exercise == null ? '' : exerciseName(exercise),
                        style: Theme.of(context).textTheme.titleMedium),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < sets.length; i++)
              SetRow(
                key: ValueKey('set-${sets[i].id}'),
                index: i,
                set: sets[i],
                showDone: false,
                onChanged: _saveSet,
                onDelete: () => _deleteSet(sets[i]),
              ),
            TextButton(
                onPressed: () => _addSet(exerciseId), child: Text(S.addSet)),
          ],
        ),
      ),
    );
  }
}
