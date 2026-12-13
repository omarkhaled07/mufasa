import 'package:flutter/material.dart';

import '../../data/date_utils.dart';
import '../../l10n/app_strings.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Month view of the two habits that matter: a day with food logged and a day
/// with a workout. One glance answers "how consistent have I been".
class StreakCalendar extends StatefulWidget {
  const StreakCalendar({
    super.key,
    required this.mealDays,
    required this.workoutDates,
  });

  final Set<String> mealDays;
  final Set<String> workoutDates;

  @override
  State<StreakCalendar> createState() => _StreakCalendarState();
}

class _StreakCalendarState extends State<StreakCalendar> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  /// Saturday first, the way the week is read here.
  static const List<int> _weekdayOrder = [6, 7, 1, 2, 3, 4, 5];

  bool get _canGoForward {
    final now = DateTime.now();
    return _month.year < now.year ||
        (_month.year == now.year && _month.month < now.month);
  }

  void _shift(int months) {
    setState(() => _month = DateTime(_month.year, _month.month + months));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday;
    final leading = _weekdayOrder.indexOf(firstWeekday);
    final letters = S.weekdaysShort.split(' ');

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.streakCalendar,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_left, size: 20),
                onPressed: () => _shift(-1),
              ),
              Text(
                '${_month.month}/${_month.year}',
                style: theme.textTheme.bodySmall,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.chevron_right, size: 20),
                onPressed: _canGoForward ? () => _shift(1) : null,
              ),
            ],
          ),
          const SizedBox(height: Gap.s),
          Row(
            children: [
              for (final letter in letters)
                Expanded(
                  child: Center(
                    child: Text(
                      letter,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Gap.xs),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.05,
            children: [
              for (var i = 0; i < leading; i++) const SizedBox.shrink(),
              for (var day = 1; day <= daysInMonth; day++) _dayCell(theme, day),
            ],
          ),
          const SizedBox(height: Gap.s),
          Row(
            children: [
              _legendDot(theme, theme.colorScheme.primary, S.foodLoggedLegend),
              const SizedBox(width: Gap.m),
              Icon(
                Icons.fitness_center,
                size: 14,
                color: theme.colorScheme.tertiary,
              ),
              const SizedBox(width: 4),
              Text(
                S.workoutLegend,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _legendDot(ThemeData theme, Color color, String label) => Row(
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );

  Widget _dayCell(ThemeData theme, int day) {
    final key = dateKey(DateTime(_month.year, _month.month, day));
    final food = widget.mealDays.contains(key);
    final gym = widget.workoutDates.contains(key);
    final isToday = key == dateKey(DateTime.now());
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: isToday
              ? Border.all(color: theme.colorScheme.primary, width: 1.2)
              : null,
          color: food
              ? theme.colorScheme.primary.withValues(alpha: 0.16)
              : Colors.transparent,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$day', style: theme.textTheme.bodySmall),
            const SizedBox(height: 2),
            SizedBox(
              height: 12,
              child: gym
                  ? Icon(
                      Icons.fitness_center,
                      size: 11,
                      color: theme.colorScheme.tertiary,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
