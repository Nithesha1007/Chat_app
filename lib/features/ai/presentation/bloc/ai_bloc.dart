import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_message_entity.dart';
import 'package:namma_chat/features/ai/domain/usecases/get_ai_reply.dart';

sealed class AiEvent extends Equatable {
  const AiEvent();
  @override
  List<Object?> get props => [];
}

class AiPromptSent extends AiEvent {
  const AiPromptSent(this.text);
  final String text;
  @override
  List<Object?> get props => [text];
}

class AiChatCleared extends AiEvent {
  const AiChatCleared();
}

class AiState extends Equatable {
  const AiState({this.messages = const [], this.isThinking = false});

  final List<AiMessageEntity> messages;
  final bool isThinking;

  @override
  List<Object?> get props => [messages, isThinking];
}

class AiBloc extends Bloc<AiEvent, AiState> {
  AiBloc(this._getAiReply) : super(const AiState()) {
    on<AiPromptSent>(_onPrompt);
    on<AiChatCleared>((e, emit) => emit(const AiState()));
  }

  final GetAiReply _getAiReply;

  Future<void> _onPrompt(AiPromptSent event, Emitter<AiState> emit) async {
    final text = event.text.trim();
    if (text.isEmpty) return;

    final userMessage = AiMessageEntity(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      time: DateTime.now(),
      isUser: true,
    );
    emit(AiState(messages: [...state.messages, userMessage], isThinking: true));

    final result = await _getAiReply(text);
    result.fold(
      (failure) => emit(AiState(
        messages: [
          ...state.messages,
          AiMessageEntity(
            id: '${userMessage.id}_err',
            text: failure.message,
            time: DateTime.now(),
            isUser: false,
          ),
        ],
      )),
      (reply) => emit(AiState(messages: [...state.messages, reply])),
    );
  }
}
