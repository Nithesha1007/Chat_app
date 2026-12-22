import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/domain/repositories/ai_repository.dart';

class RunAiTool implements UseCase<AiResult, AiRequest> {
  RunAiTool(this._repository);
  final AiRepository _repository;

  @override
  Future<Either<Failure, AiResult>> call(AiRequest request) =>
      _repository.run(request);
}
