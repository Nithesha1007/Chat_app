import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/secret/domain/entities/secret_entities.dart';
import 'package:namma_chat/features/secret/domain/repositories/secret_repository.dart';

class IsSecretSetUp implements UseCase<bool, IdParams> {
  IsSecretSetUp(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, bool>> call(IdParams p) => _repo.isSetUp(p.id);
}

class SecretWordParams extends Equatable {
  const SecretWordParams({required this.chatId, required this.word});
  final String chatId;
  final String word;
  @override
  List<Object?> get props => [chatId, word];
}

class SetSecretCodeWord implements UseCase<SecretSession, SecretWordParams> {
  SetSecretCodeWord(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, SecretSession>> call(SecretWordParams p) =>
      _repo.setCodeWord(p.chatId, p.word);
}

class VerifySecretCodeWord implements UseCase<SecretSession?, SecretWordParams> {
  VerifySecretCodeWord(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, SecretSession?>> call(SecretWordParams p) =>
      _repo.verify(p.chatId, p.word);
}

class ChangeSecretCodeWordParams extends Equatable {
  const ChangeSecretCodeWordParams({
    required this.chatId,
    required this.oldWord,
    required this.newWord,
  });
  final String chatId;
  final String oldWord;
  final String newWord;
  @override
  List<Object?> get props => [chatId, oldWord, newWord];
}

class ChangeSecretCodeWord implements UseCase<void, ChangeSecretCodeWordParams> {
  ChangeSecretCodeWord(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, void>> call(ChangeSecretCodeWordParams p) =>
      _repo.changeCodeWord(
        chatId: p.chatId,
        oldWord: p.oldWord,
        newWord: p.newWord,
      );
}

class RemoveSecretSpace implements UseCase<void, IdParams> {
  RemoveSecretSpace(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.remove(p.id);
}

class ListSecretChatIds implements UseCase<List<String>, NoParams> {
  ListSecretChatIds(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, List<String>>> call(NoParams p) =>
      _repo.listSetupChatIds();
}

class GetSecretMessages implements UseCase<List<SecretMessage>, SecretSession> {
  GetSecretMessages(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, List<SecretMessage>>> call(SecretSession s) =>
      _repo.getMessages(s);
}

class SendSecretParams extends Equatable {
  const SendSecretParams({
    required this.session,
    required this.text,
    this.isMe = true,
  });
  final SecretSession session;
  final String text;
  final bool isMe;
  @override
  List<Object?> get props => [session, text, isMe];
}

class SendSecretMessage implements UseCase<SecretMessage, SendSecretParams> {
  SendSecretMessage(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, SecretMessage>> call(SendSecretParams p) =>
      _repo.send(p.session, p.text, isMe: p.isMe);
}

class DeleteSecretParams extends Equatable {
  const DeleteSecretParams({required this.session, required this.id});
  final SecretSession session;
  final String id;
  @override
  List<Object?> get props => [session, id];
}

class DeleteSecretMessage implements UseCase<void, DeleteSecretParams> {
  DeleteSecretMessage(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, void>> call(DeleteSecretParams p) =>
      _repo.delete(p.session, p.id);
}

class ClearSecretMessages implements UseCase<void, SecretSession> {
  ClearSecretMessages(this._repo);
  final SecretRepository _repo;
  @override
  Future<Either<Failure, void>> call(SecretSession s) => _repo.clear(s);
}
