import 'package:equatable/equatable.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';

/// Tick state of a message you sent.
enum MessageStatus { sent, delivered, seen }

/// system = centered event line, like "You added Priya".
enum MessageType {
  text,
  image,
  video,
  document,
  voice,
  system,
  canvas,
  poll,
  challenge,
  puzzle,
}

class ReactionLogEntry extends Equatable {
  const ReactionLogEntry({
    required this.user,
    required this.emoji,
    required this.time,
  });

  final String user;
  final String emoji;
  final DateTime time;

  @override
  List<Object?> get props => [user, emoji, time];
}

class VoiceReaction extends Equatable {
  const VoiceReaction({
    required this.id,
    required this.user,
    required this.path,
    required this.durationMs,
    this.waveform = const [],
  });

  final String id;
  final String user;
  final String path;
  final int durationMs;
  final List<double> waveform;

  @override
  List<Object?> get props => [id, user, path, durationMs, waveform];
}

class DoodleReaction extends Equatable {
  const DoodleReaction({
    required this.id,
    required this.user,
    required this.path,
  });

  final String id;
  final String user;
  final String path;

  @override
  List<Object?> get props => [id, user, path];
}

class PollOption extends Equatable {
  const PollOption({
    required this.id,
    required this.text,
    this.emoji,
  });

  final String id;
  final String text;
  final String? emoji;

  @override
  List<Object?> get props => [id, text, emoji];
}

class PollData extends Equatable {
  const PollData({
    required this.question,
    required this.options,
    this.multipleAnswers = false,
    this.votes = const {},
  });

  final String question;
  final List<PollOption> options;
  final bool multipleAnswers;
  final Map<String, List<String>> votes;

  int get totalVotes =>
      votes.values.fold<int>(0, (sum, list) => sum + list.length);

  PollData copyWith({Map<String, List<String>>? votes}) => PollData(
        question: question,
        options: options,
        multipleAnswers: multipleAnswers,
        votes: votes ?? this.votes,
      );

  @override
  List<Object?> get props => [question, options, multipleAnswers, votes];
}

class ChallengeEntry extends Equatable {
  const ChallengeEntry({
    required this.user,
    required this.reactionMs,
  });

  final String user;
  final int reactionMs;

  @override
  List<Object?> get props => [user, reactionMs];
}

class ChallengeData extends Equatable {
  const ChallengeData({
    required this.emoji,
    required this.createdAt,
    this.entries = const [],
  });

  final String emoji;
  final DateTime createdAt;
  final List<ChallengeEntry> entries;

  ChallengeData copyWith({List<ChallengeEntry>? entries}) => ChallengeData(
        emoji: emoji,
        createdAt: createdAt,
        entries: entries ?? this.entries,
      );

  @override
  List<Object?> get props => [emoji, createdAt, entries];
}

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
    this.reactionLog = const [],
    this.voiceReactions = const [],
    this.doodleReactions = const [],
    this.isDoodle = false,
    this.poll,
    this.challenge,
    this.puzzle,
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
  final List<ReactionLogEntry> reactionLog;
  final List<VoiceReaction> voiceReactions;
  final List<DoodleReaction> doodleReactions;
  final bool isDoodle;
  final PollData? poll;
  final ChallengeData? challenge;
  final PuzzlePayload? puzzle;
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
      case MessageType.canvas:
        return '🎨 Canvas: ${text.isEmpty ? 'Untitled' : text}';
      case MessageType.poll:
        return '📊 Poll: ${poll?.question ?? text}';
      case MessageType.challenge:
        return '⚡ Reaction challenge: ${challenge?.emoji ?? text}';
      case MessageType.puzzle:
        return '🧩 Puzzle message';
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
        reactionLog,
        voiceReactions,
        doodleReactions,
        isDoodle,
        poll,
        challenge,
        puzzle,
        transcript,
      ];
}
