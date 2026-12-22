import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

class NotificationSoundService {
  final AudioPlayer _player = AudioPlayer();

  Future<void> playPreview({String? path}) => _play(path);

  Future<void> playIncoming({String? path}) => _play(path);

  Future<void> _play(String? path) async {
    try {
      await _player.stop();
      if (path != null && path.isNotEmpty) {
        await _player.play(DeviceFileSource(path));
      } else {
        await SystemSound.play(SystemSoundType.alert);
      }
    } catch (_) {
      // Ignore playback errors on unsupported/headless platforms.
    }
  }

  Future<void> stop() => _player.stop();

  Future<void> dispose() => _player.dispose();
}
