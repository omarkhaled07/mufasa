import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Progress photos stay on the phone, in the app's own folder, never uploaded.
class ProgressPhotos {
  ProgressPhotos._();

  static Future<String?> capture(ImageSource source) async {
    final picked = await ImagePicker()
        .pickImage(source: source, maxWidth: 1600, imageQuality: 85);
    if (picked == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(dir.path, 'progress_photos'));
    await folder.create(recursive: true);
    final target = p.join(
        folder.path, 'pp_${DateTime.now().microsecondsSinceEpoch}.jpg');
    await File(picked.path).copy(target);
    return target;
  }

  static Future<void> delete(String path) async {
    if (!path.contains('progress_photos')) return;
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
