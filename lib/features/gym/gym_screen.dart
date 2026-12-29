import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'active_workout_screen.dart';
import 'exercise_library_screen.dart';
import 'home_card.dart';
import 'routine_form_screen.dart';
import 'workout_detail_screen.dart';

class GymScreen extends StatelessWidget {
  const GymScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          TabBar(tabs: [
            Tab(text: S.routines),
            Tab(text: S.exercises),
            Tab(text: S.history),
          ]),
          const Expanded(
            child: TabBarView(children: [
              _RoutinesTab(),
              ExerciseLibraryScreen(),
              _HistoryTab(),
            ]),
          ),
        ],
      ),
    );
  }
}

void openActiveWorkout(BuildContext context) {
  Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const ActiveWorkoutScreen()));
}

class _RoutinesTab extends StatelessWidget {
  const _RoutinesTab();

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymState>();
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.l, Gap.l, 96),
        children: [
          if (gym.hasActiveWorkout)
            Card(
              child: ListTile(
                leading: const Icon(Icons.timer),
                title: Text(S.workoutOngoing),
                subtitle: Text(gym.active!.name),
                onTap: () => openActiveWorkout(context),
              ),
            )
          else
            FilledButton.icon(
              onPressed: () async {
                await gym.startWorkout(name: S.activeWorkout);
                if (context.mounted) openActiveWorkout(context);
              },
              icon: const Icon(Icons.play_arrow),
              label: Text(S.startEmptyWorkout),
            ),
          if (!gym.hasActiveWorkout && gym.history.isNotEmpty) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                await gym.repeatLastWorkout();
                if (context.mounted) openActiveWorkout(context);
              },
              icon: const Icon(Icons.replay),
              label: Text('${S.t('repeatLast')} (${gym.history.first.name})'),
            ),
          ],
          const SizedBox(height: Gap.l),
          const HomeCard(),
          const SizedBox(height: Gap.l),
          if (gym.routines.isEmpty)
            EmptyState(icon: Icons.list_alt_rounded, text: S.newRoutine),
          for (final Routine r in gym.routines)
            Padding(
              padding: const EdgeInsets.only(bottom: Gap.s),
              child: Card(
              child: ListTile(
                title: Text(routineName(r)),
                subtitle: Text(
                  '${r.items.length} ${S.exercises} · '
                  '${r.items.map((i) => i.exercise == null ? '' : exerciseName(i.exercise!)).where((s) => s.isNotEmpty).take(3).join('، ')}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => RoutineFormScreen(routine: r))),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) async {
                    switch (value) {
                      case 'start':
                        if (gym.hasActiveWorkout) {
                          openActiveWorkout(context);
                          return;
                        }
                        await gym.startWorkout(
                            name: routineName(r),
                            routineId: r.id,
                            prefillFrom: r.items);
                        if (context.mounted) openActiveWorkout(context);
                      case 'edit':
                        Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => RoutineFormScreen(routine: r)));
                      case 'duplicate':
                        await gym.duplicateRoutine(r.id!);
                      case 'delete':
                        await gym.deleteRoutine(r.id!);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'start', child: Text(S.startThisRoutine)),
                    PopupMenuItem(value: 'edit', child: Text(S.editRoutine)),
                    PopupMenuItem(
                        value: 'duplicate', child: Text(S.duplicateRoutine)),
                    PopupMenuItem(value: 'delete', child: Text(S.delete)),
                  ],
                ),
              ),
            ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => const RoutineFormScreen())),
        icon: const Icon(Icons.add),
        label: Text(S.newRoutine),
      ),
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymState>();
    if (gym.history.isEmpty) {
      return Center(
          child: EmptyState(icon: Icons.history_rounded, text: S.emptyHistory));
    }
    return ListView(
      padding: const EdgeInsets.all(Gap.l),
      children: [
        for (final w in gym.history)
          Padding(
            padding: const EdgeInsets.only(bottom: Gap.s),
            child: Card(
              child: ListTile(
                leading: Icon(Icons.fitness_center,
                    color: Theme.of(context).colorScheme.primary),
                title: Text(w.name),
                subtitle: Text(
                    '${w.date} · ${w.duration.inMinutes} ${S.minutesShort}'
                    '${(w.notes ?? '').isEmpty ? '' : ' · ${w.notes}'}',
                    style: Theme.of(context).textTheme.bodySmall),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => WorkoutDetailScreen(workoutId: w.id!))),
              ),
            ),
          ),
      ],
    );
  }
}
