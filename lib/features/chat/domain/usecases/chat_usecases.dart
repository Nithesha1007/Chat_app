import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/media_item.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/message_search_result.dart';
import 'package:namma_chat/features/chat/domain/entities/starred_message.dart';
import 'package:namma_chat/features/chat/domain/repositories/chat_repository.dart';

class GetConversations implements UseCase<List<ConversationEntity>, NoParams> {
  GetConversations(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, List<ConversationEntity>>> call(NoParams p) =>
      _repo.getConversations();
}

class GetMessages implements UseCase<List<MessageEntity>, IdParams> {
  GetMessages(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, List<MessageEntity>>> call(IdParams p) =>
      _repo.getMessages(p.id);
}

// ---------- send / forward / reply ----------
class SendMessageParams extends Equatable {
  const SendMessageParams({
    required this.conversationId,
    required this.text,
    this.isMe = true,
    this.replyTo,
    this.isForwarded = false,
    this.attachment,
  });
  final String conversationId;
  final String text;
  final bool isMe;
  final MessageEntity? replyTo;
  final bool isForwarded;
  final AttachmentData? attachment;

  @override
  List<Object?> get props =>
      [conversationId, text, isMe, replyTo, isForwarded, attachment];
}

class SendMessage implements UseCase<MessageEntity, SendMessageParams> {
  SendMessage(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, MessageEntity>> call(SendMessageParams p) =>
      _repo.sendMessage(
        conversationId: p.conversationId,
        text: p.text,
        isMe: p.isMe,
        replyTo: p.replyTo,
        isForwarded: p.isForwarded,
        attachment: p.attachment,
      );
}

// ---------- edit ----------
class EditMessageParams extends Equatable {
  const EditMessageParams({
    required this.conversationId,
    required this.messageId,
    required this.text,
  });
  final String conversationId;
  final String messageId;
  final String text;

  @override
  List<Object?> get props => [conversationId, messageId, text];
}

class EditMessage implements UseCase<void, EditMessageParams> {
  EditMessage(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(EditMessageParams p) => _repo.editMessage(
      conversationId: p.conversationId, messageId: p.messageId, text: p.text);
}

// ---------- delete ----------
class DeleteMessageParams extends Equatable {
  const DeleteMessageParams({
    required this.conversationId,
    required this.messageId,
    required this.forEveryone,
  });
  final String conversationId;
  final String messageId;
  final bool forEveryone;

  @override
  List<Object?> get props => [conversationId, messageId, forEveryone];
}

class DeleteMessage implements UseCase<void, DeleteMessageParams> {
  DeleteMessage(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(DeleteMessageParams p) => _repo.deleteMessage(
        conversationId: p.conversationId,
        messageId: p.messageId,
        forEveryone: p.forEveryone,
      );
}

// ---------- reaction ----------
class ToggleReactionParams extends Equatable {
  const ToggleReactionParams({
    required this.conversationId,
    required this.messageId,
    required this.userKey,
    required this.emoji,
  });
  final String conversationId;
  final String messageId;
  final String userKey;
  final String emoji;

  @override
  List<Object?> get props => [conversationId, messageId, userKey, emoji];
}

class ToggleReaction implements UseCase<void, ToggleReactionParams> {
  ToggleReaction(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(ToggleReactionParams p) => _repo.toggleReaction(
        conversationId: p.conversationId,
        messageId: p.messageId,
        userKey: p.userKey,
        emoji: p.emoji,
      );
}

// ---------- ticks ----------
class UpdateMessageStatusParams extends Equatable {
  const UpdateMessageStatusParams({required this.conversationId, required this.status});
  final String conversationId;
  final MessageStatus status;

  @override
  List<Object?> get props => [conversationId, status];
}

class UpdateMessageStatus implements UseCase<void, UpdateMessageStatusParams> {
  UpdateMessageStatus(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(UpdateMessageStatusParams p) =>
      _repo.updateMessageStatus(conversationId: p.conversationId, status: p.status);
}

// ---------- chat list actions ----------
class TogglePin implements UseCase<void, IdParams> {
  TogglePin(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.togglePin(p.id);
}

class ToggleArchive implements UseCase<void, IdParams> {
  ToggleArchive(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.toggleArchive(p.id);
}

class MarkAsRead implements UseCase<void, IdParams> {
  MarkAsRead(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.markAsRead(p.id);
}

class DeleteConversation implements UseCase<void, IdParams> {
  DeleteConversation(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.deleteConversation(p.id);
}

class StartConversationParams extends Equatable {
  const StartConversationParams({
    required this.contactId,
    required this.name,
    this.isOnline = false,
  });
  final String contactId;
  final String name;
  final bool isOnline;

  @override
  List<Object?> get props => [contactId, name, isOnline];
}

class StartConversation
    implements UseCase<ConversationEntity, StartConversationParams> {
  StartConversation(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, ConversationEntity>> call(StartConversationParams p) =>
      _repo.startConversation(contactId: p.contactId, name: p.name, isOnline: p.isOnline);
}

// ---------- star / saved messages ----------
class MessageRefParams extends Equatable {
  const MessageRefParams({required this.conversationId, required this.messageId});
  final String conversationId;
  final String messageId;

  @override
  List<Object?> get props => [conversationId, messageId];
}

class ToggleStar implements UseCase<void, MessageRefParams> {
  ToggleStar(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(MessageRefParams p) =>
      _repo.toggleStar(conversationId: p.conversationId, messageId: p.messageId);
}

class GetStarredMessages implements UseCase<List<StarredMessage>, NoParams> {
  GetStarredMessages(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, List<StarredMessage>>> call(NoParams p) =>
      _repo.getStarredMessages();
}

// ---------- chat info actions ----------
class ToggleMute implements UseCase<void, IdParams> {
  ToggleMute(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.toggleMute(p.id);
}

class ToggleBlock implements UseCase<void, IdParams> {
  ToggleBlock(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.toggleBlock(p.id);
}

class ClearChat implements UseCase<void, IdParams> {
  ClearChat(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.clearChat(p.id);
}

class SearchMessages implements UseCase<List<MessageSearchResult>, String> {
  SearchMessages(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, List<MessageSearchResult>>> call(String query) =>
      _repo.searchMessages(query);
}

class RenameConversationByContactParams extends Equatable {
  const RenameConversationByContactParams({
    required this.contactId,
    required this.name,
  });
  final String contactId;
  final String name;

  @override
  List<Object?> get props => [contactId, name];
}

class RenameConversationByContact
    implements UseCase<void, RenameConversationByContactParams> {
  RenameConversationByContact(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(RenameConversationByContactParams p) =>
      _repo.renameConversationByContact(contactId: p.contactId, name: p.name);
}

class GetMediaItems implements UseCase<List<MediaItem>, NoParams> {
  GetMediaItems(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, List<MediaItem>>> call(NoParams p) => _repo.getMediaItems();
}

class DeleteMediaFiles implements UseCase<void, List<String>> {
  DeleteMediaFiles(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(List<String> paths) =>
      _repo.deleteMediaFiles(paths);
}

class ClearMediaOfChat implements UseCase<void, IdParams> {
  ClearMediaOfChat(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.clearMediaOfChat(p.id);
}

class SaveTranscriptParams extends Equatable {
  const SaveTranscriptParams({
    required this.conversationId,
    required this.messageId,
    required this.transcript,
  });

  final String conversationId;
  final String messageId;
  final String transcript;

  @override
  List<Object?> get props => [conversationId, messageId, transcript];
}

class SaveTranscript implements UseCase<void, SaveTranscriptParams> {
  SaveTranscript(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(SaveTranscriptParams p) =>
      _repo.saveTranscript(
        conversationId: p.conversationId,
        messageId: p.messageId,
        transcript: p.transcript,
      );
}

class AddVoiceReactionParams extends Equatable {
  const AddVoiceReactionParams(this.conversationId, this.messageId, this.reaction);
  final String conversationId;
  final String messageId;
  final VoiceReaction reaction;
  @override
  List<Object?> get props => [conversationId, messageId, reaction];
}

class AddVoiceReaction implements UseCase<void, AddVoiceReactionParams> {
  AddVoiceReaction(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(AddVoiceReactionParams p) =>
      _repo.addVoiceReaction(
        conversationId: p.conversationId,
        messageId: p.messageId,
        reaction: p.reaction,
      );
}

class AddDoodleReactionParams extends Equatable {
  const AddDoodleReactionParams(this.conversationId, this.messageId, this.reaction);
  final String conversationId;
  final String messageId;
  final DoodleReaction reaction;
  @override
  List<Object?> get props => [conversationId, messageId, reaction];
}

class AddDoodleReaction implements UseCase<void, AddDoodleReactionParams> {
  AddDoodleReaction(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(AddDoodleReactionParams p) =>
      _repo.addDoodleReaction(
        conversationId: p.conversationId,
        messageId: p.messageId,
        reaction: p.reaction,
      );
}

class VotePollParams extends Equatable {
  const VotePollParams(this.conversationId, this.messageId, this.optionId, {this.userKey = 'me'});
  final String conversationId;
  final String messageId;
  final String optionId;
  final String userKey;
  @override
  List<Object?> get props => [conversationId, messageId, optionId, userKey];
}

class VotePoll implements UseCase<void, VotePollParams> {
  VotePoll(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(VotePollParams p) => _repo.votePoll(
        conversationId: p.conversationId,
        messageId: p.messageId,
        optionId: p.optionId,
        userKey: p.userKey,
      );
}

class RecordChallengeTapParams extends Equatable {
  const RecordChallengeTapParams(this.conversationId, this.messageId, this.entry);
  final String conversationId;
  final String messageId;
  final ChallengeEntry entry;
  @override
  List<Object?> get props => [conversationId, messageId, entry];
}

class RecordChallengeTap implements UseCase<void, RecordChallengeTapParams> {
  RecordChallengeTap(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(RecordChallengeTapParams p) =>
      _repo.recordChallengeTap(
        conversationId: p.conversationId,
        messageId: p.messageId,
        entry: p.entry,
      );
}
