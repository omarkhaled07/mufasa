import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/date_utils.dart';
import '../../data/shift.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../plan/plan_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final food = context.watch<FoodState>();
    final gym = context.watch<GymState>();
    final goals = context.watch<SettingsState>().settings;
    final adaptive = context.watch<AdaptiveState>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final now = DateTime.now();
    final todayGoal = goals.calorieGoalFor(now);
    final left = todayGoal - food.calories;
    final ratio =
        todayGoal <= 0 ? 0.0 : (food.calories / todayGoal).clamp(0.0, 1.0);
    final monday = dateKey(
        dayOnly(now).subtract(Duration(days: now.weekday - DateTime.monday)));
    final showDeload =
        gym.weekStreak >= 6 && goals.deloadDismissedWeek != monday;
    final last = gym.history.isEmpty ? null : gym.history.first;
    final burn = goals.adaptiveEnabled && (adaptive.result?.ready ?? false)
        ? adaptive.result?.expenditure
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xl),
      children: [
        if (showDeload) ...[
          SectionCard(
            child: Row(children: [
              Icon(Icons.battery_charging_full, color: scheme.primary),
              const SizedBox(width: Gap.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(S.t('deloadTitle'), style: theme.textTheme.titleSmall),
                    const SizedBox(height: Gap.xs),
                    Text(S.t('deloadBody').replaceAll('{n}', '${gym.weekStreak}'),
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => context
                    .read<SettingsState>()
                    .save(goals.copyWith(deloadDismissedWeek: monday)),
                child: Text(S.t('dismiss')),
              ),
            ]),
          ),
          const SizedBox(height: Gap.l),
        ],
        SectionCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                    child: Text(S.todaySummary,
                        style: theme.textTheme.titleMedium)),
                _DayTag(
                  label: goals.isTrainingDay(now)
                      ? S.t('trainingDayTag')
                      : S.t('restDayTag'),
                  active: goals.isTrainingDay(now),
                ),
              ]),
              const SizedBox(height: Gap.l),
              Row(children: [
                SizedBox(
                  width: 106,
                  height: 106,
                  child: Stack(alignment: Alignment.center, children: [
                    SizedBox(
                      width: 106,
                      height: 106,
                      child: CircularProgressIndicator(
                        value: ratio,
                        strokeWidth: 9,
                        backgroundColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                    Column(mainAxisSize: MainAxisSize.min, children: [
                      NumText('${left.round()}',
                          style: theme.textTheme.headlineSmall),
                      Text(S.caloriesLeft, style: theme.textTheme.labelSmall),
                    ]),
                  ]),
                ),
                const SizedBox(width: Gap.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          NumText('${food.calories.round()}',
                              style: theme.textTheme.titleLarge),
                          const SizedBox(width: 4),
                          Text(S.kcal, style: theme.textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        S.t('ofGoal').replaceAll('{x}', fmtInt(todayGoal)),
                        style: theme.textTheme.labelSmall,
                      ),
                      if (burn != null) ...[
                        const SizedBox(height: Gap.m),
                        Row(children: [
                          Icon(Icons.local_fire_department_outlined,
                              size: 15, color: scheme.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              S.t('adaptiveBurnShort')
                                  .replaceAll('{x}', fmtInt(burn)),
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ]),
                      ],
                    ],
                  ),
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: Gap.l),
        SectionCard(
          child: Column(
            children: [
              MacroBar(
                  label: S.protein,
                  value: food.protein,
                  goal: goals.proteinGoal,
                  color: AppTheme.protein(theme.brightness)),
              const SizedBox(height: Gap.l),
              MacroBar(
                  label: S.carbs,
                  value: food.carbs,
                  goal: goals.carbsGoal,
                  color: AppTheme.carb(theme.brightness)),
              const SizedBox(height: Gap.l),
              MacroBar(
                  label: S.fat,
                  value: food.fat,
                  goal: goals.fatGoal,
                  color: AppTheme.fat(theme.brightness)),
            ],
          ),
        ),
        const SizedBox(height: Gap.l),
        const _ShiftCard(),
        SectionHeader(S.lastWorkout),
        SectionCard(
          child: last == null
              ? Row(children: [
                  Icon(Icons.fitness_center, color: scheme.onSurfaceVariant),
                  const SizedBox(width: Gap.m),
                  Expanded(
                      child: Text(S.noWorkoutsYet,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant))),
                ])
              : Row(
                  children: [
                    Icon(Icons.fitness_center, color: scheme.primary),
                    const SizedBox(width: Gap.m),
                    Expanded(
                        child: Text(last.name,
                            style: theme.textTheme.titleSmall)),
                    Text(last.date, style: theme.textTheme.bodySmall),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Small "training day" / "rest day" pill.
class _DayTag extends StatelessWidget {
  const _DayTag({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:
            active ? scheme.primaryContainer : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color:
                  active ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}


/// Today's shift and the meal it puts next, with the way into the full day.
class _ShiftCard extends StatelessWidget {
  const _ShiftCard();

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<PlanState>();
    final theme = Theme.of(context);
    final today = dayOnly(DateTime.now());
    final timeline = plan.timelineFor(today);
    final next = timeline.windows.first;
    final label = switch (timeline.shift) {
      ShiftType.morning => S.t('planMorning'),
      ShiftType.evening => S.t('planEvening'),
      ShiftType.night => S.t('planNight'),
      ShiftType.off => S.t('planOff'),
    };
    final slotLabel = switch (next.slot) {
      MealSlot.main => S.t(timeline.isWorkingShift ? 'planMain' : 'planMainOff'),
      MealSlot.snack =>
        S.t(timeline.isWorkingShift ? 'planSnack' : 'planSnackOff'),
      MealSlot.light =>
        S.t(timeline.isWorkingShift ? 'planLight' : 'planLightOff'),
    };
    return SectionCard(
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const PlanScreen()),
        ),
        child: Row(
          children: [
            Icon(Icons.schedule, color: theme.colorScheme.primary),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(S.t('planTitle'), style: theme.textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    plan.hasShift(today)
                        ? '$label · $slotLabel '
                              '${next.start.hour.toString().padLeft(2, '0')}:'
                              '${next.start.minute.toString().padLeft(2, '0')}'
                        : S.t('planNoShift'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}
