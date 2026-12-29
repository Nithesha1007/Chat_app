import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/secret/data/datasources/secret_local_data_source.dart';
import 'package:namma_chat/features/secret/domain/entities/secret_entities.dart';
import 'package:namma_chat/features/secret/domain/repositories/secret_repository.dart';

class SecretRepositoryImpl implements SecretRepository {
  SecretRepositoryImpl(this._dataSource);
  final SecretDataSource _dataSource;

  @override
  Future<Either<Failure, bool>> isSetUp(String chatId) =>
      guard<bool>(() => _dataSource.isSetUp(chatId));

  @override
  Future<Either<Failure, SecretSession>> setCodeWord(
    String chatId,
    String word,
  ) =>
      guard<SecretSession>(() => _dataSource.setCodeWord(chatId, word));

  @override
  Future<Either<Failure, SecretSession?>> verify(String chatId, String word) =>
      guard<SecretSession?>(() => _dataSource.verify(chatId, word));

  @override
  Future<Either<Failure, void>> changeCodeWord({
    required String chatId,
    required String oldWord,
    required String newWord,
  }) =>
      guard(() => _dataSource.changeCodeWord(
            chatId: chatId,
            oldWord: oldWord,
            newWord: newWord,
          ));

  @override
  Future<Either<Failure, void>> remove(String chatId) =>
      guard(() => _dataSource.remove(chatId));

  @override
  Future<Either<Failure, List<String>>> listSetupChatIds() =>
      guard<List<String>>(() => _dataSource.listSetupChatIds());

  @override
  Future<Either<Failure, List<SecretMessage>>> getMessages(
    SecretSession session,
  ) =>
      guard<List<SecretMessage>>(() => _dataSource.getMessages(session));

  @override
  Future<Either<Failure, SecretMessage>> send(
    SecretSession session,
    String text, {
    bool isMe = true,
  }) =>
      guard<SecretMessage>(
          () => _dataSource.send(session, text, isMe: isMe));

  @override
  Future<Either<Failure, void>> delete(SecretSession session, String id) =>
      guard(() => _dataSource.delete(session, id));

  @override
  Future<Either<Failure, void>> clear(SecretSession session) =>
      guard(() => _dataSource.clear(session));
}
