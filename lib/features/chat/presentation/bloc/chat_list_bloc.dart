import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/message_search_result.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';

// ---------- events ----------
sealed class ChatListEvent extends Equatable {
  const ChatListEvent();
  @override
  List<Object?> get props => [];
}

/// First load (shows the loading spinner).
class ChatListStarted extends ChatListEvent {
  const ChatListStarted();
}

/// Reload quietly (no spinner) - used after sending a message etc.
class ChatListRefreshed extends ChatListEvent {
  const ChatListRefreshed();
}

class ChatListSearchChanged extends ChatListEvent {
  const ChatListSearchChanged(this.query);
  final String query;
  @override
  List<Object?> get props => [query];
}

class ChatPinToggled extends ChatListEvent {
  const ChatPinToggled(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class ChatArchiveToggled extends ChatListEvent {
  const ChatArchiveToggled(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class ChatMarkedRead extends ChatListEvent {
  const ChatMarkedRead(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class ChatDeleted extends ChatListEvent {
  const ChatDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class ChatMuteToggled extends ChatListEvent {
  const ChatMuteToggled(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class ChatBlockToggled extends ChatListEvent {
  const ChatBlockToggled(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

/// Delete all messages but keep the chat.
class ChatCleared extends ChatListEvent {
  const ChatCleared(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

// ---------- state ----------
enum ChatListStatus { initial, loading, success, failure }

class ChatListState extends Equatable {
  const ChatListState({
    this.status = ChatListStatus.initial,
    this.conversations = const [],
    this.query = '',
    this.errorMessage,
    this.messageResults = const [],
  });

  final ChatListStatus status;
  final List<ConversationEntity> conversations;
  final String query;
  final String? errorMessage;

  /// Messages (from all chats) that contain the search text.
  final List<MessageSearchResult> messageResults;

  /// Number on the Chats tab badge (muted and archived chats are not counted).
  int get unreadTotal => conversations
      .where((c) => !c.isArchived && !c.isMuted)
      .fold(0, (sum, c) => sum + c.unreadCount);

  List<ConversationEntity> _sorted(Iterable<ConversationEntity> items) {
    final list = items.toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.lastMessageTime.compareTo(a.lastMessageTime);
      });
    return list;
  }

  /// Main list: not archived, filtered by search, pinned first.
  List<ConversationEntity> get visible {
    final q = query.trim().toLowerCase();
    return _sorted(conversations.where((c) =>
        !c.isArchived &&
        (q.isEmpty ||
            c.name.toLowerCase().contains(q) ||
            c.lastMessage.toLowerCase().contains(q))));
  }

  List<ConversationEntity> get archived =>
      _sorted(conversations.where((c) => c.isArchived));

  ConversationEntity? byId(String id) =>
      conversations.where((c) => c.id == id).firstOrNull;

  ChatListState copyWith({
    ChatListStatus? status,
    List<ConversationEntity>? conversations,
    String? query,
    String? errorMessage,
    List<MessageSearchResult>? messageResults,
  }) =>
      ChatListState(
        status: status ?? this.status,
        conversations: conversations ?? this.conversations,
        query: query ?? this.query,
        errorMessage: errorMessage ?? this.errorMessage,
        messageResults: messageResults ?? this.messageResults,
      );

  @override
  List<Object?> get props =>
      [status, conversations, query, errorMessage, messageResults];
}

// ---------- bloc ----------
class ChatListBloc extends Bloc<ChatListEvent, ChatListState> {
  ChatListBloc({
    required GetConversations getConversations,
    required TogglePin togglePin,
    required ToggleArchive toggleArchive,
    required MarkAsRead markAsRead,
    required DeleteConversation deleteConversation,
    required ToggleMute toggleMute,
    required ToggleBlock toggleBlock,
    required ClearChat clearChat,
    required SearchMessages searchMessages,
  })  : _getConversations = getConversations,
        _togglePin = togglePin,
        _toggleArchive = toggleArchive,
        _markAsRead = markAsRead,
        _deleteConversation = deleteConversation,
        _toggleMute = toggleMute,
        _toggleBlock = toggleBlock,
        _clearChat = clearChat,
        _searchMessages = searchMessages,
        super(const ChatListState()) {
    on<ChatListStarted>((e, emit) async {
      emit(state.copyWith(status: ChatListStatus.loading));
      await _load(emit);
    });
    on<ChatListRefreshed>((e, emit) => _load(emit));
    on<ChatListSearchChanged>((e, emit) async {
      emit(state.copyWith(query: e.query));
      final q = e.query.trim();
      if (q.length < 2) {
        emit(state.copyWith(messageResults: const []));
        return;
      }
      final result = await _searchMessages(q);
      emit(result.fold(
        (_) => state.copyWith(messageResults: const []),
        (hits) => state.copyWith(messageResults: hits),
      ));
    });
    on<ChatPinToggled>((e, emit) async {
      await _togglePin(IdParams(e.id));
      await _load(emit);
    });
    on<ChatArchiveToggled>((e, emit) async {
      await _toggleArchive(IdParams(e.id));
      await _load(emit);
    });
    on<ChatMarkedRead>((e, emit) async {
      await _markAsRead(IdParams(e.id));
      await _load(emit);
    });
    on<ChatDeleted>((e, emit) async {
      await _deleteConversation(IdParams(e.id));
      await _load(emit);
    });
    on<ChatMuteToggled>((e, emit) async {
      await _toggleMute(IdParams(e.id));
      await _load(emit);
    });
    on<ChatBlockToggled>((e, emit) async {
      await _toggleBlock(IdParams(e.id));
      await _load(emit);
    });
    on<ChatCleared>((e, emit) async {
      await _clearChat(IdParams(e.id));
      await _load(emit);
    });
  }

  final GetConversations _getConversations;
  final TogglePin _togglePin;
  final ToggleArchive _toggleArchive;
  final MarkAsRead _markAsRead;
  final DeleteConversation _deleteConversation;
  final ToggleMute _toggleMute;
  final ToggleBlock _toggleBlock;
  final ClearChat _clearChat;
  final SearchMessages _searchMessages;

  Future<void> _load(Emitter<ChatListState> emit) async {
    final result = await _getConversations(const NoParams());
    emit(result.fold(
      (failure) => state.copyWith(
        status: ChatListStatus.failure,
        errorMessage: failure.message,
      ),
      (list) => state.copyWith(status: ChatListStatus.success, conversations: list),
    ));
  }
}
