import 'dart:async';

import 'package:flutter/material.dart';
import 'package:namma_chat/core/services/voice_recorder_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';

/// Replaces the text box while recording a voice message.
/// [delete] = cancel, [send] = finish and send.
class VoiceRecorderBar extends StatefulWidget {
  const VoiceRecorderBar({super.key, required this.onSend, required this.onCancel});

  final void Function(String path, int durationMs) onSend;
  final VoidCallback onCancel;

  @override
  State<VoiceRecorderBar> createState() => _VoiceRecorderBarState();
}

class _VoiceRecorderBarState extends State<VoiceRecorderBar> {
  final _service = VoiceRecorderService();
  final _watch = Stopwatch();
  Timer? _ticker;
  bool _ready = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final ok = await _service.start();
    if (!mounted) return;
    if (!ok) {
      AppSnackBar.show(context, 'Microphone permission is needed', isError: true);
      widget.onCancel();
      return;
    }
    _watch.start();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted) setState(() {});
    });
    setState(() => _ready = true);
  }

  Future<void> _send() async {
    if (_finished) return;
    _finished = true;
    final result = await _service.stop();
    if (result != null && result.durationMs >= 700) {
      widget.onSend(result.path, result.durationMs);
    } else {
      // too short = treat as a mistake
      if (result != null) await _service.cancel();
      widget.onCancel();
    }
  }

  Future<void> _cancel() async {
    if (_finished) return;
    _finished = true;
    await _service.cancel();
    widget.onCancel();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (!_finished) _service.cancel(); // left the page while recording
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final blinkOn = _watch.elapsed.inSeconds.isEven;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? context.palette.surfaceAlt
              : AppColors.creamDark,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Delete',
              onPressed: _ready ? _cancel : null,
              icon: Icon(Icons.delete_outline_rounded,
                  color: context.palette.danger),
            ),
            Expanded(
              child: Row(
                children: [
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: blinkOn ? 1 : 0.2,
                    child: Icon(Icons.fiber_manual_record_rounded,
                        color: context.palette.danger, size: 16),
                  ),
                  const SizedBox(width: 10),
                  Text(formatDuration(_watch.elapsed),
                      style: theme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text('Recording...',
                      style: theme.bodySmall
                          ?.copyWith(color: context.palette.textSecondary)),
                  const SizedBox(width: 8),
                ],
              ),
            ),
            IconButton.filled(
              onPressed: _ready ? _send : null,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.lavender,
                foregroundColor: AppColors.ink,
                fixedSize: const Size(42, 42),
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
