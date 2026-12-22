import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_message_entity.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';

/// Interface ready for Phase 4 Gemini backend swap without changing domain/UI.
abstract class AiRepository {
  Future<Either<Failure, AiMessageEntity>> getReply(String prompt);
  Future<Either<Failure, AiResult>> run(AiRequest request);
}
