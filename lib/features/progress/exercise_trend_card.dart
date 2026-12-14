import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/exercise_trend.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// One exercise over time: estimated 1RM per session, the best set so far, and
/// a marker when the last session beat it.
class ExerciseTrendCard extends StatefulWidget {
  const ExerciseTrendCard({super.key});

  @override
  State<ExerciseTrendCard> createState() => _ExerciseTrendCardState();
}

class _ExerciseTrendCardState extends State<ExerciseTrendCard> {
  int? _exerciseId;
  Future<ExerciseTrend>? _future;

  static const ExerciseTrend _empty = ExerciseTrend(
    points: [],
    records: ExerciseRecords(),
    prWeight: 0,
    prReps: 0,
    isNewPr: false,
    bestE1rm: 0,
  );

  /// The card must never break the screen: a failed read shows the empty state.
  Future<ExerciseTrend> _load(GymState gym, int id) =>
      gym.trendFor(id).catchError((Object _) => _empty);

  void _select(GymState gym, int id) {
    setState(() {
      _exerciseId = id;
      _future = _load(gym, id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gym = context.watch<GymState>();
    final candidates = gym.exercises.take(60).toList();
    if (candidates.isEmpty) return const SizedBox.shrink();
    final id = _exerciseId ?? candidates.first.id!;
    final future = _future ?? _load(gym, id);

    return SectionCard(
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.exerciseTrend, style: theme.textTheme.titleSmall),
            const SizedBox(height: Gap.s),
            DropdownButton<int>(
              value: id,
              isExpanded: true,
              items: [
                for (final e in candidates)
                  DropdownMenuItem(value: e.id!, child: Text(exerciseName(e))),
              ],
              onChanged: (v) {
                if (v != null) _select(gym, v);
              },
            ),
            const SizedBox(height: Gap.m),
            FutureBuilder<ExerciseTrend>(
              future: future,
              builder: (context, snapshot) {
                final trend = snapshot.data;
                if (trend == null) {
                  return const SizedBox(
                    height: 60,
                    child: Center(child: Text('...')),
                  );
                }
                if (trend.isEmpty) {
                  return Text(S.trendNoData, style: theme.textTheme.bodySmall);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 120,
                      child: LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: false),
                          titlesData: const FlTitlesData(show: false),
                          borderData: FlBorderData(show: false),
                          lineTouchData: const LineTouchData(enabled: false),
                          lineBarsData: [
                            LineChartBarData(
                              spots: [
                                for (var i = 0; i < trend.points.length; i++)
                                  FlSpot(i.toDouble(), trend.points[i].e1rm),
                              ],
                              isCurved: true,
                              color: theme.colorScheme.primary,
                              barWidth: 3,
                              dotData: const FlDotData(show: false),
                              belowBarData: BarAreaData(
                                show: true,
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: Gap.s),
                    Wrap(
                      spacing: Gap.m,
                      runSpacing: Gap.xs,
                      children: [
                        Text(
                          '${S.trendEst1rm}: ${trend.bestE1rm.round()} ${S.kgCol}',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          '${S.trendPr}: ${_w(trend.prWeight)} ${S.kgCol} x ${trend.prReps}',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (trend.isNewPr)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              S.trendNewPr,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  static String _w(double kg) =>
      kg == kg.roundToDouble() ? kg.round().toString() : kg.toStringAsFixed(1);
}
