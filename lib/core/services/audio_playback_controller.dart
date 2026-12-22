import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// One player for the whole app, so only ONE voice message plays at a time.
/// Every voice bubble listens to this controller.
class AudioPlaybackController extends ChangeNotifier {
  AudioPlaybackController() {
    _player.onPositionChanged.listen((p) {
      position = p;
      notifyListeners();
    });
    _player.onPlayerComplete.listen((_) {
      playing = false;
      currentId = null;
      position = Duration.zero;
      notifyListeners();
    });
  }

  final AudioPlayer _player = AudioPlayer();

  String? currentId;
  bool playing = false;
  Duration position = Duration.zero;
  double speed = 1.0; // 1x -> 1.5x -> 2x

  Future<void> toggle(String id, String path) async {
    // same message: pause / resume
    if (currentId == id) {
      if (playing) {
        await _player.pause();
        playing = false;
      } else {
        await _player.resume();
        playing = true;
      }
      notifyListeners();
      return;
    }
    // another message: start it
    await _player.stop();
    currentId = id;
    position = Duration.zero;
    playing = true;
    notifyListeners();
    await _player.setPlaybackRate(speed);
    await _player.play(DeviceFileSource(path));
  }

  Future<void> cycleSpeed() async {
    speed = speed == 1.0 ? 1.5 : (speed == 1.5 ? 2.0 : 1.0);
    await _player.setPlaybackRate(speed);
    notifyListeners();
  }

  Future<void> seek(Duration to) => _player.seek(to);

  Future<void> stop() async {
    await _player.stop();
    playing = false;
    currentId = null;
    position = Duration.zero;
    notifyListeners();
  }
}
