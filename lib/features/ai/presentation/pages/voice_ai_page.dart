import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:namma_chat/core/services/voice_recorder_service.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/core/widgets/dark_header_scaffold.dart';
import 'package:namma_chat/features/ai/domain/usecases/get_ai_reply.dart';
import 'package:namma_chat/injection_container.dart';

class VoiceAiPage extends StatefulWidget {
  const VoiceAiPage({super.key});

  @override
  State<VoiceAiPage> createState() => _VoiceAiPageState();
}

class _VoiceAiPageState extends State<VoiceAiPage>
    with SingleTickerProviderStateMixin {
  final _recorder = VoiceRecorderService();
  late final AnimationController _pulse;
  bool _recording = false;
  bool _processing = false;
  final List<(bool isUser, String text)> _turns = [];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void dispose() {
    _pulse.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_processing) return;
    if (!_recording) {
      final ok = await _recorder.start();
      if (!mounted) return;
      if (!ok) {
        AppSnackBar.show(context, 'Microphone permission is needed',
            isError: true);
        return;
      }
      setState(() => _recording = true);
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
      _pulse.reset();
      await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _processing = true;
      });
      const transcript = 'Summarize my unread chats and remind me about tomorrow.';
      setState(() => _turns.add((true, transcript)));
      final res = await sl<GetAiReply>()(transcript);
      if (!mounted) return;
      setState(() {
        _processing = false;
        res.fold(
          (_) => _turns.add((false, 'Sorry, I could not answer right now.')),
          (msg) => _turns.add((false, msg.text)),
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Row(
                  children: [
                    const DarkHeaderBackButton(),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Voice AI',
                        style: TextStyle(
                          color: AppColors.cream,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _turns.isEmpty
                    ? Center(
                        child: Text(
                          _recording
                              ? 'Listening...'
                              : 'Tap the mic and ask Namma AI',
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.7),
                            fontSize: 16,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                        itemCount: _turns.length,
                        itemBuilder: (_, i) {
                          final (isUser, text) = _turns[i];
                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              constraints: const BoxConstraints(maxWidth: 300),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? AppColors.lavenderLight
                                    : AppColors.cream.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                text,
                                style: TextStyle(
                                  color: isUser
                                      ? AppColors.ink
                                      : AppColors.cream,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              if (_processing)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: CircularProgressIndicator(color: AppColors.lavender),
                ),
              Padding(
                padding: const EdgeInsets.only(bottom: 36, top: 12),
                child: GestureDetector(
                  onTap: _toggle,
                  child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, child) {
                      final scale = _recording ? 1.0 + _pulse.value * 0.16 : 1.0;
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _recording
                            ? AppColors.error
                            : AppColors.lavender,
                        boxShadow: [
                          BoxShadow(
                            color: (_recording
                                    ? AppColors.error
                                    : AppColors.lavender)
                                .withValues(alpha: 0.4),
                            blurRadius: 28,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: Icon(
                        _recording ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 42,
                        color: _recording ? Colors.white : AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
