import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../data/exercise_info.dart';
import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Photo of the movement (start and end position, cross-fading), or a calm
/// placeholder when there is no image.
class ExerciseMedia extends StatefulWidget {
  const ExerciseMedia({super.key, required this.info, this.photoPath});

  final ExerciseInfo? info;

  /// Own photo; replaces the bundled one while set.
  final String? photoPath;

  @override
  State<ExerciseMedia> createState() => _ExerciseMediaState();
}

class _ExerciseMediaState extends State<ExerciseMedia> {
  Timer? _timer;
  bool _second = false;

  @override
  void initState() {
    super.initState();
    if ((widget.info?.images ?? 0) > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
        if (mounted) setState(() => _second = !_second);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final own = widget.photoPath;
    if (own != null && File(own).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(Gap.m),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Image.file(File(own), fit: BoxFit.cover),
        ),
      );
    }
    final paths = widget.info?.imagePaths ?? const <String>[];
    return ClipRRect(
      borderRadius: BorderRadius.circular(Gap.m),
      child: AspectRatio(
        aspectRatio: 4 / 3,
        child: widget.info != null && paths.isEmpty
            ? _noPhoto(context)
            : paths.isEmpty
            ? ColoredBox(
                color: scheme.surfaceContainerHighest,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.fitness_center,
                      size: 44,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: Gap.s),
                    Text(
                      S.noGuide,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            : ColoredBox(
                color: Colors.white,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _img(paths.first),
                    if (paths.length > 1)
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 500),
                        opacity: _second ? 1 : 0,
                        child: _img(paths[1]),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _img(String path) => ColoredBox(
    color: Colors.white,
    child: Image.asset(
      path,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      // A missing file used to leave an empty box that looked like a broken
      // app. Say what it is instead, and keep the steps below it useful.
      errorBuilder: (context, error, stack) => _noPhoto(context),
    ),
  );

  Widget _noPhoto(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: scheme.surfaceContainerHighest,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 40,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: Gap.s),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.l),
            child: Text(
              S.t('noPhotoForMovement'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

bool _hasArabic(String t) => RegExp(r'[\u0600-\u06FF]').hasMatch(t);

/// Main / secondary muscles and numbered how-to steps. The user's own entries
/// win over the bundled guide field by field.
class ExerciseGuideSections extends StatelessWidget {
  const ExerciseGuideSections({
    super.key,
    required this.exercise,
    required this.info,
  });

  final Exercise exercise;
  final ExerciseInfo? info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ar = S.isAr;
    final primary = <String>[S.muscle(exercise.muscleGroup)];
    for (final k in info?.primary ?? const <String>[]) {
      final label = ExerciseGuide.muscle(k, ar: ar);
      if (!primary.contains(label)) primary.add(label);
    }
    final secondary = exercise.secondary.isNotEmpty
        ? [for (final k in exercise.secondary) S.muscle(k)]
        : [
            for (final k in info?.secondary ?? const <String>[])
              ExerciseGuide.muscle(k, ar: ar),
          ];
    secondary.removeWhere(primary.contains);
    final ownSteps = exercise.notes.trim().isNotEmpty;
    final steps = ownSteps
        ? exercise.notes
              .split('\n')
              .map((l) => l.trim())
              .where((l) => l.isNotEmpty)
              .toList()
        : (info?.stepsFor(ar) ?? const <String>[]);

    Widget chips(List<String> labels, {required bool main}) => Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        for (final l in labels)
          Chip(
            label: Text(l),
            backgroundColor: main
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHighest,
            side: BorderSide.none,
            visualDensity: VisualDensity.compact,
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.primaryMuscles, style: theme.textTheme.titleSmall),
              const SizedBox(height: Gap.s),
              chips(primary, main: true),
              if (secondary.isNotEmpty) ...[
                const SizedBox(height: Gap.l),
                Text(S.secondaryMuscles, style: theme.textTheme.titleSmall),
                const SizedBox(height: Gap.s),
                chips(secondary, main: false),
              ],
            ],
          ),
        ),
        if (steps.isNotEmpty) ...[
          const SizedBox(height: Gap.l),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.howTo, style: theme.textTheme.titleSmall),
                if (ar && !ownSteps && (info?.stepsAreEnglish ?? true))
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      S.howToNoteEn,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                const SizedBox(height: Gap.m),
                for (var i = 0; i < steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Gap.m),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            '${i + 1}',
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                        const SizedBox(width: Gap.m),
                        Expanded(
                          child: Directionality(
                            textDirection: _hasArabic(steps[i])
                                ? TextDirection.rtl
                                : (ownSteps
                                      ? Directionality.of(context)
                                      : TextDirection.ltr),
                            child: Text(
                              steps[i],
                              style: theme.textTheme.bodyMedium?.copyWith(
                                height: 1.45,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
