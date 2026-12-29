import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/services/audio_playback_controller.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/widgets/reaction_burst.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/pages/image_viewer_page.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/injection_container.dart';

class LockedPuzzleBubble extends StatefulWidget {
  const LockedPuzzleBubble({
    super.key,
    required this.message,
    required this.senderLabel,
    this.isPreview = false,
  });

  final MessageEntity message;
  final String senderLabel;
  final bool isPreview;

  @override
  State<LockedPuzzleBubble> createState() => _LockedPuzzleBubbleState();
}

class _LockedPuzzleBubbleState extends State<LockedPuzzleBubble> {
  bool _showBurst = false;

  String _fmtSeconds(int s) {
    final m = s ~/ 60;
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$m:$rem';
  }

  String _typeLabel(PuzzleType t) => switch (t) {
        PuzzleType.word => 'Word',
        PuzzleType.emoji => 'Emoji',
        PuzzleType.number => 'Number',
        PuzzleType.memory => 'Memory',
        PuzzleType.jigsaw => 'Jigsaw',
      };

  String _diffLabel(PuzzleDifficulty d) => switch (d) {
        PuzzleDifficulty.easy => 'Easy',
        PuzzleDifficulty.medium => 'Medium',
        PuzzleDifficulty.hard => 'Hard',
        PuzzleDifficulty.expert => 'Expert',
      };

  @override
  Widget build(BuildContext context) {
    final payload = widget.message.puzzle;
    if (payload == null) return const SizedBox.shrink();

    final myState = payload.stateFor('me');
    final groupSolved = payload.isGroup && payload.solvedBy != null;
    final isUnlocked =
        !widget.message.isMe &&
        (myState.status == PuzzleSolveStatus.solved || groupSolved);

    // Gate: content is NEVER rendered while locked!
    if (isUnlocked && !widget.isPreview) {
      return _buildUnlocked(context, payload, myState);
    }
    return _buildLocked(context, payload, myState);
  }

  Widget _buildLocked(
    BuildContext context,
    PuzzlePayload payload,
    PuzzleUserState myState,
  ) {
    final cfg = payload.config;
    final isSender = widget.message.isMe;
    final otherState = payload.userStates.entries
        .where((e) => e.key != 'me')
        .map((e) => e.value)
        .firstOrNull;

    String senderStatus = 'Waiting';
    if (payload.solvedBy != null) {
      final t = otherState?.bestTimeSeconds ?? myState.bestTimeSeconds;
      senderStatus = t != null
          ? 'Solved by ${payload.solvedBy} in ${_fmtSeconds(t)}'
          : 'Solved by ${payload.solvedBy}';
    } else if (otherState?.status == PuzzleSolveStatus.solved) {
      senderStatus = otherState?.bestTimeSeconds != null
          ? 'Solved in ${_fmtSeconds(otherState!.bestTimeSeconds!)}'
          : 'Solved';
    } else if (otherState?.status == PuzzleSolveStatus.failed) {
      senderStatus = 'Failed';
    }

    return Container(
      width: 250,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.lavenderDark, AppColors.ink],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.cream.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: AppColors.cream,
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isSender
                      ? 'Locked for ${widget.senderLabel}'
                      : 'Puzzle message from ${widget.senderLabel}',
                  style: const TextStyle(
                    color: AppColors.cream,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _BadgeChip(_typeLabel(cfg.type)),
              _BadgeChip(_diffLabel(cfg.difficulty)),
              if (cfg.timeLimitSeconds != null)
                _BadgeChip(_fmtSeconds(cfg.timeLimitSeconds!)),
            ],
          ),
          const SizedBox(height: 12),
          // Blurred/masked fake lines (real content is never rendered here)
          Container(
            height: 10,
            width: 190,
            decoration: BoxDecoration(
              color: AppColors.cream.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 10,
            width: 135,
            decoration: BoxDecoration(
              color: AppColors.cream.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          if (payload.isGroup && payload.tryingUsers.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Trying: ${payload.tryingUsers.join(', ')}',
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.75),
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (isSender)
            Text(
              senderStatus,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.85),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            )
          else if (myState.status == PuzzleSolveStatus.failed &&
              !cfg.allowRetry)
            const Text(
              'Locked (no retries left)',
              style: TextStyle(
                color: AppColors.cream,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.cream,
                  foregroundColor: AppColors.ink,
                ),
                onPressed: widget.isPreview
                    ? null
                    : () async {
                        final solved = await context.push<bool>(
                          '/puzzle/solve/${widget.message.id}?chatId=${widget.message.conversationId}',
                        );
                        if (context.mounted) {
                          context
                              .read<ChatRoomBloc>()
                              .add(const ChatRoomRefreshed());
                          if (solved == true) {
                            setState(() => _showBurst = true);
                          }
                        }
                      },
                icon: const Icon(Icons.extension_rounded, size: 18),
                label: Text(
                  myState.status == PuzzleSolveStatus.failed
                      ? 'Retry to unlock'
                      : 'Solve to unlock',
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUnlocked(
    BuildContext context,
    PuzzlePayload payload,
    PuzzleUserState myState,
  ) {
    final p = context.palette;
    final content = payload.content;
    final player = sl<AudioPlaybackController>();
    final solvedTime = myState.bestTimeSeconds;
    final footer = payload.isGroup && payload.solvedBy != null
        ? 'Solved by ${payload.solvedBy}${solvedTime != null ? ' in ${_fmtSeconds(solvedTime)}' : ''}'
        : 'Solved${solvedTime != null ? ' in ${_fmtSeconds(solvedTime)}' : ''} | ${myState.hintsUsed} hint${myState.hintsUsed == 1 ? '' : 's'}';

    return Stack(
      children: [
        SizedBox(
          width: 240,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.lock_open_rounded,
                    size: 15,
                    color: AppColors.lavenderDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Unlocked puzzle',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
              if (content.text.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  content.text,
                  style: const TextStyle(fontSize: 15, height: 1.3),
                ),
              ],
              if (content.photoPath != null &&
                  File(content.photoPath!).existsSync()) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ImageViewerPage(
                        path: content.photoPath!,
                        title: 'Unlocked photo',
                      ),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(content.photoPath!),
                      width: 220,
                      height: 150,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
              if (content.voicePath != null &&
                  File(content.voicePath!).existsSync()) ...[
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: player,
                  builder: (_, __) {
                    final playing =
                        player.playing && player.currentId == widget.message.id;
                    return InkWell(
                      onTap: () =>
                          player.toggle(widget.message.id, content.voicePath!),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: p.surface.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              playing
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: AppColors.lavenderDark,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              playing ? 'Playing voice note' : 'Play voice note',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(height: 8),
              Text(
                footer,
                style: TextStyle(
                  fontSize: 11,
                  color: p.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (_showBurst)
          Positioned.fill(
            child: ReactionBurstOverlay(
              glyph: '🎉',
              onDone: () {
                if (mounted) setState(() => _showBurst = false);
              },
            ),
          ),
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.cream.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.cream,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
