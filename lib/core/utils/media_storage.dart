import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// All chat photos / videos / documents / voice notes live in one folder
/// inside the app, so they are still there after the picker's cache is cleared.
class MediaStorage {
  MediaStorage._();

  static Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/chat_media');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  static String _extension(String path) {
    final name = path.split('/').last;
    return name.contains('.') ? name.split('.').last : 'bin';
  }

  /// A fresh file path (used by the voice recorder).
  static Future<String> newPath(String extension) async =>
      '${(await _dir()).path}/${DateTime.now().microsecondsSinceEpoch}.$extension';

  /// Copies a picked file into the media folder and returns the new path.
  static Future<String> saveCopy(String sourcePath) async {
    final target = await newPath(_extension(sourcePath));
    await File(sourcePath).copy(target);
    return target;
  }
}
