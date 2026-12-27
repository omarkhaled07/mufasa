import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/date_utils.dart';
import '../../data/meal_plan.dart';
import '../../data/plan_foods.dart';
import '../../data/shift.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'shift_editor_screen.dart';

/// Shift mode: pick a shift per day, and see the day the app builds from it -
/// wake, meal windows, sleep - with the meals planned inside the app's own
/// calorie and protein target.
class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final plan = context.watch<PlanState>();
    final day = plan.day;
    final timeline = plan.timelineFor(day);
    final meals = plan.mealsFor(day);

    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('planTitle')),
        actions: [
          IconButton(
            tooltip: S.t('shiftSettingsTitle'),
            icon: const Icon(Icons.tune),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ShiftEditorScreen(),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xl),
        children: [
          _DayStrip(plan: plan),
          const SizedBox(height: Gap.m),
          _ShiftPicker(plan: plan, day: day),
          const SizedBox(height: Gap.l),
          _TimelineCard(timeline: timeline),
          const SizedBox(height: Gap.l),
          _TargetCard(meals: meals),
          for (final slot in meals.slots) ...[
            const SizedBox(height: Gap.l),
            _MealCard(plan: plan, day: day, slotPlan: slot),
          ],
          const SizedBox(height: Gap.l),
          Text(
            S.t('planFromLog'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.xs),
          Text(
            S.t('planSources'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Keeps a time range reading left to right inside an Arabic paragraph, so
/// "22:30 - 23:30" does not flip to "23:30 - 22:30".
String _ltr(String s) => '\u202A$s\u202C';

String _hm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// His name for the shift when he gave it one, otherwise the shipped label.
String shiftName(ShiftDef s) {
  if (s.hasOwnName) return s.name;
  return switch (s.id) {
    'morning' => S.t('planMorning'),
    'evening' => S.t('planEvening'),
    'night' => S.t('planNight'),
    _ => S.t('planShift'),
  };
}

IconData shiftIcon(ShiftDef? s) => switch (s?.id) {
  'morning' => Icons.wb_sunny_outlined,
  'evening' => Icons.wb_twilight,
  'night' => Icons.nightlight_round,
  null => Icons.weekend_outlined,
  _ => Icons.schedule,
};

String shiftClock(ShiftDef s) => '${hmOf(s.startMin)}-${hmOf(s.endMin)}';

String hmOf(int minutes) {
  final m = minutes % (24 * 60);
  return '${(m ~/ 60).toString().padLeft(2, '0')}:'
      '${(m % 60).toString().padLeft(2, '0')}';
}

String _slotLabel(MealSlot slot, bool off) => switch (slot) {
  MealSlot.main => S.t(off ? 'planMainOff' : 'planMain'),
  MealSlot.snack => S.t(off ? 'planSnackOff' : 'planSnack'),
  MealSlot.light => S.t(off ? 'planLightOff' : 'planLight'),
};

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.plan});

  final PlanState plan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = dayOnly(DateTime.now());
    final days = [
      for (var i = -7; i <= 6; i++) today.add(Duration(days: i)),
    ];
    return SizedBox(
      height: 74,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (final d in days)
            Builder(
              builder: (context) {
                final selected = dateKey(d) == dateKey(plan.day);
                final shift = plan.shiftFor(d);
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => plan.setDay(d),
                  child: Container(
                    width: 50,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: selected
                          ? theme.colorScheme.primaryContainer
                          : theme.colorScheme.surfaceContainerLow,
                      border: Border.all(
                        color: selected
                            ? theme.colorScheme.primary.withValues(alpha: 0.5)
                            : theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(S.t('wd${d.weekday}'),
                            style: theme.textTheme.labelSmall),
                        Text('${d.day}', style: theme.textTheme.titleSmall),
                        Icon(
                          shiftIcon(shift),
                          size: 15,
                          color: plan.hasShift(d)
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _ShiftPicker extends StatelessWidget {
  const _ShiftPicker({required this.plan, required this.day});

  final PlanState plan;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final current = plan.shiftIdFor(day);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.t('planPickShift'),
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: Gap.m),
          Wrap(
            spacing: Gap.s,
            runSpacing: Gap.s,
            children: [
              for (final s in plan.shiftList)
                ChoiceChip(
                  avatar: Icon(shiftIcon(s), size: 16),
                  label: Text('${shiftName(s)} · ${_ltr(shiftClock(s))}'),
                  selected: current == s.id,
                  onSelected: (_) => plan.setShift(day, s.id),
                ),
              ChoiceChip(
                avatar: const Icon(Icons.weekend_outlined, size: 16),
                label: Text(S.t('planOff')),
                selected: current == null,
                onSelected: (_) => plan.setShift(day, null),
              ),
            ],
          ),
          if (plan.shiftList.isEmpty) ...[
            const SizedBox(height: Gap.s),
            Text(S.t('shiftNoneYet'),
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.timeline});

  final DayTimeline timeline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final off = !timeline.isWorkingShift;
    final rows = <(IconData, String, String)>[
      (Icons.alarm, S.t('planWake'), _hm(timeline.wake)),
      if (!off)
        (
          Icons.work_outline,
          S.t('planShiftStart'),
          _hm(timeline.shiftStart!),
        ),
      for (final w in timeline.windows)
        if (w.slot != MealSlot.light)
          (
            switch (w.slot) {
              MealSlot.main => Icons.restaurant,
              MealSlot.snack => Icons.egg_alt_outlined,
              MealSlot.light => Icons.night_shelter_outlined,
            },
            _slotLabel(w.slot, off),
            _ltr('${_hm(w.start)} - ${_hm(w.end)}'),
          ),
      if (!off)
        (Icons.work_off_outlined, S.t('planShiftEnd'), _hm(timeline.shiftEnd!)),
      for (final w in timeline.windows)
        if (w.slot == MealSlot.light)
          (
            Icons.night_shelter_outlined,
            _slotLabel(w.slot, off),
            _ltr('${_hm(w.start)} - ${_hm(w.end)}'),
          ),
      (Icons.bedtime_outlined, S.t('planSleep'), _hm(timeline.sleep)),
      (Icons.coffee_outlined, S.t('planCaffeine'), _hm(timeline.caffeineCutoff)),
    ];

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            S.t('planDayStarts').replaceAll('{t}', _hm(timeline.wake)),
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: Gap.s),
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(r.$1, size: 17, color: theme.colorScheme.primary),
                  const SizedBox(width: Gap.s),
                  Expanded(
                    child: Text(r.$2, style: theme.textTheme.bodyMedium),
                  ),
                  Text(r.$3, style: AppTheme.num(theme.textTheme.titleSmall)),
                ],
              ),
            ),
          const SizedBox(height: Gap.s),
          Text(
            '${S.t('planSleepNote')} · ${S.t('planCaffeineNote')}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.meals});

  final DayMeals meals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = meals.timeline;
    final bonus = (t.targetKcal - t.baseKcal).round();
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(S.t('planTarget'),
                    style: theme.textTheme.titleSmall),
              ),
              NumText('${t.targetKcal.round()}',
                  style: theme.textTheme.titleLarge),
              const SizedBox(width: 4),
              Text(S.kcal, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 2),
          Text(S.t('planTargetHint'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              )),
          if (bonus != 0) ...[
            const SizedBox(height: Gap.xs),
            Text(
              S.t('planShiftBonus').replaceAll(
                '{p}',
                '${t.baseKcal <= 0 ? 0 : (bonus / t.baseKcal * 100).round()}',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
          const SizedBox(height: Gap.m),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _stat(context, '${meals.plannedKcal.round()}', S.kcal),
              _stat(context, '${meals.plannedProtein.round()}', S.protein),
              _stat(context, '${meals.plannedCarbs.round()}', S.carbs),
              _stat(context, '${meals.plannedFat.round()}', S.fat),
            ],
          ),
          const SizedBox(height: Gap.s),
          Text(
            '${S.t('planFree')}: ${meals.freeKcal.round()} ${S.kcal}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String value, String label) => Column(
    children: [
      NumText(value, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 2),
      Text(label, style: Theme.of(context).textTheme.bodySmall),
    ],
  );
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.plan,
    required this.day,
    required this.slotPlan,
  });

  final PlanState plan;
  final DateTime day;
  final SlotPlan slotPlan;

  String _name(PlannedMeal meal) {
    final names = [
      for (final i in meal.items)
        PlanFoods.byId[i.foodId]?.name(S.isAr) ?? i.foodId,
    ];
    return names.join(' · ');
  }

  String _portions(PlannedMeal meal) => [
    for (final i in meal.items)
      '${PlanFoods.byId[i.foodId]?.name(S.isAr) ?? i.foodId} ${i.grams.round()} g',
  ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meal = slotPlan.meal;
    final off = !plan.timelineFor(day).isWorkingShift;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_slotLabel(slotPlan.slot, off)} · '
                  '${_ltr('${_hm(slotPlan.window.start)}-${_hm(slotPlan.window.end)}')}',
                  style: theme.textTheme.titleSmall,
                ),
              ),
              NumText('${meal.kcal.round()}',
                  style: theme.textTheme.titleMedium),
              const SizedBox(width: 4),
              Text(S.kcal, style: theme.textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: Gap.xs),
          Text(_name(meal), style: theme.textTheme.bodyMedium),
          const SizedBox(height: 2),
          Text(
            _portions(meal),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.s),
          Row(
            children: [
              Text(
                '${S.protein} ${meal.protein.round()} · ${S.carbs} ${meal.carbs.round()} · ${S.fat} ${meal.fat.round()}',
                style: theme.textTheme.bodySmall,
              ),
              const Spacer(),
              if (slotPlan.hasAlternatives)
                TextButton.icon(
                  onPressed: () => _showSwap(context),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: Text(S.t('planSwap')),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _showSwap(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(Gap.l, 0, Gap.l, Gap.l),
          children: [
            Text(
              '${_slotLabel(slotPlan.slot, !plan.timelineFor(day).isWorkingShift)} · '
              '${S.t('planAlternatives')}',
              style: Theme.of(sheetContext).textTheme.titleSmall,
            ),
            const SizedBox(height: Gap.s),
            for (final m in [slotPlan.meal, ...slotPlan.alternatives])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_name(m)),
                subtitle: Text(
                  '${m.kcal.round()} ${S.kcal} · ${S.protein} ${m.protein.round()} g',
                ),
                trailing: m.optionId == slotPlan.meal.optionId
                    ? Icon(Icons.check, color: Theme.of(sheetContext).colorScheme.primary)
                    : null,
                onTap: () {
                  Navigator.pop(sheetContext);
                  plan.choose(day, slotPlan.slot, m.optionId);
                },
              ),
            if (plan.choices[dateKey(day)]?.containsKey(slotPlan.slot) ?? false)
              TextButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  plan.clearChoice(day, slotPlan.slot);
                },
                child: Text(S.t('planResetSwap')),
              ),
          ],
        ),
      ),
    );
  }
}
