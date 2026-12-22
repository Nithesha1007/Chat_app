import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/media_item.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';

sealed class StorageEvent extends Equatable {
  const StorageEvent();
  @override
  List<Object?> get props => [];
}

class StorageStarted extends StorageEvent {
  const StorageStarted();
}

class StorageRefreshed extends StorageEvent {
  const StorageRefreshed();
}

class StorageFileDeleted extends StorageEvent {
  const StorageFileDeleted(this.path);
  final String path;
  @override
  List<Object?> get props => [path];
}

class StorageChatCleared extends StorageEvent {
  const StorageChatCleared(this.conversationId);
  final String conversationId;
  @override
  List<Object?> get props => [conversationId];
}

class StorageAllCleared extends StorageEvent {
  const StorageAllCleared();
}

class ChatStorageSummary extends Equatable {
  const ChatStorageSummary({
    required this.conversationId,
    required this.conversationName,
    required this.totalBytes,
  });

  final String conversationId;
  final String conversationName;
  final int totalBytes;

  @override
  List<Object?> get props => [conversationId, conversationName, totalBytes];
}

class StorageState extends Equatable {
  const StorageState({
    this.loading = true,
    this.items = const [],
    this.errorMessage,
  });

  final bool loading;
  final List<MediaItem> items;
  final String? errorMessage;

  int get totalBytes => items.fold(0, (sum, e) => sum + e.sizeBytes);

  int bytesFor(MessageType type) => items
      .where((e) => e.type == type)
      .fold(0, (sum, e) => sum + e.sizeBytes);

  List<ChatStorageSummary> get byChat {
    final map = <String, ChatStorageSummary>{};
    for (final item in items) {
      final existing = map[item.conversationId];
      if (existing == null) {
        map[item.conversationId] = ChatStorageSummary(
          conversationId: item.conversationId,
          conversationName: item.conversationName,
          totalBytes: item.sizeBytes,
        );
      } else {
        map[item.conversationId] = ChatStorageSummary(
          conversationId: existing.conversationId,
          conversationName: existing.conversationName,
          totalBytes: existing.totalBytes + item.sizeBytes,
        );
      }
    }
    final list = map.values.toList()
      ..sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
    return list;
  }

  @override
  List<Object?> get props => [loading, items, errorMessage];
}

class StorageBloc extends Bloc<StorageEvent, StorageState> {
  StorageBloc({
    required GetMediaItems getMediaItems,
    required DeleteMediaFiles deleteMediaFiles,
    required ClearMediaOfChat clearMediaOfChat,
  })  : _getMediaItems = getMediaItems,
        _deleteMediaFiles = deleteMediaFiles,
        _clearMediaOfChat = clearMediaOfChat,
        super(const StorageState()) {
    on<StorageStarted>((e, emit) => _load(emit));
    on<StorageRefreshed>((e, emit) => _load(emit));
    on<StorageFileDeleted>(_onFileDeleted);
    on<StorageChatCleared>(_onChatCleared);
    on<StorageAllCleared>(_onAllCleared);
  }

  final GetMediaItems _getMediaItems;
  final DeleteMediaFiles _deleteMediaFiles;
  final ClearMediaOfChat _clearMediaOfChat;

  Future<void> _load(Emitter<StorageState> emit) async {
    final res = await _getMediaItems(const NoParams());
    emit(res.fold(
      (f) => StorageState(loading: false, errorMessage: f.message),
      (items) => StorageState(loading: false, items: items),
    ));
  }

  Future<void> _onFileDeleted(
    StorageFileDeleted e,
    Emitter<StorageState> emit,
  ) async {
    final res = await _deleteMediaFiles([e.path]);
    await res.fold(
      (f) async => emit(StorageState(
        loading: false,
        items: state.items,
        errorMessage: f.message,
      )),
      (_) => _load(emit),
    );
  }

  Future<void> _onChatCleared(
    StorageChatCleared e,
    Emitter<StorageState> emit,
  ) async {
    final res = await _clearMediaOfChat(IdParams(e.conversationId));
    await res.fold(
      (f) async => emit(StorageState(
        loading: false,
        items: state.items,
        errorMessage: f.message,
      )),
      (_) => _load(emit),
    );
  }

  Future<void> _onAllCleared(
    StorageAllCleared e,
    Emitter<StorageState> emit,
  ) async {
    final paths = state.items.map((e) => e.path).toList();
    final res = await _deleteMediaFiles(paths);
    await res.fold(
      (f) async => emit(StorageState(
        loading: false,
        items: state.items,
        errorMessage: f.message,
      )),
      (_) => _load(emit),
    );
  }
}
