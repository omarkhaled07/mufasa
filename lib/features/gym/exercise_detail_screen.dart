import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/exercise_info.dart';
import '../../data/exercise_trend.dart';
import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../services/exercise_photos.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'body_map.dart';
import 'exercise_edit_dialog.dart';
import 'exercise_guide.dart';

/// Everything about one exercise, in four tabs: what it is, what he has done,
/// how it is trending, and the records.
class ExerciseDetailScreen extends StatefulWidget {
  const ExerciseDetailScreen({super.key, required this.exercise});

  final Exercise exercise;

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  late Exercise _exercise;
  List<ExerciseSession> _sessions = [];
  WorkoutSet? _best;
  ExerciseInfo? _info;
  ExerciseTrend? _trend;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _exercise = widget.exercise;
    _load();
  }

  Future<void> _load() async {
    final gym = context.read<GymState>();
    final fresh = await gym.exerciseById(_exercise.id!);
    if (fresh != null) _exercise = fresh;
    final sessions = await gym.sessionsFor(_exercise.id!);
    final best = await gym.bestSetFor(_exercise.id!);
    final info = _exercise.guideKey == null
        ? null
        : await ExerciseGuide.forName(_exercise.guideKey!);
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _best = best;
      _info = info;
      _trend = buildExerciseTrend(sessions);
      _loading = false;
    });
  }

  Future<void> _edit() async {
    final gym = context.read<GymState>();
    final updated = await showExerciseEditDialog(context, exercise: _exercise);
    if (updated == null) return;
    await gym.updateExercise(updated);
    if (!mounted) return;
    setState(() => _exercise = updated);
    await _load();
  }

  Future<void> _delete() async {
    final gym = context.read<GymState>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.deleteExerciseBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(S.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await gym.deleteExercise(_exercise.id!);
      await ExercisePhotos.delete(_exercise.photoPath);
      navigator.pop();
    } on StateError {
      messenger.showSnackBar(SnackBar(content: Text(S.exerciseInUse)));
    }
  }

  /// Guide muscle names to the zones the body map draws.
  static const Map<String, String> _zones = {
    'chest': 'chest',
    'abdominals': 'abs',
    'shoulders': 'shoulders',
    'traps': 'shoulders',
    'neck': 'shoulders',
    'biceps': 'biceps',
    'forearms': 'biceps',
    'triceps': 'triceps',
    'lats': 'back',
    'middle back': 'back',
    'lower back': 'back',
    'glutes': 'glutes',
    'quadriceps': 'legs',
    'hamstrings': 'legs',
    'adductors': 'legs',
    'abductors': 'legs',
    'calves': 'calves',
  };

  Set<String> _zoneSet(List<String> muscles) => {
    for (final m in muscles)
      if (_zones[m] != null) _zones[m]!,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(exerciseName(_exercise)),
          actions: [
            IconButton(icon: const Icon(Icons.edit_outlined), onPressed: _edit),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: S.tabAbout),
              Tab(text: S.tabHistory),
              Tab(text: S.tabProgress),
              Tab(text: S.tabRecords),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  _about(theme),
                  _history(theme),
                  _progress(theme),
                  _records(theme),
                ],
              ),
      ),
    );
  }

  Widget _about(ThemeData theme) {
    final primary = _zoneSet(_info?.primary ?? const []);
    final secondary = _zoneSet(_info?.secondary ?? const [])
      ..removeAll(primary);
    final gym = context.watch<GymState>();
    final alternatives = gym.exercises
        .where(
          (e) => e.id != _exercise.id && e.muscleGroup == _exercise.muscleGroup,
        )
        .take(6)
        .toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ExerciseMedia(info: _info, photoPath: _exercise.photoPath),
        const SizedBox(height: Gap.l),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(exerciseName(_exercise), style: theme.textTheme.titleLarge),
              const SizedBox(height: 2),
              Text(
                S.isAr ? _exercise.nameEn : _exercise.nameAr,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${S.muscle(_exercise.muscleGroup)} · ${equipmentLabel(_exercise.equipment)}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              if (_best != null)
                Text(
                  '${S.bestSet}: ${_fmt(_best!.weightKg)} ${S.kgCol} × ${_best!.reps}',
                  style: theme.textTheme.titleSmall,
                )
              else
                Text(S.noExerciseHistory),
            ],
          ),
        ),
        if (primary.isNotEmpty || secondary.isNotEmpty) ...[
          const SizedBox(height: Gap.l),
          SectionCard(
            child: BodyMap(primary: primary, secondary: secondary),
          ),
        ],
        if (alternatives.isNotEmpty) ...[
          const SizedBox(height: Gap.l),
          SectionHeader(S.alternatives),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: alternatives.length,
              separatorBuilder: (_, __) => const SizedBox(width: Gap.s),
              itemBuilder: (context, i) {
                final alt = alternatives[i];
                return SizedBox(
                  width: 160,
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ExerciseDetailScreen(exercise: alt),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              exerciseName(alt),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              S.muscle(alt.muscleGroup),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: Gap.l),
        ExerciseGuideSections(exercise: _exercise, info: _info),
      ],
    );
  }

  Widget _history(ThemeData theme) {
    if (_sessions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            S.noExerciseHistory,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final s in _sessions) _sessionCard(theme, s)],
    );
  }

  Widget _progress(ThemeData theme) {
    final trend = _trend;
    if (trend == null || trend.points.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            S.noExerciseHistory,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _chartCard(
          theme,
          S.chartE1rm,
          trend.e1rmSeries,
          trend.points,
          unit: S.kgCol,
        ),
        const SizedBox(height: Gap.l),
        _chartCard(
          theme,
          S.chartVolume,
          trend.volumeSeries,
          trend.points,
          unit: S.kgCol,
        ),
        if (_best != null) ...[
          const SizedBox(height: Gap.l),
          SectionCard(
            child: Row(
              children: [
                Expanded(
                  child: Text(S.bestSet, style: theme.textTheme.bodyMedium),
                ),
                Text(
                  '${_fmt(_best!.weightKg)} ${S.kgCol} × ${_best!.reps}',
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _chartCard(
    ThemeData theme,
    String title,
    List<double> values,
    List<TrendPoint> points, {
    String unit = '',
  }) {
    if (values.isEmpty) {
      return SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: Gap.s),
            Text(
              S.chartEmpty,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    if (values.length < 2) {
      return SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: Gap.s),
            Text(
              '${values.first.round()} $unit',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 2),
            Text(
              S.chartNeedsTwo,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    var low = values.reduce((a, b) => a < b ? a : b);
    var high = values.reduce((a, b) => a > b ? a : b);
    if (high - low < 1) {
      low -= 1;
      high += 1;
    }
    final pad = (high - low) * 0.12;
    final step = (high - low + pad * 2) / 2;
    String dayLabel(String date) => date.length >= 10
        ? '${date.substring(8, 10)}/${date.substring(5, 7)}'
        : date;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
              Text(
                '${values.last.round()} $unit',
                style: theme.textTheme.titleSmall,
              ),
            ],
          ),
          const SizedBox(height: Gap.s),
          SizedBox(
            height: 170,
            child: LineChart(
              LineChartData(
                minY: low - pad,
                maxY: high + pad,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: step,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: theme.colorScheme.outlineVariant,
                    strokeWidth: 0.6,
                  ),
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(),
                  rightTitles: const AxisTitles(),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 40,
                      interval: step,
                      getTitlesWidget: (value, meta) => Text(
                        value.round().toString(),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final i = value.round();
                        if (i != 0 && i != values.length - 1) {
                          return const SizedBox.shrink();
                        }
                        if (i < 0 || i >= points.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            dayLabel(points[i].date),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: const LineTouchData(enabled: false),
                lineBarsData: [
                  LineChartBarData(
                    isCurved: true,
                    curveSmoothness: 0.25,
                    barWidth: 3,
                    color: theme.colorScheme.primary,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, bar, index) =>
                          FlDotCirclePainter(
                            radius: 3.5,
                            color: theme.colorScheme.primary,
                            strokeWidth: 2,
                            strokeColor: theme.colorScheme.surface,
                          ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    ),
                    spots: [
                      for (var i = 0; i < values.length; i++)
                        FlSpot(i.toDouble(), values[i]),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _records(ThemeData theme) {
    final records = _trend?.records;
    if (records == null || records.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            S.recNone,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }
    final rows = <Widget>[];
    void row(String label, String value, String date) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.m),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.bodyMedium),
                    if (date.isNotEmpty)
                      Text(
                        date,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Text(value, style: theme.textTheme.titleSmall),
            ],
          ),
        ),
      );
    }

    row(
      S.recE1rm,
      '${records.bestE1rm.round()} ${S.kgCol}',
      records.bestE1rmDate,
    );
    row(
      S.recMaxWeight,
      '${_fmt(records.maxWeightKg)} ${S.kgCol} × ${records.maxWeightReps}',
      records.maxWeightDate,
    );
    row(
      S.recMaxReps,
      '${records.maxReps} × ${_fmt(records.maxRepsWeight)} ${S.kgCol}',
      records.maxRepsDate,
    );
    row(
      S.recMaxVolume,
      '${records.maxVolume.round()} ${S.kgCol}',
      records.maxVolumeDate,
    );
    row(
      S.recBestSet,
      '${_fmt(records.bestSetWeight)} ${S.kgCol} × ${records.bestSetReps}',
      records.bestSetDate,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(S.recordsTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: Gap.m),
        SectionCard(child: Column(children: rows)),
      ],
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  Widget _sessionCard(ThemeData theme, ExerciseSession session) {
    return Card(
      margin: const EdgeInsets.only(bottom: Gap.s),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(session.date, style: theme.textTheme.titleSmall),
                ),
                Text(
                  '${session.volume.round()} ${S.kgCol} ${S.sessionVolume}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var i = 0; i < session.sets.length; i++)
                  Chip(
                    label: Text(
                      '${i + 1}. ${_fmt(session.sets[i].weightKg)}×${session.sets[i].reps}',
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
