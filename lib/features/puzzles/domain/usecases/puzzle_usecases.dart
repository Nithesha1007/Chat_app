import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';
import 'package:namma_chat/features/puzzles/domain/repositories/puzzle_repository.dart';

class CreatePuzzleParams extends Equatable {
  const CreatePuzzleParams(this.conversationId, this.payload);
  final String conversationId;
  final PuzzlePayload payload;
  @override
  List<Object?> get props => [conversationId, payload];
}

class CreatePuzzleMessage implements UseCase<MessageEntity, CreatePuzzleParams> {
  CreatePuzzleMessage(this._repo);
  final PuzzleRepository _repo;
  @override
  Future<Either<Failure, MessageEntity>> call(CreatePuzzleParams p) =>
      _repo.createPuzzleMessage(
        conversationId: p.conversationId,
        payload: p.payload,
      );
}

class SolvePuzzleParams extends Equatable {
  const SolvePuzzleParams({
    required this.conversationId,
    required this.messageId,
    required this.elapsedSeconds,
    required this.hintsUsed,
    required this.wrongAttempts,
  });

  final String conversationId;
  final String messageId;
  final int elapsedSeconds;
  final int hintsUsed;
  final int wrongAttempts;

  @override
  List<Object?> get props => [
        conversationId,
        messageId,
        elapsedSeconds,
        hintsUsed,
        wrongAttempts,
      ];
}

class SolvePuzzle implements UseCase<SolvePuzzleOutcome, SolvePuzzleParams> {
  SolvePuzzle(this._repo);
  final PuzzleRepository _repo;
  @override
  Future<Either<Failure, SolvePuzzleOutcome>> call(SolvePuzzleParams p) =>
      _repo.solvePuzzle(
        conversationId: p.conversationId,
        messageId: p.messageId,
        elapsedSeconds: p.elapsedSeconds,
        hintsUsed: p.hintsUsed,
        wrongAttempts: p.wrongAttempts,
      );
}

class RequestHintParams extends Equatable {
  const RequestHintParams(this.conversationId, this.messageId);
  final String conversationId;
  final String messageId;
  @override
  List<Object?> get props => [conversationId, messageId];
}

class RequestHint implements UseCase<String?, RequestHintParams> {
  RequestHint(this._repo);
  final PuzzleRepository _repo;
  @override
  Future<Either<Failure, String?>> call(RequestHintParams p) =>
      _repo.requestHint(
        conversationId: p.conversationId,
        messageId: p.messageId,
      );
}

class GetPuzzleHistory implements UseCase<List<PuzzleHistoryItem>, NoParams> {
  GetPuzzleHistory(this._repo);
  final PuzzleRepository _repo;
  @override
  Future<Either<Failure, List<PuzzleHistoryItem>>> call(NoParams p) =>
      _repo.getPuzzleHistory();
}

class GetPuzzleStats implements UseCase<PuzzleStats, NoParams> {
  GetPuzzleStats(this._repo);
  final PuzzleRepository _repo;
  @override
  Future<Either<Failure, PuzzleStats>> call(NoParams p) =>
      _repo.getPuzzleStats();
}
