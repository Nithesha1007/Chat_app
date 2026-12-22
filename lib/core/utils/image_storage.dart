import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:namma_chat/features/settings/presentation/cubit/app_lock_cubit.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:path_provider/path_provider.dart';

/// Picks a photo and copies it into the app's documents folder,
/// so it is still there after the picker's temp cache is cleared.
class ImageStorage {
  ImageStorage._();

  static bool get isSupported => !kIsWeb;

  static Future<String?> pick(ImageSource source) async {
    if (!isSupported) return null;
    sl<AppLockCubit>().ignoreNextResume();
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final saved = await File(picked.path)
        .copy('${dir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
    return saved.path;
  }
}
