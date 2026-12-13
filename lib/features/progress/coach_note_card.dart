import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/checkin.dart';
import '../../data/date_utils.dart';
import '../../data/week_review.dart';
import '../../l10n/app_strings.dart';
import '../../services/coach_note.dart';
import '../../services/vision_service.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// One note a week, built from his own numbers, so it costs a single call.
class CoachNoteCard extends StatefulWidget {
  const CoachNoteCard({super.key});

  @override
  State<CoachNoteCard> createState() => _CoachNoteCardState();
}

class _CoachNoteCardState extends State<CoachNoteCard> {
  bool _busy = false;

  Future<void> _generate(BuildContext context) async {
    final settingsState = context.read<SettingsState>();
    final food = context.read<FoodState>();
    final gym = context.read<GymState>();
    final weights = context.read<WeightState>();
    final messenger = ScaffoldMessenger.of(context);
    final settings = settingsState.settings;
    setState(() => _busy = true);
    try {
      final cutoff = dateKey(DateTime.now().subtract(const Duration(days: 6)));
      final weekWeights = [
        for (final w in weights.entries.reversed)
          if (w.date.compareTo(cutoff) >= 0) (date: w.date, kg: w.kg),
      ];
      final review = buildWeekReview(
        days: food.weekTotals,
        weights: weekWeights,
        workouts: gym.history
            .where((w) => w.date.compareTo(cutoff) >= 0)
            .length,
      );
      final summary = buildCoachSummary(
        review: review,
        language: settings.language,
        weightKg: weights.entries.isEmpty ? null : weights.entries.first.kg,
        streakDays: gym.weekStreak,
      );
      final note =
          await VisionService(
            apiKey: settings.geminiApiKey,
            models: VisionService.parseModels(settings.visionModels),
          ).weeklyCoachNote(
            prompt: coachPrompt(settings.language),
            summary: summary,
          );
      await settingsState.saveCoachNote(note);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(S.coachFailed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<SettingsState>().settings;
    final hasNoteThisWeek =
        settings.coachNoteWeek == mondayKey(DateTime.now()) &&
        settings.coachNote.trim().isNotEmpty;

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(S.coachNote, style: theme.textTheme.titleSmall),
          const SizedBox(height: Gap.s),
          if (hasNoteThisWeek)
            Text(settings.coachNote, style: theme.textTheme.bodyMedium)
          else if (!settings.hasApiKey)
            Text(
              S.coachNeedsKey,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonal(
                onPressed: _busy ? null : () => _generate(context),
                child: Text(_busy ? '...' : S.coachGet),
              ),
            ),
        ],
      ),
    );
  }
}
