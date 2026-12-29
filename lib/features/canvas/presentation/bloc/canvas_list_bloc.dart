import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/usecases/canvas_usecases.dart';
import 'package:namma_chat/injection_container.dart';

sealed class CanvasListEvent extends Equatable {
  const CanvasListEvent();
  @override
  List<Object?> get props => [];
}

class CanvasListStarted extends CanvasListEvent {
  const CanvasListStarted();
}

class CanvasBoardCreated extends CanvasListEvent {
  const CanvasBoardCreated({
    required this.title,
    required this.templateId,
    required this.members,
  });

  final String title;
  final String templateId;
  final List<CanvasMember> members;

  @override
  List<Object?> get props => [title, templateId, members];
}

class CanvasBoardDeleted extends CanvasListEvent {
  const CanvasBoardDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class CanvasBoardDuplicated extends CanvasListEvent {
  const CanvasBoardDuplicated(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class CanvasBoardRenamed extends CanvasListEvent {
  const CanvasBoardRenamed(this.id, this.title);
  final String id;
  final String title;
  @override
  List<Object?> get props => [id, title];
}

class CanvasBoardPinToggled extends CanvasListEvent {
  const CanvasBoardPinToggled(this.board);
  final CanvasBoard board;
  @override
  List<Object?> get props => [board];
}

class CanvasListState extends Equatable {
  const CanvasListState({
    this.loading = true,
    this.boards = const [],
    this.createdBoardId,
    this.errorMessage,
  });

  final bool loading;
  final List<CanvasBoard> boards;
  final String? createdBoardId;
  final String? errorMessage;

  CanvasListState copyWith({
    bool? loading,
    List<CanvasBoard>? boards,
    String? createdBoardId,
    bool clearCreated = false,
    String? errorMessage,
  }) =>
      CanvasListState(
        loading: loading ?? this.loading,
        boards: boards ?? this.boards,
        createdBoardId:
            clearCreated ? null : (createdBoardId ?? this.createdBoardId),
        errorMessage: errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props => [loading, boards, createdBoardId, errorMessage];
}

class CanvasListBloc extends Bloc<CanvasListEvent, CanvasListState> {
  CanvasListBloc({
    required GetBoards getBoards,
    required CreateBoard createBoard,
    required DeleteBoard deleteBoard,
    required DuplicateBoard duplicateBoard,
    required RenameBoard renameBoard,
  })  : _getBoards = getBoards,
        _createBoard = createBoard,
        _deleteBoard = deleteBoard,
        _duplicateBoard = duplicateBoard,
        _renameBoard = renameBoard,
        super(const CanvasListState()) {
    on<CanvasListStarted>((e, emit) => _load(emit));
    on<CanvasBoardCreated>(_onCreated);
    on<CanvasBoardDeleted>(_onDeleted);
    on<CanvasBoardDuplicated>(_onDuplicated);
    on<CanvasBoardRenamed>(_onRenamed);
    on<CanvasBoardPinToggled>((e, emit) async {
      await sl<SaveBoard>()(e.board.copyWith(pinned: !e.board.pinned));
      await _load(emit);
    });
  }

  final GetBoards _getBoards;
  final CreateBoard _createBoard;
  final DeleteBoard _deleteBoard;
  final DuplicateBoard _duplicateBoard;
  final RenameBoard _renameBoard;

  Future<void> _load(Emitter<CanvasListState> emit, {String? createdId}) async {
    final res = await _getBoards(const NoParams());
    emit(res.fold(
      (f) => state.copyWith(loading: false, errorMessage: f.message),
      (list) => state.copyWith(
        loading: false,
        boards: list,
        createdBoardId: createdId,
      ),
    ));
  }

  Future<void> _onCreated(
    CanvasBoardCreated e,
    Emitter<CanvasListState> emit,
  ) async {
    final res = await _createBoard(CreateBoardParams(
      title: e.title,
      templateId: e.templateId,
      members: e.members,
    ));
    await res.fold(
      (f) async => emit(state.copyWith(errorMessage: f.message)),
      (board) => _load(emit, createdId: board.id),
    );
  }

  Future<void> _onDeleted(
    CanvasBoardDeleted e,
    Emitter<CanvasListState> emit,
  ) async {
    await _deleteBoard(IdParams(e.id));
    await _load(emit);
  }

  Future<void> _onDuplicated(
    CanvasBoardDuplicated e,
    Emitter<CanvasListState> emit,
  ) async {
    await _duplicateBoard(IdParams(e.id));
    await _load(emit);
  }

  Future<void> _onRenamed(
    CanvasBoardRenamed e,
    Emitter<CanvasListState> emit,
  ) async {
    await _renameBoard(RenameBoardParams(e.id, e.title));
    await _load(emit);
  }
}
