import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_message_entity.dart';
import 'package:namma_chat/features/ai/domain/repositories/ai_repository.dart';

class GetAiReply implements UseCase<AiMessageEntity, String> {
  GetAiReply(this._repo);
  final AiRepository _repo;
  @override
  Future<Either<Failure, AiMessageEntity>> call(String prompt) => _repo.getReply(prompt);
}
