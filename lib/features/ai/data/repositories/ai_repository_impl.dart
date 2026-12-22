import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/ai/data/datasources/ai_mock_data_source.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_message_entity.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/domain/repositories/ai_repository.dart';

class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl(this._dataSource);
  final AiDataSource _dataSource;

  @override
  Future<Either<Failure, AiMessageEntity>> getReply(String prompt) =>
      guard<AiMessageEntity>(() => _dataSource.getReply(prompt));

  @override
  Future<Either<Failure, AiResult>> run(AiRequest request) =>
      guard<AiResult>(() => _dataSource.run(request));
}
