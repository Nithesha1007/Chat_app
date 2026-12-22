import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SelectedChatState extends Equatable {
  const SelectedChatState({
    this.conversationId,
    this.jumpToMessageId,
  });

  final String? conversationId;
  final String? jumpToMessageId;

  @override
  List<Object?> get props => [conversationId, jumpToMessageId];
}

class SelectedChatCubit extends Cubit<SelectedChatState> {
  SelectedChatCubit() : super(const SelectedChatState());

  void select(String id, {String? messageId}) {
    emit(SelectedChatState(conversationId: id, jumpToMessageId: messageId));
  }

  void clear() {
    if (state.conversationId != null || state.jumpToMessageId != null) {
      emit(const SelectedChatState());
    }
  }
}
