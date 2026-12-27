import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/shift.dart';
import '../../l10n/app_strings.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'plan_screen.dart';

/// Where he sets his own shifts: name, start, end, how long before the shift he
/// wakes, how long after it he sleeps. He can add a shift and delete one, and
/// the day-off clock and the shift-day calories live here too.
///
/// Saving writes the whole set at once, so every day that uses a shift picks up
/// the new times, and the per-day picks are untouched.
class ShiftEditorScreen extends StatefulWidget {
  const ShiftEditorScreen({super.key});

  @override
  State<ShiftEditorScreen> createState() => _ShiftEditorScreenState();
}

class _ShiftEditorScreenState extends State<ShiftEditorScreen> {
  late ShiftSettings _draft;
  late List<ShiftDef> _shifts;

  @override
  void initState() {
    super.initState();
    _draft = context.read<SettingsState>().settings.shift;
    _shifts = List<ShiftDef>.from(_draft.shifts);
  }

  ShiftSettings get _next => _draft.copyWith(shifts: _shifts);

  Future<void> _save() async {
    for (final s in _shifts) {
      if (s.startMin == s.endMin) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(S.t('shiftSameStartEnd'))),
        );
        return;
      }
    }
    final settings = context.read<SettingsState>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    await settings.save(settings.settings.copyWith(shift: _next));
    messenger.showSnackBar(SnackBar(content: Text(S.t('shiftSaved'))));
    navigator.pop();
  }

  Future<void> _pickTime(int current, ValueChanged<int> onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked == null) return;
    onPicked(picked.hour * 60 + picked.minute);
  }

  void _addShift() {
    final taken = {for (final s in _shifts) s.id};
    final id = ShiftSettings.newId(taken);
    setState(() {
      _shifts = [
        ..._shifts,
        ShiftDef(
          id: id,
          name: '${S.t('shiftNew')} ${_shifts.length + 1}',
          startMin: 8 * 60,
          endMin: 16 * 60,
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(S.t('shiftSettingsTitle')),
        actions: [
          TextButton(onPressed: _save, child: Text(S.save)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.l, Gap.s, Gap.l, Gap.xl),
        children: [
          Text(
            S.t('shiftSettingsHint'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.m),
          SectionHeader(S.t('shiftYourShifts')),
          for (var i = 0; i < _shifts.length; i++) ...[
            _shiftCard(i),
            const SizedBox(height: Gap.s),
          ],
          OutlinedButton.icon(
            onPressed: _addShift,
            icon: const Icon(Icons.add),
            label: Text(S.t('shiftAdd')),
          ),
          const SizedBox(height: Gap.l),
          SectionHeader(S.t('shiftOffDay')),
          SectionCard(
            child: Column(
              children: [
                _timeRow(
                  label: S.t('planOffWake'),
                  minutes: _draft.offWakeMin,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(offWakeMin: v),
                  ),
                ),
                const Divider(height: Gap.l),
                _timeRow(
                  label: S.t('planOffSleep'),
                  minutes: _draft.offSleepMin,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(offSleepMin: v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          SectionHeader(S.t('planShiftEnergy')),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_draft.shiftEnergyPercent}%',
                  style: theme.textTheme.titleMedium,
                ),
                Slider(
                  value: _draft.shiftEnergyPercent.toDouble(),
                  min: 0,
                  max: 15,
                  divisions: 15,
                  label: '${_draft.shiftEnergyPercent}%',
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(
                      shiftEnergyPercent: v.round(),
                    ),
                  ),
                ),
                Text(
                  S.t('planShiftEnergyHint'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          Text(
            S.t('shiftDeleteHint'),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _shiftCard(int index) {
    final s = _shifts[index];
    final theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(shiftIcon(s), size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: Gap.s),
              Expanded(
                child: Text(
                  shiftName(s),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              IconButton(
                tooltip: S.t('shiftDelete'),
                icon: const Icon(Icons.delete_outline, size: 20),
                onPressed: () => _deleteShift(index),
              ),
            ],
          ),
          TextFormField(
            key: ValueKey('shift-name-${s.id}'),
            initialValue: s.name,
            decoration: InputDecoration(
              labelText: S.t('shiftName'),
              hintText: shiftName(s),
              isDense: true,
            ),
            onChanged: (v) => setState(
              () => _shifts[index] = s.copyWith(name: v),
            ),
          ),
          const SizedBox(height: Gap.m),
          Row(
            children: [
              Expanded(
                child: _timeRow(
                  label: S.t('planShiftStart'),
                  minutes: s.startMin,
                  onChanged: (v) => setState(
                    () => _shifts[index] = s.copyWith(startMin: v),
                  ),
                ),
              ),
              const SizedBox(width: Gap.m),
              Expanded(
                child: _timeRow(
                  label: S.t('planShiftEnd'),
                  minutes: s.endMin,
                  onChanged: (v) => setState(
                    () => _shifts[index] = s.copyWith(endMin: v),
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: Gap.l),
          _minuteRow(
            label: S.t('planWakeLead'),
            minutes: s.wakeLeadMin,
            onChanged: (v) => setState(
              () => _shifts[index] = s.copyWith(wakeLeadMin: v),
            ),
          ),
          const SizedBox(height: Gap.s),
          _minuteRow(
            label: S.t('planSleepAfter'),
            minutes: s.sleepAfterEndMin,
            onChanged: (v) => setState(
              () => _shifts[index] = s.copyWith(sleepAfterEndMin: v),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteShift(int index) {
    final s = _shifts[index];
    setState(() {
      _shifts = [..._shifts]..removeAt(index);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.t('shiftDeleted').replaceAll('{n}', shiftName(s)))),
    );
  }

  Widget _timeRow({
    required String label,
    required int minutes,
    required ValueChanged<int> onChanged,
  }) {
    return InkWell(
      onTap: () => _pickTime(minutes, onChanged),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.s),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            const SizedBox(width: Gap.s),
            Text(
              hmOf(minutes),
              style: AppTheme.num(Theme.of(context).textTheme.titleSmall),
            ),
            const SizedBox(width: Gap.xs),
            const Icon(Icons.edit_outlined, size: 15),
          ],
        ),
      ),
    );
  }

  Widget _minuteRow({
    required String label,
    required int minutes,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          icon: const Icon(Icons.remove_circle_outline, size: 20),
          onPressed: minutes > 0
              ? () => onChanged((minutes - 15).clamp(0, 12 * 60))
              : null,
        ),
        SizedBox(
          width: 64,
          child: Text(
            S.t('planMinutes').replaceAll('{m}', '$minutes'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add_circle_outline, size: 20),
          onPressed: minutes < 12 * 60
              ? () => onChanged((minutes + 15).clamp(0, 12 * 60))
              : null,
        ),
      ],
    );
  }
}
