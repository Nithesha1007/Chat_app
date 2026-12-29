import 'dart:io';

import 'package:namma_chat/core/utils/media_storage.dart';
import 'package:record/record.dart';

class RecordedVoice {
  const RecordedVoice(this.path, this.durationMs);
  final String path;
  final int durationMs;
}

/// Small wrapper around the `record` plugin.
class VoiceRecorderService {
  final AudioRecorder _recorder = AudioRecorder();
  final Stopwatch _watch = Stopwatch();
  String? _path;

  /// false = microphone permission was refused.
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    _path = await MediaStorage.newPath('m4a');
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: _path!);
    _watch
      ..reset()
      ..start();
    return true;
  }

  Future<RecordedVoice?> stop() async {
    _watch.stop();
    final path = await _recorder.stop();
    if (path == null) return null;
    return RecordedVoice(path, _watch.elapsedMilliseconds);
  }

  /// Normalized microphone amplitude in 0.0..1.0 for live waveforms.
  Future<double> getAmplitudeNorm() async {
    try {
      final amp = await _recorder.getAmplitude();
      // amp.current is typically in dBFS (-60..0)
      return ((amp.current + 50) / 50).clamp(0.08, 1.0);
    } catch (_) {
      return 0.2;
    }
  }

  /// Stop and throw the recording away.
  Future<void> cancel() async {
    _watch.stop();
    try {
      final path = await _recorder.stop();
      final file = File(path ?? _path ?? '');
      if (path != null && await file.exists()) await file.delete();
    } catch (_) {}
  }

  Future<void> dispose() => _recorder.dispose();
}
