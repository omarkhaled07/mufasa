import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_strings.dart';
import '../../services/progress_photos.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'adaptive_card.dart';
import 'streak_calendar.dart';
import '../../data/checkin.dart';
import '../../data/progress_repository.dart';
import '../../data/week_review.dart';
import '../../data/date_utils.dart';
import 'exercise_trend_card.dart';
import 'photos_card.dart';
import 'coach_note_card.dart';

FlTitlesData _noTitles() => const FlTitlesData(
  topTitles: AxisTitles(),
  rightTitles: AxisTitles(),
  leftTitles: AxisTitles(),
  bottomTitles: AxisTitles(),
);

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final food = context.watch<FoodState>();
    final gym = context.watch<GymState>();
    final weights = context.watch<WeightState>();
    final progress = Provider.of<ProgressState?>(context);
    final settings = context.watch<SettingsState>().settings;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final goal = settings.calorieGoalFor(DateTime.now());
    final hasCal = food.last7.any((d) => d.calories > 0);
    final hasVol = gym.weeklyVolume.any((v) => v > 0);

    return ListView(
      padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xl),
      children: [
        if (checkInDue(lastWeek: settings.checkInWeek, now: DateTime.now()))
          const Padding(
            padding: EdgeInsets.only(bottom: Gap.m),
            child: _CheckInCard(),
          ),
        const Padding(
          padding: EdgeInsets.only(bottom: Gap.m),
          child: _WeekReviewCard(),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: Gap.m),
          child: CoachNoteCard(),
        ),
        const AdaptiveCard(),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: S.workoutsCount,
                value: '${gym.history.length}',
                icon: Icons.fitness_center,
              ),
            ),
            const SizedBox(width: Gap.m),
            Expanded(
              child: StatCard(
                label: S.kcal,
                value: '${food.calories.round()}',
                icon: Icons.local_fire_department_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.l),
        StreakCalendar(mealDays: food.mealDays, workoutDates: gym.workoutDates),
        const ExerciseTrendCard(),
        SectionHeader(S.volumeLast8Weeks),
        SectionCard(
          child: SizedBox(
            height: 170,
            child: !hasVol
                ? EmptyState(icon: Icons.bar_chart_rounded, text: S.noDataYet)
                : BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: _noTitles(),
                      barTouchData: BarTouchData(enabled: false),
                      barGroups: [
                        for (var i = 0; i < gym.weeklyVolume.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: gym.weeklyVolume[i],
                                color: scheme.primary,
                                width: 16,
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
          ),
        ),
        SectionHeader(S.t('weeklyMuscleSets')),
        SectionCard(
          child: gym.muscleSets.isEmpty
              ? Text(
                  S.noDataYet,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                )
              : Column(
                  children: [
                    for (final key in S.muscleKeys)
                      if ((gym.muscleSets[key] ?? 0) > 0)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 84,
                                child: Text(
                                  S.muscle(key),
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: LinearProgressIndicator(
                                    minHeight: 10,
                                    backgroundColor:
                                        scheme.surfaceContainerHighest,
                                    value: ((gym.muscleSets[key] ?? 0) / 20)
                                        .clamp(0.0, 1.0),
                                  ),
                                ),
                              ),
                              const SizedBox(width: Gap.m),
                              SizedBox(
                                width: 24,
                                child: Text(
                                  '${gym.muscleSets[key]}',
                                  textAlign: TextAlign.end,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
        ),
        SectionHeader(S.caloriesLast7Days),
        SectionCard(
          child: SizedBox(
            height: 170,
            child: !hasCal
                ? EmptyState(icon: Icons.show_chart_rounded, text: S.noDataYet)
                : LineChart(
                    LineChartData(
                      minY: 0,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: _noTitles(),
                      lineTouchData: const LineTouchData(enabled: false),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: goal,
                            color: scheme.onSurfaceVariant.withValues(
                              alpha: 0.5,
                            ),
                            strokeWidth: 1.5,
                            dashArray: [6, 5],
                          ),
                        ],
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          isCurved: true,
                          barWidth: 3,
                          color: scheme.primary,
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            color: scheme.primary.withValues(alpha: 0.12),
                          ),
                          spots: [
                            for (var i = 0; i < food.last7.length; i++)
                              FlSpot(i.toDouble(), food.last7[i].calories),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        const SizedBox(height: Gap.l),
        PhotosCard(
          photos: progress?.photos ?? const [],
          measurements: progress?.measurements ?? const [],
          onAddPhoto: progress == null
              ? null
              : (source) async {
                  final path = await ProgressPhotos.capture(source);
                  if (path == null) return;
                  final now = DateTime.now();
                  await progress.addPhoto(
                    ProgressPhoto(
                      date:
                          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
                      path: path,
                    ),
                  );
                },
          onDeletePhoto: progress == null
              ? null
              : (photo) async {
                  await progress.deletePhoto(photo);
                  await ProgressPhotos.delete(photo.path);
                },
          onAddMeasurement: progress == null
              ? null
              : (m) => progress.addMeasurement(m),
        ),
        SectionHeader(S.t('bodyWeight')),
        SectionCard(child: _WeightCard(state: weights)),
      ],
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({required this.state});

  final WeightState state;

  Future<void> _log(BuildContext context) async {
    final controller = TextEditingController(
      text: state.entries.isEmpty ? '' : '${state.entries.first.kg}',
    );
    final kg = await showDialog<double>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.t('logWeight')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: S.t('weightKgLabel')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(S.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, parseNum(controller.text)),
            child: Text(S.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (kg != null && kg > 20 && kg < 400) await state.log(kg);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final list = state.entries.reversed.toList();
    final recent = list.length > 30 ? list.sublist(list.length - 30) : list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recent.isEmpty)
          Text(
            S.t('noWeightYet'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${recent.last.kg}', style: theme.textTheme.headlineSmall),
              const SizedBox(width: Gap.xs),
              Text(S.kgCol, style: theme.textTheme.bodySmall),
            ],
          ),
        if (recent.length >= 2) ...[
          const SizedBox(height: Gap.m),
          SizedBox(
            height: 130,
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: _noTitles(),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    barWidth: 3,
                    color: scheme.tertiary,
                    dotData: const FlDotData(show: false),
                    spots: [
                      for (var i = 0; i < recent.length; i++)
                        FlSpot(i.toDouble(), recent[i].kg),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: Gap.l),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () => _log(context),
            icon: const Icon(Icons.add),
            label: Text(S.t('logWeight')),
          ),
        ),
      ],
    );
  }
}

/// One question, once a week, whose answer moves next week's calorie target.
class _CheckInCard extends StatelessWidget {
  const _CheckInCard();

  Future<void> _answer(BuildContext context, String answer) async {
    final messenger = ScaffoldMessenger.of(context);
    await context.read<SettingsState>().applyCheckIn(answer);
    messenger.showSnackBar(SnackBar(content: Text(S.checkInDone)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.checkInTitle, style: theme.textTheme.titleSmall),
          const SizedBox(height: Gap.m),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _answer(context, 'easy'),
                  child: Text(S.checkInEasy),
                ),
              ),
              const SizedBox(width: Gap.s),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: () => _answer(context, 'same'),
                  child: Text(S.checkInRight),
                ),
              ),
              const SizedBox(width: Gap.s),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _answer(context, 'hard'),
                  child: Text(S.checkInHard),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One screen for the week: how many days he logged, what he averaged, what he
/// weighed and how often he trained.
class _WeekReviewCard extends StatelessWidget {
  const _WeekReviewCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final food = context.watch<FoodState>();
    final gym = context.watch<GymState>();
    final weights = context.watch<WeightState>();
    final cutoff = dateKey(DateTime.now().subtract(const Duration(days: 6)));
    final weekWeights = [
      for (final w in weights.entries.reversed)
        if (w.date.compareTo(cutoff) >= 0) (date: w.date, kg: w.kg),
    ];
    final workouts = gym.history
        .where((w) => w.date.compareTo(cutoff) >= 0)
        .length;
    final review = buildWeekReview(
      days: food.weekTotals,
      weights: weekWeights,
      workouts: workouts,
    );
    final change = review.weightChangeKg;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.weekReview, style: theme.textTheme.titleSmall),
          const SizedBox(height: Gap.m),
          Row(
            children: [
              _mini(
                theme,
                '${review.daysLogged}/${review.daysInWeek}',
                S.weekDaysLogged,
              ),
              _mini(theme, '${review.workouts}', S.weekWorkouts),
            ],
          ),
          const SizedBox(height: Gap.m),
          Row(
            children: [
              _mini(
                theme,
                review.avgCalories.round().toString(),
                S.weekAvgCalories,
              ),
              _mini(
                theme,
                '${review.avgProtein.round()} ${S.grams}',
                S.weekAvgProtein,
              ),
            ],
          ),
          const SizedBox(height: Gap.m),
          Row(
            children: [
              _mini(
                theme,
                change == null
                    ? '-'
                    : '${change > 0 ? '+' : ''}${change.toStringAsFixed(1)} ${S.kgCol}',
                S.weekWeightChange,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mini(ThemeData theme, String value, String label) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NumText(value, style: theme.textTheme.titleMedium),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
