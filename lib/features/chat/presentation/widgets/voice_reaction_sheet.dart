import 'dart:async';

import 'package:flutter/material.dart';
import 'package:namma_chat/core/services/voice_recorder_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

/// Records up to 10s of voice reaction with an 80ms live waveform.
Future<VoiceReaction?> showVoiceReactionSheet(BuildContext context) {
  return showModalBottomSheet<VoiceReaction>(
    context: context,
    showDragHandle: true,
    backgroundColor: context.palette.surface,
    builder: (_) => const _VoiceReactionSheet(),
  );
}

class _VoiceReactionSheet extends StatefulWidget {
  const _VoiceReactionSheet();

  @override
  State<_VoiceReactionSheet> createState() => _VoiceReactionSheetState();
}

class _VoiceReactionSheetState extends State<_VoiceReactionSheet> {
  final _service = VoiceRecorderService();
  final List<double> _samples = [];
  Timer? _ticker;
  bool _ready = false;
  bool _finishing = false;
  int _elapsedMs = 0;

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
      Navigator.pop(context);
      return;
    }
    setState(() => _ready = true);
    _ticker = Timer.periodic(const Duration(milliseconds: 80), (_) async {
      if (!mounted || _finishing) return;
      final amp = await _service.getAmplitudeNorm();
      if (!mounted || _finishing) return;
      setState(() {
        _elapsedMs += 80;
        _samples.add(amp);
      });
      if (_elapsedMs >= 10000) {
        await _send();
      }
    });
  }

  Future<void> _send() async {
    if (_finishing || !_ready) return;
    _finishing = true;
    _ticker?.cancel();
    final rec = await _service.stop();
    if (!mounted) return;
    if (rec == null || rec.durationMs < 250) {
      Navigator.pop(context);
      return;
    }
    final condensed = _condenseWaveform(_samples, 16);
    Navigator.pop(
      context,
      VoiceReaction(
        id: 'vr_${DateTime.now().microsecondsSinceEpoch}',
        user: 'me',
        path: rec.path,
        durationMs: rec.durationMs,
        waveform: condensed,
      ),
    );
  }

  Future<void> _cancel() async {
    _finishing = true;
    _ticker?.cancel();
    await _service.cancel();
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    if (!_finishing) {
      _service.cancel();
    }
    _service.dispose();
    super.dispose();
  }

  List<double> _condenseWaveform(List<double> src, int target) {
    if (src.isEmpty) return List.filled(target, 0.35);
    if (src.length <= target) return List.of(src);
    final step = src.length / target;
    return List.generate(
      target,
      (i) => src[(i * step).floor().clamp(0, src.length - 1)],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final secs = (_elapsedMs / 1000).toStringAsFixed(1);
    final visible = _samples.length > 32
        ? _samples.sublist(_samples.length - 32)
        : _samples;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Voice reaction',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${secs}s / 10.0s',
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: visible.isEmpty
                    ? [
                        Text(
                          'Listening...',
                          style: TextStyle(color: p.textSecondary),
                        )
                      ]
                    : [
                        for (final amp in visible)
                          Container(
                            width: 4,
                            height: 8 + amp * 36,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                              color: AppColors.lavenderDark,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton.icon(
                  onPressed: _cancel,
                  icon: Icon(Icons.close_rounded, color: p.danger),
                  label: Text('Cancel', style: TextStyle(color: p.danger)),
                ),
                FilledButton.icon(
                  onPressed: _ready ? _send : null,
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Send reaction'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
