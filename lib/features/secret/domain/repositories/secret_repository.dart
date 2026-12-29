import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/secret/domain/entities/secret_entities.dart';

abstract class SecretRepository {
  Future<Either<Failure, bool>> isSetUp(String chatId);
  Future<Either<Failure, SecretSession>> setCodeWord(String chatId, String word);
  Future<Either<Failure, SecretSession?>> verify(String chatId, String word);
  Future<Either<Failure, void>> changeCodeWord({
    required String chatId,
    required String oldWord,
    required String newWord,
  });
  Future<Either<Failure, void>> remove(String chatId);
  Future<Either<Failure, List<String>>> listSetupChatIds();
  Future<Either<Failure, List<SecretMessage>>> getMessages(SecretSession session);
  Future<Either<Failure, SecretMessage>> send(
    SecretSession session,
    String text, {
    bool isMe = true,
  });
  Future<Either<Failure, void>> delete(SecretSession session, String id);
  Future<Either<Failure, void>> clear(SecretSession session);
}
