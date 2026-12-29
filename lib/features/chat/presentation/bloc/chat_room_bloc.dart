import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/attachment_data.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/reaction_catalog.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';

// ---------- events ----------
sealed class ChatRoomEvent extends Equatable {
  const ChatRoomEvent();
  @override
  List<Object?> get props => [];
}

class ChatRoomStarted extends ChatRoomEvent {
  const ChatRoomStarted(this.conversationId, {this.unreadCount = 0, this.jumpToMessageId});
  final String conversationId;

  /// open the chat scrolled to this message (from search / starred)
  final String? jumpToMessageId;

  /// unread messages when the chat was opened (for the "new messages" line)
  final int unreadCount;
  @override
  List<Object?> get props => [conversationId, unreadCount, jumpToMessageId];
}

/// Load messages again (after Clear chat in Chat info).
class ChatRoomRefreshed extends ChatRoomEvent {
  const ChatRoomRefreshed();
}

/// Send text. If a reply is selected (state.replyingTo) it is attached.
class ChatMessageSent extends ChatRoomEvent {
  const ChatMessageSent(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

/// Send a photo / video / document / voice message (+ optional caption).
class ChatAttachmentSent extends ChatRoomEvent {
  const ChatAttachmentSent(this.attachment, {this.caption = ''});
  final AttachmentData attachment;
  final String caption;
  @override
  List<Object?> get props => [attachment, caption];
}

class ChatMessageEdited extends ChatRoomEvent {
  const ChatMessageEdited(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class ChatReplyStarted extends ChatRoomEvent {
  const ChatReplyStarted(this.message);
  final MessageEntity message;
  @override
  List<Object?> get props => [message];
}

class ChatEditStarted extends ChatRoomEvent {
  const ChatEditStarted(this.message);
  final MessageEntity message;
  @override
  List<Object?> get props => [message];
}

class ChatComposerCancelled extends ChatRoomEvent {
  const ChatComposerCancelled();
}

class ChatMessageDeleted extends ChatRoomEvent {
  const ChatMessageDeleted(this.messageId, {required this.forEveryone});
  final String messageId;
  final bool forEveryone;
  @override
  List<Object?> get props => [messageId, forEveryone];
}

class ChatReactionToggled extends ChatRoomEvent {
  const ChatReactionToggled(this.messageId, this.emoji);
  final String messageId;
  final String emoji;
  @override
  List<Object?> get props => [messageId, emoji];
}

class ChatStarToggled extends ChatRoomEvent {
  const ChatStarToggled(this.messageId);
  final String messageId;
  @override
  List<Object?> get props => [messageId];
}

class ChatMessageForwarded extends ChatRoomEvent {
  const ChatMessageForwarded(this.message, this.targetConversationId);
  final MessageEntity message;
  final String targetConversationId;
  @override
  List<Object?> get props => [message, targetConversationId];
}

/// Demo only (timers).
class ChatStatusAdvanced extends ChatRoomEvent {
  const ChatStatusAdvanced(this.status);
  final MessageStatus status;
  @override
  List<Object?> get props => [status];
}

/// Demo only: simulates the other person replying.
class ChatReplyReceived extends ChatRoomEvent {
  const ChatReplyReceived();
}

class ChatTranscriptSaved extends ChatRoomEvent {
  const ChatTranscriptSaved(this.messageId, this.transcript);
  final String messageId;
  final String transcript;

  @override
  List<Object?> get props => [messageId, transcript];
}

class ChatVoiceReactionAdded extends ChatRoomEvent {
  const ChatVoiceReactionAdded(this.messageId, this.reaction);
  final String messageId;
  final VoiceReaction reaction;
  @override
  List<Object?> get props => [messageId, reaction];
}

class ChatDoodleReactionAdded extends ChatRoomEvent {
  const ChatDoodleReactionAdded(this.messageId, this.reaction);
  final String messageId;
  final DoodleReaction reaction;
  @override
  List<Object?> get props => [messageId, reaction];
}

class ChatPollVoted extends ChatRoomEvent {
  const ChatPollVoted(this.messageId, this.optionId);
  final String messageId;
  final String optionId;
  @override
  List<Object?> get props => [messageId, optionId];
}

class ChatChallengeRecorded extends ChatRoomEvent {
  const ChatChallengeRecorded(this.messageId, this.entry);
  final String messageId;
  final ChallengeEntry entry;
  @override
  List<Object?> get props => [messageId, entry];
}

class _SimulatedFriendReacted extends ChatRoomEvent {
  const _SimulatedFriendReacted(this.messageId, this.userKey, this.emoji);
  final String messageId;
  final String userKey;
  final String emoji;
}

class _SimulatedPollVoted extends ChatRoomEvent {
  const _SimulatedPollVoted(this.messageId, this.optionId, this.userKey);
  final String messageId;
  final String optionId;
  final String userKey;
}

class ChatMuteSync extends ChatRoomEvent {
  const ChatMuteSync(this.isMuted);
  final bool isMuted;
}

// ---------- state ----------
enum ChatRoomStatus { loading, success, failure }

class ChatRoomState extends Equatable {
  const ChatRoomState({
    this.status = ChatRoomStatus.loading,
    this.messages = const [],
    this.isTyping = false,
    this.replyingTo,
    this.editing,
    this.forwardTick = 0,
    this.firstUnreadId,
    this.unreadAtOpen = 0,
    this.focusMessageId,
    this.burstEmoji,
    this.burstTick = 0,
  });

  final ChatRoomStatus status;
  final List<MessageEntity> messages;
  final bool isTyping;
  final MessageEntity? replyingTo;
  final MessageEntity? editing;
  final int forwardTick;

  /// The "N new messages" line is drawn above this message.
  final String? firstUnreadId;
  final int unreadAtOpen;
  final String? focusMessageId;
  final String? burstEmoji;
  final int burstTick;

  ChatRoomState copyWith({
    ChatRoomStatus? status,
    List<MessageEntity>? messages,
    bool? isTyping,
    MessageEntity? replyingTo,
    MessageEntity? editing,
    bool clearReply = false,
    bool clearEditing = false,
    int? forwardTick,
    String? firstUnreadId,
    int? unreadAtOpen,
    String? focusMessageId,
    String? burstEmoji,
    int? burstTick,
  }) =>
      ChatRoomState(
        status: status ?? this.status,
        messages: messages ?? this.messages,
        isTyping: isTyping ?? this.isTyping,
        replyingTo: clearReply ? null : (replyingTo ?? this.replyingTo),
        editing: clearEditing ? null : (editing ?? this.editing),
        forwardTick: forwardTick ?? this.forwardTick,
        firstUnreadId: firstUnreadId ?? this.firstUnreadId,
        unreadAtOpen: unreadAtOpen ?? this.unreadAtOpen,
        focusMessageId: focusMessageId ?? this.focusMessageId,
        burstEmoji: burstEmoji ?? this.burstEmoji,
        burstTick: burstTick ?? this.burstTick,
      );

  @override
  List<Object?> get props => [
        status,
        messages,
        isTyping,
        replyingTo,
        editing,
        forwardTick,
        firstUnreadId,
        unreadAtOpen,
        focusMessageId,
        burstEmoji,
        burstTick,
      ];
}

// ---------- bloc ----------
class ChatRoomBloc extends Bloc<ChatRoomEvent, ChatRoomState> {
  ChatRoomBloc({
    required GetMessages getMessages,
    required SendMessage sendMessage,
    required MarkAsRead markAsRead,
    required EditMessage editMessage,
    required DeleteMessage deleteMessage,
    required ToggleReaction toggleReaction,
    required UpdateMessageStatus updateMessageStatus,
    required ToggleStar toggleStar,
    required SaveTranscript saveTranscript,
    required AddVoiceReaction addVoiceReaction,
    required AddDoodleReaction addDoodleReaction,
    required VotePoll votePoll,
    required RecordChallengeTap recordChallengeTap,
  })  : _getMessages = getMessages,
        _sendMessage = sendMessage,
        _markAsRead = markAsRead,
        _editMessage = editMessage,
        _deleteMessage = deleteMessage,
        _toggleReaction = toggleReaction,
        _updateStatus = updateMessageStatus,
        _toggleStar = toggleStar,
        _saveTranscript = saveTranscript,
        _addVoiceReaction = addVoiceReaction,
        _addDoodleReaction = addDoodleReaction,
        _votePoll = votePoll,
        _recordChallengeTap = recordChallengeTap,
        super(const ChatRoomState()) {
    on<ChatRoomStarted>(_onStarted);
    on<ChatRoomRefreshed>(
        (e, emit) async => emit(state.copyWith(messages: await _fetch())));
    on<ChatMessageSent>(_onSent);
    on<ChatAttachmentSent>(_onAttachment);
    on<ChatMessageEdited>(_onEdited);
    on<ChatReplyStarted>((e, emit) =>
        emit(state.copyWith(replyingTo: e.message, clearEditing: true)));
    on<ChatEditStarted>((e, emit) =>
        emit(state.copyWith(editing: e.message, clearReply: true)));
    on<ChatComposerCancelled>(
        (e, emit) => emit(state.copyWith(clearReply: true, clearEditing: true)));
    on<ChatMessageDeleted>(_onDeleted);
    on<ChatReactionToggled>(_onReaction);
    on<ChatStarToggled>(_onStar);
    on<ChatMessageForwarded>(_onForwarded);
    on<ChatStatusAdvanced>(_onStatus);
    on<ChatReplyReceived>(_onReply);
    on<ChatTranscriptSaved>((e, emit) async {
      await _saveTranscript(SaveTranscriptParams(
        conversationId: _conversationId,
        messageId: e.messageId,
        transcript: e.transcript,
      ));
      emit(state.copyWith(messages: await _fetch()));
    });
    on<ChatVoiceReactionAdded>((e, emit) async {
      await _addVoiceReaction(
        AddVoiceReactionParams(_conversationId, e.messageId, e.reaction),
      );
      emit(state.copyWith(messages: await _fetch()));
    });
    on<ChatDoodleReactionAdded>((e, emit) async {
      await _addDoodleReaction(
        AddDoodleReactionParams(_conversationId, e.messageId, e.reaction),
      );
      emit(state.copyWith(messages: await _fetch()));
    });
    on<ChatPollVoted>((e, emit) async {
      await _votePoll(
        VotePollParams(_conversationId, e.messageId, e.optionId),
      );
      emit(state.copyWith(messages: await _fetch()));
    });
    on<ChatChallengeRecorded>((e, emit) async {
      await _recordChallengeTap(
        RecordChallengeTapParams(_conversationId, e.messageId, e.entry),
      );
      emit(state.copyWith(messages: await _fetch()));
    });
    on<_SimulatedFriendReacted>((e, emit) async {
      await _toggleReaction(ToggleReactionParams(
        conversationId: _conversationId,
        messageId: e.messageId,
        userKey: e.userKey,
        emoji: e.emoji,
      ));
      emit(state.copyWith(
        messages: await _fetch(),
        burstEmoji: e.emoji,
        burstTick: state.burstTick + 1,
      ));
    });
    on<_SimulatedPollVoted>((e, emit) async {
      await _votePoll(VotePollParams(
        _conversationId,
        e.messageId,
        e.optionId,
        userKey: e.userKey,
      ));
      emit(state.copyWith(messages: await _fetch()));
    });
    on<ChatMuteSync>((e, emit) => _isMuted = e.isMuted);
  }

  final GetMessages _getMessages;
  final SendMessage _sendMessage;
  final MarkAsRead _markAsRead;
  final EditMessage _editMessage;
  final DeleteMessage _deleteMessage;
  final ToggleReaction _toggleReaction;
  final UpdateMessageStatus _updateStatus;
  final ToggleStar _toggleStar;
  final SaveTranscript _saveTranscript;
  final AddVoiceReaction _addVoiceReaction;
  final AddDoodleReaction _addDoodleReaction;
  final VotePoll _votePoll;
  final RecordChallengeTap _recordChallengeTap;

  static const _me = 'me';
  String _conversationId = '';
  bool _isMuted = false;
  int _replyIndex = 0;
  final List<Timer> _timers = [];

  static const _demoReplies = [
    'Sari da, paakalam!',
    'Super, nalla idea',
    'Konjam neram la solren',
    'Okay da, thanks!',
    'Haha, correct dhaan',
  ];

  Future<List<MessageEntity>> _fetch() async {
    final result = await _getMessages(IdParams(_conversationId));
    return result.fold((_) => state.messages, (list) => list);
  }

  Future<void> _onStarted(ChatRoomStarted e, Emitter<ChatRoomState> emit) async {
    _conversationId = e.conversationId;
    final result = await _getMessages(IdParams(_conversationId));
    emit(result.fold(
      (_) => state.copyWith(status: ChatRoomStatus.failure),
      (list) {
        // the last N incoming messages were unread -> first of them gets the line
        String? firstUnread;
        if (e.unreadCount > 0) {
          final incoming = list.where((m) => !m.isMe).toList();
          if (incoming.isNotEmpty) {
            final start = incoming.length - e.unreadCount;
            firstUnread = incoming[start < 0 ? 0 : start].id;
          }
        }
        return state.copyWith(
          status: ChatRoomStatus.success,
          messages: list,
          firstUnreadId: firstUnread,
          unreadAtOpen: e.unreadCount,
          focusMessageId: e.jumpToMessageId,
        );
      },
    ));
    await _markAsRead(IdParams(_conversationId));
  }

  /// Saves the message, shows it, then plays the demo "other person" timers.
  Future<void> _sendAndSimulate(
    SendMessageParams params,
    Emitter<ChatRoomState> emit,
  ) async {
    final result = await _sendMessage(params);
    result.fold((_) {}, (message) {
      emit(state.copyWith(
        messages: [...state.messages, message],
        isTyping: true,
        clearReply: true,
      ));
      _timers.add(Timer(const Duration(milliseconds: 700), () {
        if (!isClosed) add(const ChatStatusAdvanced(MessageStatus.delivered));
      }));
      _timers.add(Timer(const Duration(milliseconds: 1800), () {
        if (!isClosed) add(const ChatReplyReceived());
      }));
      final rng = math.Random();
      if (!_isMuted && params.attachment?.type != MessageType.challenge) {
        final reactDelay = 2000 + rng.nextInt(4000);
        final emoji = ReactionCatalog
            .animated[rng.nextInt(ReactionCatalog.animated.length)].glyph;
        _timers.add(Timer(Duration(milliseconds: reactDelay), () {
          if (!isClosed) {
            add(_SimulatedFriendReacted(message.id, 'Priya', emoji));
          }
        }));
      }
      if (params.attachment?.type == MessageType.poll &&
          params.attachment?.poll != null) {
        final opts = params.attachment!.poll!.options;
        if (opts.isNotEmpty) {
          const friends = ['Priya', 'Arun', 'Deepa'];
          for (int i = 0; i < friends.length; i++) {
            final opt = opts[rng.nextInt(opts.length)];
            _timers.add(Timer(Duration(milliseconds: 1800 + i * 1400), () {
              if (!isClosed) {
                add(_SimulatedPollVoted(message.id, opt.id, friends[i]));
              }
            }));
          }
        }
      }
      if (params.attachment?.type == MessageType.challenge) {
        const friends = ['Priya', 'Arun', 'Deepa'];
        for (int i = 0; i < friends.length; i++) {
          final ms = 320 + rng.nextInt(1150);
          _timers.add(Timer(Duration(milliseconds: 3400 + ms), () {
            if (!isClosed) {
              add(ChatChallengeRecorded(
                message.id,
                ChallengeEntry(user: friends[i], reactionMs: ms),
              ));
            }
          }));
        }
      }
    });
  }

  Future<void> _onSent(ChatMessageSent e, Emitter<ChatRoomState> emit) async {
    final text = e.text.trim();
    if (text.isEmpty) return;
    await _sendAndSimulate(
      SendMessageParams(
        conversationId: _conversationId,
        text: text,
        replyTo: state.replyingTo,
      ),
      emit,
    );
  }

  Future<void> _onAttachment(ChatAttachmentSent e, Emitter<ChatRoomState> emit) =>
      _sendAndSimulate(
        SendMessageParams(
          conversationId: _conversationId,
          text: e.caption.trim(),
          replyTo: state.replyingTo,
          attachment: e.attachment,
        ),
        emit,
      );

  Future<void> _onEdited(ChatMessageEdited e, Emitter<ChatRoomState> emit) async {
    final target = state.editing;
    final text = e.text.trim();
    if (target == null) return;
    if (text.isNotEmpty && text != target.text) {
      await _editMessage(EditMessageParams(
        conversationId: _conversationId,
        messageId: target.id,
        text: text,
      ));
    }
    emit(state.copyWith(messages: await _fetch(), clearEditing: true));
  }

  Future<void> _onDeleted(ChatMessageDeleted e, Emitter<ChatRoomState> emit) async {
    await _deleteMessage(DeleteMessageParams(
      conversationId: _conversationId,
      messageId: e.messageId,
      forEveryone: e.forEveryone,
    ));
    emit(state.copyWith(
      messages: await _fetch(),
      clearReply: state.replyingTo?.id == e.messageId,
      clearEditing: state.editing?.id == e.messageId,
    ));
  }

  Future<void> _onReaction(ChatReactionToggled e, Emitter<ChatRoomState> emit) async {
    final prev = state.messages.where((m) => m.id == e.messageId).firstOrNull;
    final wasSame = prev?.reactions[_me] == e.emoji;
    await _toggleReaction(ToggleReactionParams(
      conversationId: _conversationId,
      messageId: e.messageId,
      userKey: _me,
      emoji: e.emoji,
    ));
    final triggerBurst = !wasSame && ReactionCatalog.isAnimated(e.emoji);
    emit(state.copyWith(
      messages: await _fetch(),
      burstEmoji: triggerBurst ? e.emoji : state.burstEmoji,
      burstTick: triggerBurst ? state.burstTick + 1 : state.burstTick,
    ));
  }

  Future<void> _onStar(ChatStarToggled e, Emitter<ChatRoomState> emit) async {
    await _toggleStar(MessageRefParams(
      conversationId: _conversationId,
      messageId: e.messageId,
    ));
    emit(state.copyWith(messages: await _fetch()));
  }

  Future<void> _onForwarded(ChatMessageForwarded e, Emitter<ChatRoomState> emit) async {
    final m = e.message;
    await _sendMessage(SendMessageParams(
      conversationId: e.targetConversationId,
      text: m.text,
      isForwarded: true,
      attachment: m.type == MessageType.text || m.mediaPath == null
          ? null
          : AttachmentData(
              type: m.type,
              path: m.mediaPath!,
              fileName: m.fileName,
              fileSize: m.fileSize,
              durationMs: m.durationMs,
            ),
    ));
    emit(state.copyWith(forwardTick: state.forwardTick + 1));
  }

  Future<void> _onStatus(ChatStatusAdvanced e, Emitter<ChatRoomState> emit) async {
    await _updateStatus(UpdateMessageStatusParams(
      conversationId: _conversationId,
      status: e.status,
    ));
    emit(state.copyWith(messages: await _fetch()));
  }

  Future<void> _onReply(ChatReplyReceived e, Emitter<ChatRoomState> emit) async {
    await _updateStatus(UpdateMessageStatusParams(
      conversationId: _conversationId,
      status: MessageStatus.seen,
    ));
    await _sendMessage(SendMessageParams(
      conversationId: _conversationId,
      text: _demoReplies[_replyIndex++ % _demoReplies.length],
      isMe: false,
    ));
    emit(state.copyWith(messages: await _fetch(), isTyping: false));
  }

  @override
  Future<void> close() {
    for (final t in _timers) {
      t.cancel();
    }
    return super.close();
  }
}
