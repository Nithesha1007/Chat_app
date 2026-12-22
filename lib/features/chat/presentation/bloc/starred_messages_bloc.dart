import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/starred_message.dart';
import 'package:namma_chat/features/chat/domain/usecases/chat_usecases.dart';

sealed class StarredEvent extends Equatable {
  const StarredEvent();
  @override
  List<Object?> get props => [];
}

class StarredStarted extends StarredEvent {
  const StarredStarted();
}

class StarRemoved extends StarredEvent {
  const StarRemoved(this.item);
  final StarredMessage item;
  @override
  List<Object?> get props => [item];
}

class StarredState extends Equatable {
  const StarredState({this.loading = true, this.items = const []});

  final bool loading;
  final List<StarredMessage> items;

  @override
  List<Object?> get props => [loading, items];
}

class StarredMessagesBloc extends Bloc<StarredEvent, StarredState> {
  StarredMessagesBloc({
    required GetStarredMessages getStarredMessages,
    required ToggleStar toggleStar,
  })  : _getStarred = getStarredMessages,
        _toggleStar = toggleStar,
        super(const StarredState()) {
    on<StarredStarted>((e, emit) => _load(emit));
    on<StarRemoved>((e, emit) async {
      await _toggleStar(MessageRefParams(
        conversationId: e.item.message.conversationId,
        messageId: e.item.message.id,
      ));
      await _load(emit);
    });
  }

  final GetStarredMessages _getStarred;
  final ToggleStar _toggleStar;

  Future<void> _load(Emitter<StarredState> emit) async {
    final result = await _getStarred(const NoParams());
    emit(result.fold(
      (_) => const StarredState(loading: false),
      (items) => StarredState(loading: false, items: items),
    ));
  }
}
