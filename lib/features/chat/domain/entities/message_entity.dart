import 'package:equatable/equatable.dart';

/// Tick state of a message you sent.
enum MessageStatus { sent, delivered, seen }

/// system = centered event line, like "You added Priya".
enum MessageType { text, image, video, document, voice, system }

class MessageEntity extends Equatable {
  const MessageEntity({
    required this.id,
    required this.conversationId,
    required this.text,
    required this.time,
    required this.isMe,
    this.status = MessageStatus.sent,
    this.type = MessageType.text,
    this.mediaPath,
    this.fileName,
    this.fileSize,
    this.durationMs,
    this.senderName,
    this.replyToId,
    this.replyToText,
    this.replyToIsMe = false,
    this.replyToSender,
    this.isEdited = false,
    this.isDeleted = false,
    this.isForwarded = false,
    this.isStarred = false,
    this.reactions = const {},
    this.transcript,
  });

  final String id;
  final String conversationId;

  /// Text message = the text. Photo / video = optional caption.
  /// System message = the event line.
  final String text;
  final DateTime time;
  final bool isMe;
  final MessageStatus status;

  // attachment
  final MessageType type;
  final String? mediaPath;
  final String? fileName;
  final int? fileSize;
  final int? durationMs;

  /// Who wrote it (group chats, incoming messages).
  final String? senderName;

  // reply
  final String? replyToId;
  final String? replyToText;
  final bool replyToIsMe;
  final String? replyToSender;

  final bool isEdited;
  final bool isDeleted;
  final bool isForwarded;
  final bool isStarred;
  final Map<String, String> reactions;
  final String? transcript;

  bool get isSystem => type == MessageType.system;
  bool get hasAttachment => type != MessageType.text && type != MessageType.system;

  /// One line used in the chat list, reply previews and lists.
  String get previewText {
    if (isDeleted) return 'This message was deleted';
    switch (type) {
      case MessageType.text:
      case MessageType.system:
        return text;
      case MessageType.image:
        return text.isEmpty ? '📷 Photo' : '📷 $text';
      case MessageType.video:
        return text.isEmpty ? '🎥 Video' : '🎥 $text';
      case MessageType.document:
        return '📄 ${fileName ?? 'Document'}';
      case MessageType.voice:
        return '🎤 Voice message';
    }
  }

  @override
  List<Object?> get props => [
        id,
        conversationId,
        text,
        time,
        isMe,
        status,
        type,
        mediaPath,
        fileName,
        fileSize,
        durationMs,
        senderName,
        replyToId,
        replyToText,
        replyToIsMe,
        replyToSender,
        isEdited,
        isDeleted,
        isForwarded,
        isStarred,
        reactions,
        transcript,
      ];
}
