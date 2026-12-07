import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../services/exercise_photos.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../data/exercise_info.dart';
import 'exercise_edit_dialog.dart';
import 'exercise_guide.dart';

/// One exercise: best set, progress chart and every past session.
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
  bool _loading = true;
  ExerciseInfo? _info;

  @override
  void initState() {
    super.initState();
    _exercise = widget.exercise;
    _load();
  }

  Future<void> _load() async {
    final gym = context.read<GymState>();
    // Always the live library row, so every entry point shows the same data.
    final fresh = await gym.exerciseById(_exercise.id!);
    if (fresh != null) _exercise = fresh;
    final sessions = await gym.sessionsFor(_exercise.id!);
    final best = await gym.bestSetFor(_exercise.id!);
    final info = (_exercise.guideKey == null ? null : await ExerciseGuide.forName(_exercise.guideKey!));
    if (!mounted) return;
    setState(() {
      _sessions = sessions;
      _best = best;
      _info = info;
      _loading = false;
    });
  }

  double _topWeight(ExerciseSession session) {
    var top = 0.0;
    for (final set in session.sets) {
      if (set.weightKg > top) top = set.weightKg;
    }
    return top;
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
              child: Text(S.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(S.delete)),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chartSessions = _sessions.reversed.toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(exerciseName(_exercise)),
        actions: [
          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: _edit),
          IconButton(
              icon: const Icon(Icons.delete_outline), onPressed: _delete),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ExerciseMedia(info: _info, photoPath: _exercise.photoPath),
                const SizedBox(height: Gap.l),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(exerciseName(_exercise),
                          style: theme.textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(S.isAr ? _exercise.nameEn : _exercise.nameAr,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                      const SizedBox(height: 4),
                      Text(
                          '${S.muscle(_exercise.muscleGroup)} · ${equipmentLabel(_exercise.equipment)}',
                          style: theme.textTheme.bodySmall),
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
                const SizedBox(height: Gap.l),
                ExerciseGuideSections(exercise: _exercise, info: _info),
                const SizedBox(height: Gap.l),
                if (chartSessions.length > 1) ...[
                  const SizedBox(height: 16),
                  Text(S.exerciseHistory, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SectionCard(
                    child: SizedBox(
                      height: 180,
                      child: LineChart(LineChartData(
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: const FlTitlesData(
                          topTitles: AxisTitles(),
                          rightTitles: AxisTitles(),
                          bottomTitles: AxisTitles(),
                          leftTitles: AxisTitles(),
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            isCurved: true,
                            barWidth: 3,
                            color: theme.colorScheme.primary,
                            spots: [
                              for (var i = 0; i < chartSessions.length; i++)
                                FlSpot(i.toDouble(), _topWeight(chartSessions[i])),
                            ],
                          ),
                        ],
                      )),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                for (final session in _sessions) _sessionCard(context, session),
              ],
            ),
    );
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  Widget _sessionCard(BuildContext context, ExerciseSession session) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(session.date, style: theme.textTheme.titleSmall)),
                Text('${session.volume.round()} ${S.kgCol}',
                    style: theme.textTheme.bodySmall),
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
                        '${i + 1}. ${_fmt(session.sets[i].weightKg)}×${session.sets[i].reps}'),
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
