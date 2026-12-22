import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalDataCleaner {
  LocalDataCleaner(this._prefs);
  final SharedPreferences _prefs;

  Future<void> clearAll() async {
    final keys = _prefs.getKeys().toList();
    for (final key in keys) {
      if (key.startsWith('chat_') ||
          key == 'contacts_v1' ||
          key == 'notifications_v1' ||
          key.startsWith('set_') ||
          key.startsWith('profile_photo_')) {
        await _prefs.remove(key);
      }
    }

    if (!kIsWeb) {
      try {
        final base = await getApplicationDocumentsDirectory();
        final mediaDir = Directory('${base.path}/chat_media');
        if (await mediaDir.exists()) {
          await mediaDir.delete(recursive: true);
        }
      } catch (_) {
        // Ignore filesystem errors during cleanup.
      }
    }
  }
}
