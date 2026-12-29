import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/arnold_program.dart';
import '../../data/date_utils.dart';
import '../../data/home_program.dart';
import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'gym_screen.dart';

/// Home mode: today's session from the home program, worked out from his shift
/// and from what he has already trained, with one tap to start it.
class HomeCard extends StatelessWidget {
  const HomeCard({super.key});

  @override
  Widget build(BuildContext context) {
    final gym = context.watch<GymState>();
    final plan = context.watch<PlanState>();
    final theme = Theme.of(context);

    final today = dayOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final shiftToday = plan.shiftFor(today);
    final shiftYesterday = plan.shiftFor(yesterday);

    final last = _lastHomeSession(gym);
    final rec = recommendHomeSession(
      nightShiftToday: shiftToday?.id == 'night',
      nightShiftYesterday: shiftYesterday?.id == 'night',
      trainedToday: gym.workoutDates.contains(dateKey(today)),
      lastSessionIndex: last.index,
      daysSinceLast: last.daysAgo,
    );
    final session = rec.session;
    final routine = session == null ? null : _routineFor(gym, session);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.home_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: Gap.s),
              Expanded(
                child: Text(S.t('homeTitle'),
                    style: theme.textTheme.titleSmall),
              ),
              if (session != null)
                Text(
                  '${session.items.length} ${S.exercises}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.s),
          Text(
            session == null
                ? S.t(rec.reason)
                : (S.isAr ? session.nameAr : session.nameEn),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 2),
          Text(
            session == null ? S.t('homeRestNote') : S.t(rec.reason),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.m),
          if (routine != null)
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  if (gym.hasActiveWorkout) {
                    openActiveWorkout(context);
                    return;
                  }
                  await gym.startWorkout(
                    name: routine.name,
                    routineId: routine.id,
                    prefillFrom: routine.items,
                  );
                  if (context.mounted) openActiveWorkout(context);
                },
                icon: const Icon(Icons.play_arrow),
                label: Text(S.t('homeStart')),
              ),
            ),
          const SizedBox(height: Gap.s),
          Text(
            S.t('homeProgramNote'),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Routine? _routineFor(GymState gym, SeedRoutine session) {
    for (final r in gym.routines) {
      if (r.name == session.nameEn) return r;
    }
    return null;
  }

  /// Index of the last home session he finished, and how long ago.
  ({int index, int daysAgo}) _lastHomeSession(GymState gym) {
    final names = {for (final s in HomeProgram.sessions) s.nameEn};
    for (final w in gym.history) {
      if (!names.contains(w.name)) continue;
      final idx = HomeProgram.sessions.indexWhere((s) => s.nameEn == w.name);
      final days = DateTime.parse(dateKey(DateTime.now()))
          .difference(DateTime.parse(w.date))
          .inDays;
      return (index: idx, daysAgo: days < 0 ? 0 : days);
    }
    return (index: -1, daysAgo: 999);
  }
}
