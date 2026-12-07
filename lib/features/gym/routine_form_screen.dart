import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'exercise_detail_screen.dart';
import 'exercise_library_screen.dart';

/// Creates a new routine or edits an existing one.
///
/// One card per exercise: the name gets the full width, the sets and reps sit
/// in a tappable chip, and the row keeps only a drag handle and one menu.
class RoutineFormScreen extends StatefulWidget {
  const RoutineFormScreen({super.key, this.routine});

  final Routine? routine;

  @override
  State<RoutineFormScreen> createState() => _RoutineFormScreenState();
}

class _RoutineFormScreenState extends State<RoutineFormScreen> {
  late final TextEditingController _name;
  final List<RoutineExercise> _items = [];

  bool get _isEditing => widget.routine != null;

  @override
  void initState() {
    super.initState();
    final routine = widget.routine;
    _name = TextEditingController(text: routine?.name ?? '');
    if (routine != null) _items.addAll(routine.items);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pick() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (pickContext) => Scaffold(
        appBar: AppBar(title: Text(S.exercises)),
        body: ExerciseLibraryScreen(onPick: (e) {
          setState(() => _items.add(RoutineExercise(
              routineId: widget.routine?.id ?? 0,
              exerciseId: e.id!,
              orderIndex: _items.length,
              exercise: e)));
          Navigator.pop(pickContext);
        }),
      ),
    ));
  }

  Future<void> _save() async {
    final gym = context.read<GymState>();
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    if (name.isEmpty || _items.isEmpty) return;
    // A superset needs at least two members.
    final counts = <int, int>{};
    for (final i in _items) {
      if (i.supersetGroup != null) {
        counts[i.supersetGroup!] = (counts[i.supersetGroup!] ?? 0) + 1;
      }
    }
    for (var i = 0; i < _items.length; i++) {
      final g = _items[i].supersetGroup;
      if (g != null && (counts[g] ?? 0) < 2) {
        _items[i] = _items[i].copyWith(clearSuperset: true);
      }
    }
    if (_isEditing) {
      await gym.saveRoutine(widget.routine!.id!, name, _items);
    } else {
      await gym.createRoutine(name, _items);
    }
    navigator.pop();
  }

  void _toggleSuperset(int i) {
    setState(() {
      if (_items[i].supersetGroup != null) {
        _items[i] = _items[i].copyWith(clearSuperset: true);
      } else if (i + 1 < _items.length) {
        var g = 0;
        for (final it in _items) {
          if ((it.supersetGroup ?? 0) > g) g = it.supersetGroup!;
        }
        g += 1;
        _items[i] = _items[i].copyWith(supersetGroup: g);
        _items[i + 1] = _items[i + 1].copyWith(supersetGroup: g);
      }
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      if (newIndex > oldIndex) newIndex -= 1;
      final item = _items.removeAt(oldIndex);
      _items.insert(newIndex, item);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? S.editRoutine : S.newRoutine)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xl),
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: S.routineName),
          ),
          const SizedBox(height: Gap.l),
          SectionHeader(
            S.t('routineExercisesCount').replaceAll('{n}', '${_items.length}'),
            trailing: _items.length < 2
                ? null
                : Text(S.t('routineDragHint'),
                    style: theme.textTheme.labelSmall),
          ),
          if (_items.isEmpty)
            EmptyState(
                icon: Icons.fitness_center, text: S.t('routineNoExercises'))
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: _items.length,
              onReorder: _reorder,
              itemBuilder: (context, i) => Padding(
                key: ObjectKey(_items[i]),
                padding: const EdgeInsets.only(bottom: Gap.s),
                child: _card(context, i),
              ),
            ),
          const SizedBox(height: Gap.m),
          OutlinedButton.icon(
            onPressed: _pick,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              side: BorderSide(color: theme.colorScheme.primary),
            ),
            icon: const Icon(Icons.add),
            label: Text(S.addExercise),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _save, child: Text(S.save)),
        ),
      ),
    );
  }

  Widget _card(BuildContext context, int i) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final item = _items[i];
    final superset = item.supersetGroup;
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.s, Gap.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: Gap.xs),
                Text(
                  item.exercise == null ? '' : exerciseName(item.exercise!),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: Gap.s),
                Wrap(
                  spacing: Gap.s,
                  runSpacing: Gap.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _TargetChip(
                      label: '${item.targetSets} × ${item.targetReps}',
                      onTap: () => _editTargets(i),
                    ),
                    if (item.exercise != null)
                      Text(
                        '${S.muscle(item.exercise!.muscleGroup)}'
                        '${(equipmentLabel(item.exercise!.equipment).isEmpty || equipmentLabel(item.exercise!.equipment) == '-') ? '' : ' · ${equipmentLabel(item.exercise!.equipment)}'}',
                        style: theme.textTheme.bodySmall,
                      ),
                    if (superset != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: Gap.s, vertical: 3),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${S.t('supersetLabel')} $superset',
                          style: theme.textTheme.labelSmall
                              ?.copyWith(color: scheme.onPrimaryContainer),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Gap.xs),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            tooltip: '',
            onSelected: (value) {
              switch (value) {
                case 'guide':
                  Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) =>
                          ExerciseDetailScreen(exercise: item.exercise!)));
                case 'superset':
                  _toggleSuperset(i);
                case 'delete':
                  setState(() => _items.removeAt(i));
              }
            },
            itemBuilder: (context) => [
              if (item.exercise != null)
                PopupMenuItem(
                  value: 'guide',
                  child: Text(S.t('routineMenuGuide')),
                ),
              PopupMenuItem(
                value: 'superset',
                enabled: !(superset == null && i == _items.length - 1),
                child: Text(superset != null
                    ? S.t('unlinkSuperset')
                    : S.t('linkSuperset')),
              ),
              PopupMenuItem(value: 'delete', child: Text(S.delete)),
            ],
          ),
          ReorderableDragStartListener(
            index: i,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.s),
              child: Icon(Icons.drag_handle,
                  color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editTargets(int i) async {
    var sets = _items[i].targetSets;
    var reps = _items[i].targetReps;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocal) => AlertDialog(
          title: Text(_items[i].exercise == null
              ? ''
              : exerciseName(_items[i].exercise!)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _stepper(S.targetSets, sets, (v) => setLocal(() => sets = v)),
              _stepper(S.targetReps, reps, (v) => setLocal(() => reps = v)),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () {
                final old = _items[i];
                setState(() => _items[i] = RoutineExercise(
                    routineId: old.routineId,
                    exerciseId: old.exerciseId,
                    orderIndex: old.orderIndex,
                    targetSets: sets,
                    targetReps: reps,
                    supersetGroup: old.supersetGroup,
                    exercise: old.exercise));
                Navigator.pop(dialogContext);
              },
              child: Text(S.done),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepper(String label, int value, void Function(int) onChanged) =>
      Row(
        children: [
          Expanded(child: Text(label)),
          IconButton(
              icon: const Icon(Icons.remove),
              onPressed: value > 1 ? () => onChanged(value - 1) : null),
          SizedBox(
            width: 32,
            child: NumText('$value',
                style: Theme.of(context).textTheme.titleMedium,
                maxLines: 1),
          ),
          IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => onChanged(value + 1)),
        ],
      );
}

/// The "2 × 12" chip that opens the sets/reps editor.
class _TargetChip extends StatelessWidget {
  const _TargetChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.tune, size: 14, color: scheme.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(label,
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: scheme.onSurface, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}
