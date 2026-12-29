import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/puzzles/data/datasources/puzzle_local_data_source.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/features/puzzles/domain/repositories/puzzle_repository.dart';

class PuzzleRepositoryImpl implements PuzzleRepository {
  PuzzleRepositoryImpl(this._ds);
  final PuzzleDataSource _ds;

  @override
  Future<Either<Failure, MessageEntity>> createPuzzleMessage({
    required String conversationId,
    required PuzzlePayload payload,
  }) =>
      guard(
        () => _ds.createPuzzleMessage(
          conversationId: conversationId,
          payload: payload,
        ),
      );

  @override
  Future<Either<Failure, MessageEntity?>> getPuzzleMessage({
    required String conversationId,
    required String messageId,
  }) =>
      guard(() => _ds.getPuzzleMessage(conversationId, messageId));

  @override
  Future<Either<Failure, SolvePuzzleOutcome>> solvePuzzle({
    required String conversationId,
    required String messageId,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
  }) =>
      guard(
        () => _ds.solvePuzzle(
          conversationId: conversationId,
          messageId: messageId,
          elapsedSeconds: elapsedSeconds,
          hintsUsed: hintsUsed,
          wrongAttempts: wrongAttempts,
        ),
      );

  @override
  Future<Either<Failure, PuzzlePayload>> failPuzzle({
    required String conversationId,
    required String messageId,
    required int hintsUsed,
    required int wrongAttempts,
  }) =>
      guard(
        () => _ds.failPuzzle(
          conversationId: conversationId,
          messageId: messageId,
          hintsUsed: hintsUsed,
          wrongAttempts: wrongAttempts,
        ),
      );

  @override
  Future<Either<Failure, String?>> requestHint({
    required String conversationId,
    required String messageId,
  }) =>
      guard(() => _ds.requestHint(conversationId, messageId));

  @override
  Future<Either<Failure, List<PuzzleHistoryItem>>> getPuzzleHistory() =>
      guard(_ds.getPuzzleHistory);

  @override
  Future<Either<Failure, PuzzleStats>> getPuzzleStats() =>
      guard(_ds.getPuzzleStats);

  @override
  Future<Either<Failure, SolvePuzzleOutcome>> recordPracticeSolve({
    required PuzzleDifficulty difficulty,
    required int elapsedSeconds,
    required int hintsUsed,
    required int wrongAttempts,
    bool isDaily = false,
  }) =>
      guard(
        () => _ds.recordPracticeSolve(
          difficulty: difficulty,
          elapsedSeconds: elapsedSeconds,
          hintsUsed: hintsUsed,
          wrongAttempts: wrongAttempts,
          isDaily: isDaily,
        ),
      );
}
