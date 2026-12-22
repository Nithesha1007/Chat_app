import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/widgets/app_avatar.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:namma_chat/features/calls/presentation/bloc/calls_bloc.dart';
import 'package:namma_chat/features/contacts/presentation/bloc/contacts_bloc.dart';

enum _CallPhase { calling, ringing, connected, noAnswer }

class CallPage extends StatefulWidget {
  const CallPage({
    super.key,
    this.contactId,
    required this.name,
    required this.isVideo,
    required this.incoming,
  });

  final String? contactId;
  final String name;
  final bool isVideo;
  final bool incoming;

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage>
    with SingleTickerProviderStateMixin {
  late _CallPhase _phase;
  late bool _videoOn = widget.isVideo;
  bool _muted = false;
  bool _speaker = false;
  bool _frontCamera = true;
  int _elapsedSeconds = 0;
  bool _ended = false;
  Timer? _phaseTimer;
  Timer? _clockTimer;
  late final AnimationController _pulse;
  Offset _pipOffset = const Offset(16, 80);

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    if (widget.incoming) {
      _phase = _CallPhase.connected;
      _startClock();
    } else {
      _phase = _CallPhase.calling;
      _phaseTimer = Timer(const Duration(milliseconds: 1500), _toRinging);
    }
  }

  bool get _isContactOnline {
    if (widget.contactId == null) return true;
    final contacts = context.read<ContactsBloc>().state.contacts;
    final match = contacts.where((c) => c.id == widget.contactId).firstOrNull;
    return match?.isOnline ?? true;
  }

  void _toRinging() {
    if (!mounted || _ended) return;
    setState(() => _phase = _CallPhase.ringing);
    if (_isContactOnline) {
      _phaseTimer = Timer(const Duration(milliseconds: 2500), _toConnected);
    } else {
      _phaseTimer = Timer(const Duration(seconds: 6), _toNoAnswer);
    }
  }

  void _toConnected() {
    if (!mounted || _ended) return;
    HapticFeedback.mediumImpact();
    _pulse.stop();
    setState(() => _phase = _CallPhase.connected);
    _startClock();
  }

  void _toNoAnswer() {
    if (!mounted || _ended) return;
    _pulse.stop();
    setState(() => _phase = _CallPhase.noAnswer);
    _phaseTimer = Timer(const Duration(milliseconds: 1200), _finishAndPop);
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds++);
    });
  }

  void _finishAndPop() {
    if (_ended) return;
    _ended = true;
    _phaseTimer?.cancel();
    _clockTimer?.cancel();
    HapticFeedback.lightImpact();

    final direction = _phase == _CallPhase.noAnswer
        ? CallDirection.missed
        : (widget.incoming ? CallDirection.incoming : CallDirection.outgoing);

    context.read<CallsBloc>().add(CallAdded(CallEntry(
          id: 'call_${DateTime.now().millisecondsSinceEpoch}',
          contactId: widget.contactId,
          name: widget.name,
          isVideo: widget.isVideo,
          direction: direction,
          time: DateTime.now(),
          durationSeconds: _elapsedSeconds,
        )));

    if (mounted) context.pop();
  }

  @override
  void dispose() {
    _phaseTimer?.cancel();
    _clockTimer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  String get _statusText => switch (_phase) {
        _CallPhase.calling => 'Calling...',
        _CallPhase.ringing => 'Ringing...',
        _CallPhase.connected =>
          formatDuration(Duration(seconds: _elapsedSeconds)),
        _CallPhase.noAnswer => 'No answer',
      };

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.ink,
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.ink,
                AppColors.lavenderDark.withValues(alpha: 0.35),
                AppColors.ink,
              ],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                // Main audio / remote video view
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedBuilder(
                        animation: _pulse,
                        builder: (_, child) {
                          final active = _phase == _CallPhase.calling ||
                              _phase == _CallPhase.ringing;
                          final pad = active ? 10.0 + _pulse.value * 14.0 : 0.0;
                          return Container(
                            padding: EdgeInsets.all(pad),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: active
                                  ? Border.all(
                                      color: AppColors.lavender
                                          .withValues(alpha: 0.35),
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: child,
                          );
                        },
                        child: AppAvatar(
                          name: widget.name,
                          size: _videoOn ? 128 : 112,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        widget.name,
                        style: const TextStyle(
                          color: AppColors.cream,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _statusText,
                        style: TextStyle(
                          color: AppColors.cream.withValues(alpha: 0.7),
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),

                // Draggable self preview for video calls
                if (_videoOn)
                  Positioned(
                    right: _pipOffset.dx,
                    top: _pipOffset.dy,
                    child: GestureDetector(
                      onPanUpdate: (d) => setState(() {
                        _pipOffset = Offset(
                          (_pipOffset.dx - d.delta.dx).clamp(12, 240),
                          (_pipOffset.dy + d.delta.dy).clamp(16, 460),
                        );
                      }),
                      child: Container(
                        width: 100,
                        height: 140,
                        decoration: BoxDecoration(
                          color: AppColors.lavenderDark.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.cream.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.person_rounded,
                                color: AppColors.cream, size: 34),
                            const SizedBox(height: 4),
                            Text(
                              _frontCamera ? 'Front cam' : 'Back cam',
                              style: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.75),
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Bottom floating controls pill
                Align(
                  alignment: Alignment.bottomCenter,
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.cream.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(36),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ControlIcon(
                          icon: _muted
                              ? Icons.mic_off_rounded
                              : Icons.mic_rounded,
                          active: _muted,
                          onTap: () => setState(() => _muted = !_muted),
                        ),
                        _ControlIcon(
                          icon: _speaker
                              ? Icons.volume_up_rounded
                              : Icons.volume_down_rounded,
                          active: _speaker,
                          onTap: () => setState(() => _speaker = !_speaker),
                        ),
                        _ControlIcon(
                          icon: _videoOn
                              ? Icons.videocam_rounded
                              : Icons.videocam_off_rounded,
                          active: _videoOn,
                          onTap: () => setState(() => _videoOn = !_videoOn),
                        ),
                        _ControlIcon(
                          icon: Icons.cameraswitch_rounded,
                          active: false,
                          onTap: () =>
                              setState(() => _frontCamera = !_frontCamera),
                        ),
                        InkWell(
                          onTap: _finishAndPop,
                          customBorder: const CircleBorder(),
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.call_end_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlIcon extends StatelessWidget {
  const _ControlIcon({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 46,
        height: 46,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? AppColors.lavender
              : AppColors.cream.withValues(alpha: 0.14),
        ),
        child: Icon(
          icon,
          color: active ? AppColors.ink : AppColors.cream,
          size: 22,
        ),
      ),
    );
  }
}
