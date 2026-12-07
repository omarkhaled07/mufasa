import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import 'exercise_detail_screen.dart';
import 'exercise_edit_dialog.dart';

/// Searchable exercise list. When [onPick] is set, tapping returns the pick.
class ExerciseLibraryScreen extends StatelessWidget {
  const ExerciseLibraryScreen({super.key, this.onPick});

  final void Function(Exercise exercise)? onPick;

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymState>();
    String? lastGroup;
    final children = <Widget>[];
    for (final e in gym.exercises) {
      if (e.muscleGroup != lastGroup) {
        lastGroup = e.muscleGroup;
        children.add(Padding(
          padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.l, Gap.l, Gap.xs),
          child: Text(S.muscle(e.muscleGroup),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary)),
        ));
      }
      children.add(ListTile(
        title: Text(exerciseName(e)),
        subtitle: Text(
            '${S.isAr ? e.nameEn : e.nameAr} · ${equipmentLabel(e.equipment)}'),
        trailing: onPick == null ? const Icon(Icons.chevron_right) : null,
        onTap: onPick == null
            ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ExerciseDetailScreen(exercise: e)))
            : () => onPick!(e),
      ));
    }
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gap.l, Gap.m, Gap.l, Gap.xs),
            child: TextField(
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search), hintText: S.search),
              onChanged: gym.searchExercises,
            ),
          ),
          Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 88), children: children)),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _addDialog(BuildContext context) async {
    final gym = context.read<GymState>();
    final exercise = await showExerciseEditDialog(context);
    if (exercise == null) return;
    await gym.addExercise(exercise);
  }
}
