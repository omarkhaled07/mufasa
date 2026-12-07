import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/app_strings.dart';
import '../theme.dart';
import 'common.dart';

/// One editable set row, shared by the active workout and the history editor.
class SetRow extends StatefulWidget {
  const SetRow({
    super.key,
    required this.index,
    required this.set,
    required this.onChanged,
    this.onDelete,
    this.onDone,
    this.previous,
    this.showDone = true,
  });

  final int index;
  final WorkoutSet set;
  final Future<void> Function(WorkoutSet) onChanged;
  final VoidCallback? onDelete;
  final VoidCallback? onDone;
  final String? previous;
  final bool showDone;

  @override
  State<SetRow> createState() => _SetRowState();
}

class _SetRowState extends State<SetRow> {
  late final TextEditingController _kg;
  late final TextEditingController _reps;
  late final TextEditingController _rpe;

  @override
  void initState() {
    super.initState();
    final w = widget.set.weightKg;
    _kg = TextEditingController(text: w == 0 ? '' : _trim(w));
    _reps = TextEditingController(
        text: widget.set.reps == 0 ? '' : widget.set.reps.toString());
    final rpe = widget.set.rpe;
    _rpe = TextEditingController(text: rpe == null ? '' : _trim(rpe));
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  @override
  void dispose() {
    _kg.dispose();
    _reps.dispose();
    _rpe.dispose();
    super.dispose();
  }

  void _commit({bool? done}) {
    final rpeText = _rpe.text.trim();
    widget.onChanged(WorkoutSet(
      id: widget.set.id,
      workoutId: widget.set.workoutId,
      exerciseId: widget.set.exerciseId,
      setIndex: widget.set.setIndex,
      weightKg: parseNum(_kg.text),
      reps: parseNum(_reps.text).round(),
      rpe: rpeText.isEmpty ? null : parseNum(rpeText),
      done: done ?? widget.set.done,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
                width: 26,
                child: Text('${widget.index + 1}',
                    style: theme.textTheme.titleSmall)),
            Expanded(
              child: TextField(
                controller: _kg,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: S.kgCol, isDense: true),
                onEditingComplete: _commit,
                onTapOutside: (_) => _commit(),
              ),
            ),
            const SizedBox(width: Gap.s),
            Expanded(
              child: TextField(
                controller: _reps,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: S.repsCol, isDense: true),
                onEditingComplete: _commit,
                onTapOutside: (_) => _commit(),
              ),
            ),
            const SizedBox(width: Gap.s),
            SizedBox(
              width: 56,
              child: TextField(
                controller: _rpe,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: S.rpeLabel, isDense: true),
                onEditingComplete: _commit,
                onTapOutside: (_) => _commit(),
              ),
            ),
            if (widget.showDone)
              Checkbox(
                value: widget.set.done,
                onChanged: (v) {
                  _commit(done: v ?? false);
                  if (v ?? false) widget.onDone?.call();
                },
              )
            else
              const SizedBox(width: 8),
            if (widget.onDelete != null)
              IconButton(
                icon: Icon(Icons.close, size: 18, color: theme.colorScheme.onSurfaceVariant),
                visualDensity: VisualDensity.compact,
                onPressed: widget.onDelete,
              ),
          ],
        ),
        if (widget.previous != null)
          Padding(
            padding: const EdgeInsets.only(left: 26, bottom: Gap.xs),
            child: Text('${S.previousLabel}: ${widget.previous}',
                style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}
