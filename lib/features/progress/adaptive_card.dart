import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/adaptive_calories.dart';
import '../../data/settings_repository.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// "Your daily burn": the weekly estimate, the goal it produced, and, while
/// there is not enough data, exactly what is still missing.
class AdaptiveCard extends StatelessWidget {
  const AdaptiveCard({super.key});

  @override
  Widget build(BuildContext context) {
    final adaptive = context.watch<AdaptiveState>();
    final settings = context.watch<SettingsState>().settings;
    if (!settings.adaptiveEnabled || adaptive.loading) {
      return const SizedBox.shrink();
    }
    final result = adaptive.result;
    if (result == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.l),
      child: SectionCard(
        padding: const EdgeInsets.all(20),
        child: result.ready
            ? _ready(context, adaptive, settings, result)
            : _needMore(context, result),
      ),
    );
  }

  Widget _ready(
    BuildContext context,
    AdaptiveState adaptive,
    AppSettings settings,
    AdaptiveResult result,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final burn = result.expenditure ?? 0;
    final goal = settings.calorieGoalFor(DateTime.now());
    final rate = adaptive.expectedKgPerWeek ?? 0;
    final last = adaptive.latest;
    final lastLabel = last == null
        ? ''
        : S
              .t('adaptiveUpdated')
              .replaceAll('{d}', '${int.parse(last.date.substring(8, 10))}')
              .replaceAll(
                '{m}',
                S.t('m${int.parse(last.date.substring(5, 7))}'),
              );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _Badge(icon: Icons.local_fire_department_outlined),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Text(
                S.t('adaptiveBurn'),
                style: theme.textTheme.titleSmall,
              ),
            ),
            _ConfidenceChip(result.confidence),
          ],
        ),
        const SizedBox(height: Gap.l),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            NumText(fmtInt(burn), style: theme.textTheme.headlineMedium),
            const SizedBox(width: Gap.xs),
            Text(S.t('adaptivePerDay'), style: theme.textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: Gap.xs),
        Text(
          S.t('adaptiveFrom').replaceAll('{d}', '${result.loggedDays}'),
          style: theme.textTheme.bodySmall,
        ),
        if (result.ignoredDays > 0)
          Text(
            S.t('adaptiveIgnored').replaceAll('{d}', '${result.ignoredDays}'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        const SizedBox(height: Gap.l),
        Divider(color: scheme.outlineVariant, height: 1),
        const SizedBox(height: Gap.l),
        Row(
          children: [
            Expanded(
              child: Text(
                S.t('adaptiveGoalToday'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            NumText(
              '${fmtInt(goal)} ${S.kcal}',
              style: theme.textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: Gap.s),
        Row(
          children: [
            Icon(_rateIcon(settings.goalMode), size: 16, color: scheme.primary),
            const SizedBox(width: Gap.s),
            Expanded(
              child: Text(
                _rateLine(settings.goalMode, rate),
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (lastLabel.isNotEmpty) ...[
          const SizedBox(height: Gap.m),
          Row(
            children: [
              Expanded(
                child: Text(lastLabel, style: theme.textTheme.labelSmall),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: Gap.s),
                ),
                onPressed: () => _howDialog(context),
                child: Text(S.t('adaptiveHow')),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _needMore(BuildContext context, AdaptiveResult result) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _Badge(icon: Icons.hourglass_empty),
            const SizedBox(width: Gap.m),
            Expanded(
              child: Text(
                S.t('adaptiveNeedTitle'),
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.m),
        if (result.needsIntake)
          _need(
            context,
            S
                .t('adaptiveNeedIntake')
                .replaceAll('{n}', '$minLoggedDays')
                .replaceAll('{d}', '${result.loggedDays}'),
          ),
        if (result.needsWeight)
          _need(
            context,
            S.t('adaptiveNeedWeight').replaceAll('{n}', '$minWeightSpanDays'),
          ),
        const SizedBox(height: Gap.s),
        Text(S.t('adaptiveManualStill'), style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _need(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Icon(
              Icons.circle,
              size: 6,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: Gap.m),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }

  IconData _rateIcon(String mode) => mode == 'gain'
      ? Icons.trending_up
      : (mode == 'maintain' ? Icons.trending_flat : Icons.trending_down);

  String _rateLine(String mode, double rate) {
    final x = rate.abs().toStringAsFixed(1);
    if (mode == 'maintain') return S.t('adaptiveRateKeep');
    if (mode == 'gain') {
      return S.t('adaptiveRateGain').replaceAll('{x}', x);
    }
    return S.t('adaptiveRateLose').replaceAll('{x}', x);
  }

  Future<void> _howDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(S.t('adaptiveHow')),
        content: SingleChildScrollView(
          child: Text(
            S.t('adaptiveHowBody'),
            style: Theme.of(dialogContext).textTheme.bodyMedium,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(S.close),
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 19, color: scheme.primary),
    );
  }
}

class _ConfidenceChip extends StatelessWidget {
  const _ConfidenceChip(this.confidence);

  final String confidence;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final key = switch (confidence) {
      'high' => 'adaptiveConfHigh',
      'medium' => 'adaptiveConfMedium',
      _ => 'adaptiveConfLow',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        S.t(key),
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: scheme.onPrimaryContainer),
      ),
    );
  }
}
