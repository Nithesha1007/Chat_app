import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/entities/media_item.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/message_search_result.dart';
import 'package:namma_chat/features/chat/domain/entities/starred_message.dart';

abstract class ChatRepository {
  Future<Either<Failure, List<ConversationEntity>>> getConversations();

  Future<Either<Failure, List<MessageEntity>>> getMessages(String conversationId);

  Future<Either<Failure, MessageEntity>> sendMessage({
    required String conversationId,
    required String text,
    bool isMe = true,
    MessageEntity? replyTo,
    bool isForwarded = false,
    AttachmentData? attachment,
  });

  Future<Either<Failure, void>> editMessage({
    required String conversationId,
    required String messageId,
    required String text,
  });

  Future<Either<Failure, void>> deleteMessage({
    required String conversationId,
    required String messageId,
    required bool forEveryone,
  });

  Future<Either<Failure, void>> toggleReaction({
    required String conversationId,
    required String messageId,
    required String userKey,
    required String emoji,
  });

  /// Moves all MY messages in this chat up to [status] (sent -> delivered -> seen).
  Future<Either<Failure, void>> updateMessageStatus({
    required String conversationId,
    required MessageStatus status,
  });

  Future<Either<Failure, void>> toggleStar({
    required String conversationId,
    required String messageId,
  });

  Future<Either<Failure, List<StarredMessage>>> getStarredMessages();

  Future<Either<Failure, void>> toggleMute(String conversationId);
  Future<Either<Failure, void>> toggleBlock(String conversationId);

  /// Removes all messages but keeps the chat in the list.
  Future<Either<Failure, void>> clearChat(String conversationId);

  Future<Either<Failure, List<MessageSearchResult>>> searchMessages(String query);

  // ---------- groups ----------
  Future<Either<Failure, ConversationEntity>> createGroup({
    required String name,
    required String description,
    String? photoPath,
    required List<GroupMember> members,
  });

  Future<Either<Failure, void>> updateGroupInfo({
    required String conversationId,
    String? name,
    String? description,
    String? photoPath,
    bool clearPhoto = false,
  });

  Future<Either<Failure, void>> addGroupMembers({
    required String conversationId,
    required List<GroupMember> members,
  });

  Future<Either<Failure, void>> removeGroupMember({
    required String conversationId,
    required String memberId,
  });

  Future<Either<Failure, void>> setGroupAdmin({
    required String conversationId,
    required String memberId,
    required bool isAdmin,
  });

  Future<Either<Failure, void>> leaveGroup(String conversationId);

  Future<Either<Failure, void>> togglePin(String conversationId);
  Future<Either<Failure, void>> toggleArchive(String conversationId);
  Future<Either<Failure, void>> markAsRead(String conversationId);
  Future<Either<Failure, void>> deleteConversation(String conversationId);

  /// Opens the existing chat with this contact, or creates a new one.
  Future<Either<Failure, ConversationEntity>> startConversation({
    required String contactId,
    required String name,
    bool isOnline = false,
  });

  Future<Either<Failure, void>> renameConversationByContact({
    required String contactId,
    required String name,
  });

  Future<Either<Failure, List<MediaItem>>> getMediaItems();
  Future<Either<Failure, void>> deleteMediaFiles(List<String> paths);
  Future<Either<Failure, void>> clearMediaOfChat(String conversationId);
  Future<Either<Failure, void>> saveTranscript({
    required String conversationId,
    required String messageId,
    required String transcript,
  });
  Future<Either<Failure, void>> addVoiceReaction({
    required String conversationId,
    required String messageId,
    required VoiceReaction reaction,
  });
  Future<Either<Failure, void>> addDoodleReaction({
    required String conversationId,
    required String messageId,
    required DoodleReaction reaction,
  });
  Future<Either<Failure, void>> votePoll({
    required String conversationId,
    required String messageId,
    required String optionId,
    String userKey = 'me',
  });
  Future<Either<Failure, void>> recordChallengeTap({
    required String conversationId,
    required String messageId,
    required ChallengeEntry entry,
  });
}
