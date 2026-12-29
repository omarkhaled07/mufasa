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
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({super.key, this.onPick});

  final void Function(Exercise exercise)? onPick;

  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  /// Show only what he can do at home: bodyweight and furniture.
  bool _homeOnly = false;

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymState>();
    String? lastGroup;
    final children = <Widget>[];
    final list = _homeOnly
        ? gym.exercises.where((e) => e.equipment == 'bodyweight').toList()
        : gym.exercises;
    for (final e in list) {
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
        trailing: widget.onPick == null
            ? const Icon(Icons.chevron_right)
            : null,
        onTap: widget.onPick == null
            ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ExerciseDetailScreen(exercise: e)))
            : () => widget.onPick!(e),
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.l),
            child: Row(
              children: [
                FilterChip(
                  avatar: const Icon(Icons.home_outlined, size: 16),
                  label: Text(S.t('homeOnly')),
                  selected: _homeOnly,
                  onSelected: (v) => setState(() => _homeOnly = v),
                ),
                if (_homeOnly) ...[
                  const SizedBox(width: Gap.s),
                  Expanded(
                    child: Text(
                      S.t('homeOnlyHint'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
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
