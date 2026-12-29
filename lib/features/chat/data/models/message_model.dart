import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/puzzles/data/models/puzzle_model.dart';
import 'package:namma_chat/features/puzzles/domain/entities/puzzle_entities.dart';

class MessageModel extends MessageEntity {
  const MessageModel({
    required super.id,
    required super.conversationId,
    required super.text,
    required super.time,
    required super.isMe,
    super.status,
    super.type,
    super.mediaPath,
    super.fileName,
    super.fileSize,
    super.durationMs,
    super.senderName,
    super.replyToId,
    super.replyToText,
    super.replyToIsMe,
    super.replyToSender,
    super.isEdited,
    super.isDeleted,
    super.isForwarded,
    super.isStarred,
    super.reactions,
    super.reactionLog,
    super.voiceReactions,
    super.doodleReactions,
    super.isDoodle,
    super.poll,
    super.challenge,
    super.puzzle,
    super.transcript,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) => MessageModel(
        id: json['id'] as String,
        conversationId: json['conversationId'] as String,
        text: json['text'] as String,
        time: DateTime.parse(json['time'] as String).toLocal(),
        isMe: json['isMe'] as bool,
        status: MessageStatus.values.firstWhere(
          (s) => s.name == json['status'],
          orElse: () => MessageStatus.seen,
        ),
        type: MessageType.values.firstWhere(
          (t) => t.name == json['type'],
          orElse: () => MessageType.text,
        ),
        mediaPath: json['mediaPath'] as String?,
        fileName: json['fileName'] as String?,
        fileSize: json['fileSize'] as int?,
        durationMs: json['durationMs'] as int?,
        senderName: json['senderName'] as String?,
        replyToId: json['replyToId'] as String?,
        replyToText: json['replyToText'] as String?,
        replyToIsMe: (json['replyToIsMe'] as bool?) ?? false,
        replyToSender: json['replyToSender'] as String?,
        isEdited: (json['isEdited'] as bool?) ?? false,
        isDeleted: (json['isDeleted'] as bool?) ?? false,
        isForwarded: (json['isForwarded'] as bool?) ?? false,
        isStarred: (json['isStarred'] as bool?) ?? false,
        reactions: Map<String, String>.from((json['reactions'] as Map?) ?? const {}),
        reactionLog: ((json['reactionLog'] as List?) ?? const [])
            .map((e) => ReactionLogEntry(
                  user: e['user'] as String,
                  emoji: e['emoji'] as String,
                  time: DateTime.parse(e['time'] as String).toLocal(),
                ))
            .toList(),
        voiceReactions: ((json['voiceReactions'] as List?) ?? const [])
            .map((e) => VoiceReaction(
                  id: e['id'] as String,
                  user: e['user'] as String,
                  path: e['path'] as String,
                  durationMs: e['durationMs'] as int,
                  waveform: ((e['waveform'] as List?) ?? const [])
                      .map((n) => (n as num).toDouble())
                      .toList(),
                ))
            .toList(),
        doodleReactions: ((json['doodleReactions'] as List?) ?? const [])
            .map((e) => DoodleReaction(
                  id: e['id'] as String,
                  user: e['user'] as String,
                  path: e['path'] as String,
                ))
            .toList(),
        isDoodle: (json['isDoodle'] as bool?) ?? false,
        poll: json['poll'] == null
            ? null
            : PollData(
                question: json['poll']['question'] as String,
                multipleAnswers:
                    (json['poll']['multipleAnswers'] as bool?) ?? false,
                options: ((json['poll']['options'] as List?) ?? const [])
                    .map((o) => PollOption(
                          id: o['id'] as String,
                          text: o['text'] as String,
                          emoji: o['emoji'] as String?,
                        ))
                    .toList(),
                votes: {
                  for (final entry
                      in ((json['poll']['votes'] as Map?) ?? const {}).entries)
                    entry.key as String:
                        List<String>.from(entry.value as List),
                },
              ),
        challenge: json['challenge'] == null
            ? null
            : ChallengeData(
                emoji: json['challenge']['emoji'] as String,
                createdAt:
                    DateTime.parse(json['challenge']['createdAt'] as String)
                        .toLocal(),
                entries: ((json['challenge']['entries'] as List?) ?? const [])
                    .map((c) => ChallengeEntry(
                          user: c['user'] as String,
                          reactionMs: c['reactionMs'] as int,
                        ))
                    .toList(),
              ),
        puzzle: json['puzzle'] == null
            ? null
            : PuzzleModel.payloadFromJson(
                Map<String, dynamic>.from(json['puzzle'] as Map),
              ),
        transcript: json['transcript'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'conversationId': conversationId,
        'text': text,
        'time': time.toUtc().toIso8601String(),
        'isMe': isMe,
        'status': status.name,
        'type': type.name,
        'mediaPath': mediaPath,
        'fileName': fileName,
        'fileSize': fileSize,
        'durationMs': durationMs,
        'senderName': senderName,
        'replyToId': replyToId,
        'replyToText': replyToText,
        'replyToIsMe': replyToIsMe,
        'replyToSender': replyToSender,
        'isEdited': isEdited,
        'isDeleted': isDeleted,
        'isForwarded': isForwarded,
        'isStarred': isStarred,
        'reactions': reactions,
        if (reactionLog.isNotEmpty)
          'reactionLog': [
            for (final r in reactionLog)
              {
                'user': r.user,
                'emoji': r.emoji,
                'time': r.time.toUtc().toIso8601String(),
              }
          ],
        if (voiceReactions.isNotEmpty)
          'voiceReactions': [
            for (final v in voiceReactions)
              {
                'id': v.id,
                'user': v.user,
                'path': v.path,
                'durationMs': v.durationMs,
                'waveform': v.waveform,
              }
          ],
        if (doodleReactions.isNotEmpty)
          'doodleReactions': [
            for (final d in doodleReactions)
              {'id': d.id, 'user': d.user, 'path': d.path}
          ],
        if (isDoodle) 'isDoodle': isDoodle,
        if (poll != null)
          'poll': {
            'question': poll!.question,
            'multipleAnswers': poll!.multipleAnswers,
            'options': [
              for (final o in poll!.options)
                {'id': o.id, 'text': o.text, if (o.emoji != null) 'emoji': o.emoji}
            ],
            'votes': poll!.votes,
          },
        if (challenge != null)
          'challenge': {
            'emoji': challenge!.emoji,
            'createdAt': challenge!.createdAt.toUtc().toIso8601String(),
            'entries': [
              for (final c in challenge!.entries)
                {'user': c.user, 'reactionMs': c.reactionMs}
            ],
          },
        if (puzzle != null) 'puzzle': PuzzleModel.payloadToJson(puzzle!),
        if (transcript != null) 'transcript': transcript,
      };

  MessageModel copyWith({
    String? text,
    MessageStatus? status,
    bool? isEdited,
    bool? isDeleted,
    bool? isStarred,
    Map<String, String>? reactions,
    List<ReactionLogEntry>? reactionLog,
    List<VoiceReaction>? voiceReactions,
    List<DoodleReaction>? doodleReactions,
    PollData? poll,
    ChallengeData? challenge,
    PuzzlePayload? puzzle,
    String? transcript,
  }) =>
      MessageModel(
        id: id,
        conversationId: conversationId,
        text: text ?? this.text,
        time: time,
        isMe: isMe,
        status: status ?? this.status,
        type: type,
        mediaPath: mediaPath,
        fileName: fileName,
        fileSize: fileSize,
        durationMs: durationMs,
        senderName: senderName,
        replyToId: replyToId,
        replyToText: replyToText,
        replyToIsMe: replyToIsMe,
        replyToSender: replyToSender,
        isEdited: isEdited ?? this.isEdited,
        isDeleted: isDeleted ?? this.isDeleted,
        isForwarded: isForwarded,
        isStarred: isStarred ?? this.isStarred,
        reactions: reactions ?? this.reactions,
        reactionLog: reactionLog ?? this.reactionLog,
        voiceReactions: voiceReactions ?? this.voiceReactions,
        doodleReactions: doodleReactions ?? this.doodleReactions,
        isDoodle: isDoodle,
        poll: poll ?? this.poll,
        challenge: challenge ?? this.challenge,
        puzzle: puzzle ?? this.puzzle,
        transcript: transcript ?? this.transcript,
      );
}
