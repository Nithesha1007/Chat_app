import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

class StarredMessage extends Equatable {
  const StarredMessage({required this.message, required this.conversationName});

  final MessageEntity message;
  final String conversationName;

  @override
  List<Object?> get props => [message, conversationName];
}
