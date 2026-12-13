import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/progress_repository.dart';
import '../../l10n/app_strings.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Progress photos and tape measurements, both kept on the phone.
class PhotosCard extends StatelessWidget {
  const PhotosCard({
    super.key,
    required this.photos,
    required this.measurements,
    this.onAddPhoto,
    this.onDeletePhoto,
    this.onAddMeasurement,
  });

  final List<ProgressPhoto> photos;
  final List<Measurement> measurements;
  final Future<void> Function(ImageSource source)? onAddPhoto;
  final Future<void> Function(ProgressPhoto photo)? onDeletePhoto;
  final Future<void> Function(Measurement measurement)? onAddMeasurement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  S.progressPhotos,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              TextButton.icon(
                onPressed: onAddPhoto == null
                    ? null
                    : () => _pickPhoto(context),
                icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                label: Text(S.addPhoto),
              ),
            ],
          ),
          Text(
            S.progressPhotosHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.m),
          if (photos.isEmpty)
            Text(S.noPhotosYet, style: theme.textTheme.bodySmall)
          else
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: Gap.s),
                itemBuilder: (context, i) {
                  final photo = photos[i];
                  final file = File(photo.path);
                  return GestureDetector(
                    onLongPress: onDeletePhoto == null
                        ? null
                        : () => onDeletePhoto!(photo),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: file.existsSync()
                          ? Image.file(
                              file,
                              width: 84,
                              height: 84,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              width: 84,
                              height: 84,
                              color: theme.colorScheme.surfaceContainerHighest,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: Gap.l),
          Divider(color: theme.colorScheme.outlineVariant, height: 1),
          const SizedBox(height: Gap.m),
          Row(
            children: [
              Expanded(
                child: Text(S.measurements, style: theme.textTheme.titleSmall),
              ),
              TextButton.icon(
                onPressed: onAddMeasurement == null
                    ? null
                    : () => _addMeasurement(context),
                icon: const Icon(Icons.straighten, size: 18),
                label: Text(S.addMeasurement),
              ),
            ],
          ),
          Text(
            S.measurementsHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: Gap.s),
          if (measurements.isNotEmpty) _measurementRows(theme),
        ],
      ),
    );
  }

  Widget _measurementRows(ThemeData theme) {
    final latest = measurements.first;
    final previous = measurements.length > 1 ? measurements[1] : null;
    final rows = <Widget>[];
    void add(String label, double? value, double? before) {
      if (value == null) return;
      final delta = (before == null || before == 0) ? null : value - before;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: Gap.xs),
          child: Row(
            children: [
              Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
              NumText(
                '${_fmt(value)} ${S.cm}',
                style: theme.textTheme.bodyMedium,
              ),
              if (delta != null && delta.abs() >= 0.1) ...[
                const SizedBox(width: Gap.s),
                Text(
                  '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: delta < 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.tertiary,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    add(S.waist, latest.waist, previous?.waist);
    add(S.chest, latest.chest, previous?.chest);
    add(S.arm, latest.arm, previous?.arm);
    add(S.thigh, latest.thigh, previous?.thigh);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows);
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  Future<void> _pickPhoto(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final add = onAddPhoto;
    if (add == null) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(S.addByCamera),
              onTap: () => Navigator.pop(sheet, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(S.addFromGallery),
              onTap: () => Navigator.pop(sheet, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      await add(source);
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('—')));
    }
  }

  Future<void> _addMeasurement(BuildContext context) async {
    final add = onAddMeasurement;
    if (add == null) return;
    final values = await showDialog<List<double?>>(
      context: context,
      builder: (_) => const _MeasurementDialog(),
    );
    if (values == null) return;
    final now = DateTime.now();
    await add(
      Measurement(
        date:
            '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
        waist: values[0],
        chest: values[1],
        arm: values[2],
        thigh: values[3],
      ),
    );
  }
}

class _MeasurementDialog extends StatefulWidget {
  const _MeasurementDialog();

  @override
  State<_MeasurementDialog> createState() => _MeasurementDialogState();
}

class _MeasurementDialogState extends State<_MeasurementDialog> {
  final _waist = TextEditingController();
  final _chest = TextEditingController();
  final _arm = TextEditingController();
  final _thigh = TextEditingController();

  @override
  void dispose() {
    _waist.dispose();
    _chest.dispose();
    _arm.dispose();
    _thigh.dispose();
    super.dispose();
  }

  double? _parse(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(S.addMeasurement),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final entry in [
              (S.waist, _waist),
              (S.chest, _chest),
              (S.arm, _arm),
              (S.thigh, _thigh),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.s),
                child: TextField(
                  controller: entry.$2,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: '${entry.$1} (${S.cm})',
                    isDense: true,
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(S.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, [
            _parse(_waist),
            _parse(_chest),
            _parse(_arm),
            _parse(_thigh),
          ]),
          child: Text(S.save),
        ),
      ],
    );
  }
}
