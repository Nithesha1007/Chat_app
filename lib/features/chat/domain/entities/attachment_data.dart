import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';

/// A file that is about to be sent (already saved inside the app).
class AttachmentData extends Equatable {
  const AttachmentData({
    required this.type,
    required this.path,
    this.fileName,
    this.fileSize,
    this.durationMs,
    this.isDoodle = false,
    this.poll,
    this.challenge,
    this.puzzle,
  });

  final MessageType type;
  final String path;
  final String? fileName;
  final int? fileSize;
  final int? durationMs;
  final bool isDoodle;
  final PollData? poll;
  final ChallengeData? challenge;
  final PuzzlePayload? puzzle;

  @override
  List<Object?> get props => [
        type,
        path,
        fileName,
        fileSize,
        durationMs,
        isDoodle,
        poll,
        challenge,
        puzzle,
      ];
}
