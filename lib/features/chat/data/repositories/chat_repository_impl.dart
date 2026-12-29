import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/chat/data/datasources/chat_local_data_source.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/entities/media_item.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/message_search_result.dart';
import 'package:namma_chat/features/chat/domain/entities/starred_message.dart';
import 'package:namma_chat/features/chat/domain/repositories/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl(this._dataSource);
  final ChatDataSource _dataSource;

  @override
  Future<Either<Failure, List<ConversationEntity>>> getConversations() =>
      guard<List<ConversationEntity>>(() => _dataSource.getConversations());

  @override
  Future<Either<Failure, List<MessageEntity>>> getMessages(String conversationId) =>
      guard<List<MessageEntity>>(() => _dataSource.getMessages(conversationId));

  @override
  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String text,
    bool isMe = true,
    MessageEntity? replyTo,
    bool isForwarded = false,
    AttachmentData? attachment,
  }) =>
      guard<MessageEntity>(() => _dataSource.sendMessage(
            conversationId: conversationId,
            text: text,
            isMe: isMe,
            replyTo: replyTo,
            isForwarded: isForwarded,
            attachment: attachment,
          ));

  @override
  Future<Either<Failure, void>> editMessage({
    required String conversationId,
    required String messageId,
    required String text,
  }) =>
      guard(() => _dataSource.editMessage(conversationId, messageId, text));

  @override
  Future<Either<Failure, void>> deleteMessage({
    required String conversationId,
    required String messageId,
    required bool forEveryone,
  }) =>
      guard(() => _dataSource.deleteMessage(conversationId, messageId, forEveryone));

  @override
  Future<Either<Failure, void>> toggleReaction({
    required String conversationId,
    required String messageId,
    required String userKey,
    required String emoji,
  }) =>
      guard(() => _dataSource.toggleReaction(conversationId, messageId, userKey, emoji));

  @override
  Future<Either<Failure, void>> updateMessageStatus({
    required String conversationId,
    required MessageStatus status,
  }) =>
      guard(() => _dataSource.updateStatus(conversationId, status));

  @override
  Future<Either<Failure, void>> toggleStar({
    required String conversationId,
    required String messageId,
  }) =>
      guard(() => _dataSource.toggleStar(conversationId, messageId));

  @override
  Future<Either<Failure, List<StarredMessage>>> getStarredMessages() =>
      guard<List<StarredMessage>>(() => _dataSource.getStarredMessages());

  @override
  Future<Either<Failure, void>> toggleMute(String id) =>
      guard(() => _dataSource.toggleMute(id));

  @override
  Future<Either<Failure, void>> toggleBlock(String id) =>
      guard(() => _dataSource.toggleBlock(id));

  @override
  Future<Either<Failure, void>> clearChat(String id) =>
      guard(() => _dataSource.clearChat(id));

  @override
  Future<Either<Failure, List<MessageSearchResult>>> searchMessages(String query) =>
      guard<List<MessageSearchResult>>(() => _dataSource.searchMessages(query));

  @override
  Future<Either<Failure, ConversationEntity>> createGroup({
    required String name,
    required String description,
    String? photoPath,
    required List<GroupMember> members,
  }) =>
      guard<ConversationEntity>(() => _dataSource.createGroup(
            name: name,
            description: description,
            photoPath: photoPath,
            members: members,
          ));

  @override
  Future<Either<Failure, void>> updateGroupInfo({
    required String conversationId,
    String? name,
    String? description,
    String? photoPath,
    bool clearPhoto = false,
  }) =>
      guard(() => _dataSource.updateGroupInfo(
            conversationId,
            name: name,
            description: description,
            photoPath: photoPath,
            clearPhoto: clearPhoto,
          ));

  @override
  Future<Either<Failure, void>> addGroupMembers({
    required String conversationId,
    required List<GroupMember> members,
  }) =>
      guard(() => _dataSource.addGroupMembers(conversationId, members));

  @override
  Future<Either<Failure, void>> removeGroupMember({
    required String conversationId,
    required String memberId,
  }) =>
      guard(() => _dataSource.removeGroupMember(conversationId, memberId));

  @override
  Future<Either<Failure, void>> setGroupAdmin({
    required String conversationId,
    required String memberId,
    required bool isAdmin,
  }) =>
      guard(() => _dataSource.setGroupAdmin(conversationId, memberId, isAdmin));

  @override
  Future<Either<Failure, void>> leaveGroup(String conversationId) =>
      guard(() => _dataSource.leaveGroup(conversationId));

  @override
  Future<Either<Failure, void>> togglePin(String id) =>
      guard(() => _dataSource.togglePin(id));

  @override
  Future<Either<Failure, void>> toggleArchive(String id) =>
      guard(() => _dataSource.toggleArchive(id));

  @override
  Future<Either<Failure, void>> markAsRead(String id) =>
      guard(() => _dataSource.markAsRead(id));

  @override
  Future<Either<Failure, void>> deleteConversation(String id) =>
      guard(() => _dataSource.deleteConversation(id));

  @override
  Future<Either<Failure, ConversationEntity>> startConversation({
    required String contactId,
    required String name,
    bool isOnline = false,
  }) =>
      guard<ConversationEntity>(() => _dataSource.startConversation(
            contactId: contactId,
            name: name,
            isOnline: isOnline,
          ));

  @override
  Future<Either<Failure, void>> renameConversationByContact({
    required String contactId,
    required String name,
  }) =>
      guard(() => _dataSource.renameByContact(contactId, name));

  @override
  Future<Either<Failure, List<MediaItem>>> getMediaItems() =>
      guard<List<MediaItem>>(() => _dataSource.getMediaItems());

  @override
  Future<Either<Failure, void>> deleteMediaFiles(List<String> paths) =>
      guard(() => _dataSource.deleteMediaFiles(paths));

  @override
  Future<Either<Failure, void>> clearMediaOfChat(String conversationId) =>
      guard(() => _dataSource.clearMediaOfChat(conversationId));

  @override
  Future<Either<Failure, void>> saveTranscript({
    required String conversationId,
    required String messageId,
    required String transcript,
  }) =>
      guard(() => _dataSource.saveTranscript(conversationId, messageId, transcript));

  @override
  Future<Either<Failure, void>> addVoiceReaction({
    required String conversationId,
    required String messageId,
    required VoiceReaction reaction,
  }) =>
      guard(() => _dataSource.addVoiceReaction(conversationId, messageId, reaction));

  @override
  Future<Either<Failure, void>> addDoodleReaction({
    required String conversationId,
    required String messageId,
    required DoodleReaction reaction,
  }) =>
      guard(() => _dataSource.addDoodleReaction(conversationId, messageId, reaction));

  @override
  Future<Either<Failure, void>> votePoll({
    required String conversationId,
    required String messageId,
    required String optionId,
    String userKey = 'me',
  }) =>
      guard(() => _dataSource.votePoll(conversationId, messageId, optionId, userKey));

  @override
  Future<Either<Failure, void>> recordChallengeTap({
    required String conversationId,
    required String messageId,
    required ChallengeEntry entry,
  }) =>
      guard(() => _dataSource.recordChallengeTap(conversationId, messageId, entry));
}
