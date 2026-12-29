import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';

class SolvePuzzleOutcome {
  const SolvePuzzleOutcome({
    required this.payload,
    required this.score,
    required this.newBadges,
  });

  final PuzzlePayload payload;
  final int score;
  final List<String> newBadges;
}

abstract class PuzzleRepository {
  Future<Either<Failure, MessageEntity>> createPuzzleMessage({
    required String conversationId,
    required PuzzlePayload payload,
  });

  Future<Either<Failure, MessageEntity?>> getPuzzleMessage({
    required String conversationId,
    required String messageId,
  });

  Future<Either<Failure, SolvePuzzleOutcome>> solvePuzzle({
    required String conversationId,
    required String messageId,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
  });

  Future<Either<Failure, PuzzlePayload>> failPuzzle({
    required String conversationId,
    required String messageId,
    required int hintsUsed,
    required int wrongAttempts,
  });

  Future<Either<Failure, String?>> requestHint({
    required String conversationId,
    required String messageId,
  });

  Future<Either<Failure, List<PuzzleHistoryItem>>> getPuzzleHistory();

  Future<Either<Failure, PuzzleStats>> getPuzzleStats();

  Future<Either<Failure, SolvePuzzleOutcome>> recordPracticeSolve({
    required PuzzleDifficulty difficulty,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
    bool isDaily = false,
  });
}
