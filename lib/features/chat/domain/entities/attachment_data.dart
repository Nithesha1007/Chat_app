import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

/// A file that is about to be sent (already saved inside the app).
class AttachmentData extends Equatable {
  const AttachmentData({
    required this.type,
    required this.path,
    this.fileName,
    this.fileSize,
    this.durationMs,
  });

  final MessageType type;
  final String path;
  final String? fileName;
  final int? fileSize;
  final int? durationMs;

  @override
  List<Object?> get props => [type, path, fileName, fileSize, durationMs];
}
