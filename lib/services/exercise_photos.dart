import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Own exercise photos, kept in the app's private storage (offline, never
/// uploaded).
class ExercisePhotos {
  ExercisePhotos._();

  /// Lets the user pick from the gallery or camera and copies the result into
  /// app storage. Returns the stored path, or null when cancelled.
  static Future<String?> pick(ImageSource source) async {
    final picked = await ImagePicker()
        .pickImage(source: source, maxWidth: 1280, imageQuality: 82);
    if (picked == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'exercise_photos'));
    await folder.create(recursive: true);
    final target = p.join(
        folder.path, 'ex_${DateTime.now().microsecondsSinceEpoch}.jpg');
    await File(picked.path).copy(target);
    return target;
  }

  /// Best-effort delete of a stored photo (only inside our own folder).
  static Future<void> delete(String? path) async {
    if (path == null || !path.contains('exercise_photos')) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
