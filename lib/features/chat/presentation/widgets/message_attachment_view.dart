import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/services/audio_playback_controller.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/theme/app_palette.dart';
import 'package:namma_chat/core/utils/format.dart';
import 'package:namma_chat/core/widgets/app_snackbar.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/presentation/bloc/chat_room_bloc.dart';
import 'package:namma_chat/features/chat/presentation/pages/image_viewer_page.dart';
import 'package:namma_chat/features/chat/presentation/widgets/challenge_bubble_view.dart';
import 'package:namma_chat/features/chat/presentation/widgets/poll_bubble_view.dart';
import 'package:namma_chat/features/puzzles/presentation/widgets/locked_puzzle_bubble.dart';
import 'package:namma_chat/injection_container.dart';
import 'package:open_filex/open_filex.dart';

const double _kWidth = 230;

/// What goes inside a message bubble for photo / video / document / voice.
class MessageAttachmentView extends StatelessWidget {
  const MessageAttachmentView({super.key, required this.message});

  final MessageEntity message;

  @override
  Widget build(BuildContext context) {
    if (message.type == MessageType.canvas) {
      return _CanvasCardView(
        boardId: message.fileName ?? '',
        title: message.text.isEmpty ? 'Canvas' : message.text,
        thumbnailPath: message.mediaPath,
      );
    }
    if (message.type == MessageType.poll && message.poll != null) {
      return PollBubbleView(
        poll: message.poll!,
        onVote: (optionId) => context
            .read<ChatRoomBloc>()
            .add(ChatPollVoted(message.id, optionId)),
      );
    }
    if (message.type == MessageType.challenge && message.challenge != null) {
      return ChallengeBubbleView(
        challenge: message.challenge!,
        onTapFast: (ms) => context.read<ChatRoomBloc>().add(
              ChatChallengeRecorded(
                message.id,
                ChallengeEntry(user: 'me', reactionMs: ms),
              ),
            ),
      );
    }
    if (message.type == MessageType.puzzle && message.puzzle != null) {
      return LockedPuzzleBubble(
        message: message,
        senderLabel: message.senderName ?? 'Friend',
      );
    }
    final path = message.mediaPath;
    if (path == null || !File(path).existsSync()) {
      return const _Missing();
    }
    switch (message.type) {
      case MessageType.image:
        return _ImageView(path: path, title: message.fileName ?? 'Photo');
      case MessageType.video:
        return _VideoView(path: path, size: message.fileSize);
      case MessageType.document:
        return _DocumentView(
            path: path, name: message.fileName ?? 'Document', size: message.fileSize);
      case MessageType.voice:
        return VoiceMessageView(message: message, path: path);
      case MessageType.text:
      case MessageType.system:
      case MessageType.canvas:
      case MessageType.poll:
      case MessageType.challenge:
      case MessageType.puzzle:
        return const SizedBox.shrink();
    }
  }
}

Future<void> _openExternally(BuildContext context, String path) async {
  final result = await OpenFilex.open(path);
  if (result.type != ResultType.done && context.mounted) {
    AppSnackBar.show(context, 'No app found to open this file', isError: true);
  }
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: _kWidth,
        child: Row(
          children: [
            Icon(Icons.broken_image_outlined, color: AppColors.inkSoft),
            SizedBox(width: 8),
            Expanded(child: Text('File not available on this device')),
          ],
        ),
      );
}

class _ImageView extends StatelessWidget {
  const _ImageView({required this.path, required this.title});
  final String path;
  final String title;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ImageViewerPage(path: path, title: title),
      )),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(
          File(path),
          width: _kWidth,
          height: _kWidth,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const _Missing(),
        ),
      ),
    );
  }
}

class _VideoView extends StatelessWidget {
  const _VideoView({required this.path, required this.size});
  final String path;
  final int? size;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _openExternally(context, path),
      child: Container(
        width: _kWidth,
        height: 150,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.2),
              ),
              child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
            ),
            Positioned(
              left: 10,
              bottom: 8,
              child: Row(
                children: [
                  const Icon(Icons.videocam_rounded, color: Colors.white70, size: 16),
                  const SizedBox(width: 4),
                  Text(formatFileSize(size),
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DocumentView extends StatelessWidget {
  const _DocumentView({required this.path, required this.name, required this.size});
  final String path;
  final String name;
  final int? size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final ext = name.contains('.') ? name.split('.').last.toUpperCase() : 'FILE';
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _openExternally(context, path),
      child: Container(
        width: _kWidth,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.palette.textPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.lavenderDark,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                ext.length > 4 ? ext.substring(0, 4) : ext,
                style: const TextStyle(
                    color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  Text(formatFileSize(size),
                      style: theme.labelSmall?.copyWith(color: context.palette.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Play / pause + progress + playback speed (1x, 1.5x, 2x).
class VoiceMessageView extends StatelessWidget {
  const VoiceMessageView({super.key, required this.message, required this.path});

  final MessageEntity message;
  final String path;

  @override
  Widget build(BuildContext context) {
    final audio = sl<AudioPlaybackController>();
    final total = Duration(milliseconds: message.durationMs ?? 0);
    final theme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final active = audio.currentId == message.id;
        final playing = active && audio.playing;
        final position = active ? audio.position : Duration.zero;
        final progress = total.inMilliseconds == 0
            ? 0.0
            : (position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);

        return SizedBox(
          width: _kWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconButton.filled(
                    onPressed: () => audio.toggle(message.id, path),
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.lavenderDark,
                      foregroundColor: Colors.white,
                      fixedSize: const Size(42, 42),
                    ),
                    icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                            overlayShape: SliderComponentShape.noOverlay,
                            activeTrackColor: AppColors.lavenderDark,
                            inactiveTrackColor: context.palette.textPrimary.withValues(alpha: 0.2),
                            thumbColor: AppColors.lavenderDark,
                          ),
                          child: Slider(
                            value: progress,
                            onChanged: active
                                ? (v) => audio.seek(
                                    Duration(milliseconds: (v * total.inMilliseconds).round()))
                                : null,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: Row(
                            children: [
                              Text(
                                formatDuration(active ? position : total),
                                style: theme.labelSmall?.copyWith(color: context.palette.textSecondary),
                              ),
                              const Spacer(),
                              InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: audio.cycleSpeed,
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: context.palette.textPrimary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    '${audio.speed == 1.0 ? '1' : audio.speed}x',
                                    style: theme.labelSmall
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (message.transcript != null && message.transcript!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  message.transcript!,
                  style: theme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: context.palette.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CanvasCardView extends StatelessWidget {
  const _CanvasCardView({
    required this.boardId,
    required this.title,
    this.thumbnailPath,
  });

  final String boardId;
  final String title;
  final String? thumbnailPath;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hasThumb = thumbnailPath != null &&
        thumbnailPath!.isNotEmpty &&
        File(thumbnailPath!).existsSync();

    return GestureDetector(
      onTap: boardId.isEmpty ? null : () => context.push('/canvas/$boardId'),
      child: Container(
        width: _kWidth,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasThumb)
              Image.file(
                File(thumbnailPath!),
                height: 110,
                fit: BoxFit.cover,
              )
            else
              Container(
                height: 76,
                color: AppColors.lavenderLight,
                child: const Center(
                  child: Icon(
                    Icons.draw_outlined,
                    size: 32,
                    color: AppColors.lavenderDark,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Open canvas',
                          style: TextStyle(
                            color: AppColors.lavenderDark,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.lavenderDark,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
