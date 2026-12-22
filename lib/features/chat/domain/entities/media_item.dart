import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

class MediaItem extends Equatable {
  const MediaItem({
    required this.messageId,
    required this.conversationId,
    required this.conversationName,
    required this.type,
    required this.path,
    required this.fileName,
    required this.sizeBytes,
    required this.time,
  });

  final String messageId;
  final String conversationId;
  final String conversationName;
  final MessageType type;
  final String path;
  final String fileName;
  final int sizeBytes;
  final DateTime time;

  @override
  List<Object?> get props => [
        messageId,
        conversationId,
        conversationName,
        type,
        path,
        fileName,
        sizeBytes,
        time,
      ];
}
