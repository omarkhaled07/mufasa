import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../data/models.dart';
import '../../l10n/app_strings.dart';
import '../../l10n/labels.dart';
import '../../services/exercise_photos.dart';
import '../../state/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Add or edit an exercise (names, muscles, equipment, photo, steps).
/// Returns the edited exercise, or null on cancel. Despite the file name this
/// is a full page, so the form has room to breathe.
Future<Exercise?> showExerciseEditDialog(
  BuildContext context, {
  Exercise? exercise,
}) =>
    Navigator.of(context).push<Exercise>(MaterialPageRoute(
        builder: (_) => ExerciseEditScreen(exercise: exercise)));

class ExerciseEditScreen extends StatefulWidget {
  const ExerciseEditScreen({super.key, this.exercise});

  final Exercise? exercise;

  @override
  State<ExerciseEditScreen> createState() => _ExerciseEditScreenState();
}

class _ExerciseEditScreenState extends State<ExerciseEditScreen> {
  late final TextEditingController _en;
  late final TextEditingController _ar;
  late final TextEditingController _notes;
  late String _muscle;
  late String _equipment;
  late Set<String> _secondary;
  String? _photo;
  // Photos picked in this session that were not saved: removed on exit.
  final List<String> _fresh = [];
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final e = widget.exercise;
    _en = TextEditingController(text: e?.nameEn ?? '');
    _ar = TextEditingController(text: e?.nameAr ?? '');
    _notes = TextEditingController(text: e?.notes ?? '');
    _muscle = e?.muscleGroup ?? S.muscleKeys.first;
    _equipment = e?.equipment ?? '';
    _secondary = {...?e?.secondary};
    _photo = e?.photoPath;
  }

  @override
  void dispose() {
    if (!_saved) {
      for (final f in _fresh) {
        ExercisePhotos.delete(f);
      }
    }
    _en.dispose();
    _ar.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final path = await ExercisePhotos.pick(source);
    if (path == null || !mounted) return;
    setState(() {
      _photo = path;
      _fresh.add(path);
    });
  }

  void _resetGuide() {
    setState(() {
      _photo = null;
      _secondary = {};
      _notes.clear();
    });
  }

  Future<void> _save() async {
    final nameAr = _ar.text.trim().isEmpty ? _en.text.trim() : _ar.text.trim();
    final nameEn = _en.text.trim().isEmpty ? _ar.text.trim() : _en.text.trim();
    if (nameAr.isEmpty) return;
    final old = widget.exercise;
    final result = Exercise(
      id: old?.id,
      nameEn: nameEn,
      nameAr: nameAr,
      muscleGroup: _muscle,
      equipment: _equipment,
      isCustom: old?.isCustom ?? true,
      seedKey: old?.seedKey,
      photoPath: _photo,
      secondary: [for (final k in S.muscleKeys) if (_secondary.contains(k) && k != _muscle) k],
      notes: _notes.text.trim(),
    );
    final gym = context.read<GymState>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (await gym.exerciseNameTaken(result)) {
      messenger.showSnackBar(SnackBar(content: Text(S.exerciseExists)));
      return;
    }
    // The replaced photo is no longer needed.
    if (old?.photoPath != null && old!.photoPath != _photo) {
      await ExercisePhotos.delete(old.photoPath);
    }
    _fresh.remove(_photo);
    _saved = true;
    navigator.pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canReset = _photo != null ||
        _secondary.isNotEmpty ||
        _notes.text.trim().isNotEmpty;
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.exercise == null ? S.addExercise : S.editExercise)),
      body: ListView(
        padding: const EdgeInsets.all(Gap.l),
        children: [
          SectionCard(
            child: Column(children: [
              TextField(
                  controller: _ar,
                  decoration: InputDecoration(labelText: S.exerciseNameAr)),
              const SizedBox(height: Gap.m),
              TextField(
                  controller: _en,
                  decoration: InputDecoration(labelText: S.exerciseNameEn)),
              const SizedBox(height: Gap.m),
              DropdownButtonFormField<String>(
                initialValue: _muscle,
                isExpanded: true,
                decoration: InputDecoration(labelText: S.primaryMuscles),
                items: [
                  for (final g in S.muscleKeys)
                    DropdownMenuItem(value: g, child: Text(S.muscle(g)))
                ],
                onChanged: (v) => setState(() => _muscle = v ?? _muscle),
              ),
              const SizedBox(height: Gap.m),
              DropdownButtonFormField<String>(
                initialValue: _equipment,
                isExpanded: true,
                decoration: InputDecoration(labelText: S.equipmentLabelText),
                items: [
                  for (final e in equipmentKeys)
                    DropdownMenuItem(value: e, child: Text(equipmentLabel(e)))
                ],
                onChanged: (v) => setState(() => _equipment = v ?? ''),
              ),
            ]),
          ),
          const SizedBox(height: Gap.l),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.secondaryMuscles, style: theme.textTheme.titleSmall),
                const SizedBox(height: Gap.s),
                Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
                  for (final k in S.muscleKeys)
                    if (k != _muscle)
                      FilterChip(
                        label: Text(S.muscle(k)),
                        selected: _secondary.contains(k),
                        onSelected: (v) => setState(
                            () => v ? _secondary.add(k) : _secondary.remove(k)),
                      ),
                ]),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.photoLabel, style: theme.textTheme.titleSmall),
                const SizedBox(height: Gap.m),
                if (_photo != null && File(_photo!).existsSync())
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Gap.m),
                    child: AspectRatio(
                      aspectRatio: 4 / 3,
                      child: Image.file(File(_photo!), fit: BoxFit.cover),
                    ),
                  )
                else
                  Container(
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(Gap.m),
                    ),
                    child: Text(S.photoDefault,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant)),
                  ),
                const SizedBox(height: Gap.m),
                Wrap(spacing: Gap.s, runSpacing: Gap.s, children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(S.fromGallery),
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(S.fromCamera),
                    onPressed: () => _pickPhoto(ImageSource.camera),
                  ),
                  if (_photo != null)
                    TextButton(
                        onPressed: () => setState(() => _photo = null),
                        child: Text(S.removePhoto)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: Gap.l),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.howTo, style: theme.textTheme.titleSmall),
                const SizedBox(height: Gap.s),
                TextField(
                  controller: _notes,
                  minLines: 4,
                  maxLines: 12,
                  keyboardType: TextInputType.multiline,
                  decoration: InputDecoration(
                      hintText: S.stepsHint, alignLabelWithHint: true),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
          if (canReset) ...[
            const SizedBox(height: Gap.m),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                icon: const Icon(Icons.restart_alt),
                label: Text(S.resetGuide),
                onPressed: _resetGuide,
              ),
            ),
          ],
          const SizedBox(height: Gap.l),
          FilledButton(onPressed: _save, child: Text(S.save)),
        ],
      ),
    );
  }
}
