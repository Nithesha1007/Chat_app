import 'package:equatable/equatable.dart';

enum AiToolType {
  smartReply,
  rewrite,
  grammar,
  translate,
  explainSimply,
  summarizeChat,
  extractTasks,
  describeImage,
  summarizeDocument,
  transcribeVoice,
}

class AiChatLine extends Equatable {
  const AiChatLine({
    required this.sender,
    required this.text,
    required this.time,
  });

  final String sender;
  final String text;
  final DateTime time;

  @override
  List<Object?> get props => [sender, text, time];
}

class AiTask extends Equatable {
  const AiTask({required this.title, this.due});

  final String title;
  final String? due;

  @override
  List<Object?> get props => [title, due];
}

class AiRequest extends Equatable {
  const AiRequest({
    required this.tool,
    this.text,
    this.tone,
    this.language,
    this.chatLines,
    this.filePath,
    this.fileName,
  });

  final AiToolType tool;
  final String? text;
  final String? tone;
  final String? language;
  final List<AiChatLine>? chatLines;
  final String? filePath;
  final String? fileName;

  @override
  List<Object?> get props => [
        tool,
        text,
        tone,
        language,
        chatLines,
        filePath,
        fileName,
      ];
}

class AiResult extends Equatable {
  const AiResult({
    this.text,
    this.items = const [],
    this.tasks = const [],
  });

  final String? text;
  final List<String> items;
  final List<AiTask> tasks;

  @override
  List<Object?> get props => [text, items, tasks];
}
