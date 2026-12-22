import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

/// One hit of "search messages" on the Chats tab.
class MessageSearchResult extends Equatable {
  const MessageSearchResult({required this.message, required this.conversationName});

  final MessageEntity message;
  final String conversationName;

  @override
  List<Object?> get props => [message, conversationName];
}
