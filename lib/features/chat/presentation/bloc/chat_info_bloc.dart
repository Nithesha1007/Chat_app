import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';

class ChatInfoStarted extends Equatable {
  const ChatInfoStarted(this.conversationId);
  final String conversationId;
  @override
  List<Object?> get props => [conversationId];
}

class SharedLink extends Equatable {
  const SharedLink(this.url, this.time);
  final String url;
  final DateTime time;
  @override
  List<Object?> get props => [url, time];
}

class ChatInfoState extends Equatable {
  const ChatInfoState({
    this.loading = true,
    this.media = const [],
    this.docs = const [],
    this.links = const [],
  });

  final bool loading;
  final List<MessageEntity> media; // photos + videos
  final List<MessageEntity> docs;
  final List<SharedLink> links;

  @override
  List<Object?> get props => [loading, media, docs, links];
}

/// Collects the shared media, documents and links of one chat.
class ChatInfoBloc extends Bloc<ChatInfoStarted, ChatInfoState> {
  ChatInfoBloc(this._getMessages) : super(const ChatInfoState()) {
    on<ChatInfoStarted>(_onStarted);
  }

  final GetMessages _getMessages;
  static final _urlPattern = RegExp(r'https?://[^\s]+');

  Future<void> _onStarted(ChatInfoStarted e, Emitter<ChatInfoState> emit) async {
    final result = await _getMessages(IdParams(e.conversationId));
    emit(result.fold(
      (_) => const ChatInfoState(loading: false),
      (list) {
        final alive = list.where((m) => !m.isDeleted).toList().reversed.toList();
        final links = <SharedLink>[];
        for (final m in alive.where((m) => m.type == MessageType.text)) {
          for (final match in _urlPattern.allMatches(m.text)) {
            links.add(SharedLink(match.group(0)!, m.time));
          }
        }
        return ChatInfoState(
          loading: false,
          media: alive
              .where((m) =>
                  (m.type == MessageType.image || m.type == MessageType.video) &&
                  m.mediaPath != null)
              .toList(),
          docs: alive
              .where((m) => m.type == MessageType.document && m.mediaPath != null)
              .toList(),
          links: links,
        );
      },
    ));
  }
}
