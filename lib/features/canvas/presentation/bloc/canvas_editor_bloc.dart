import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/services/presence_simulator.dart';
import 'package:namma_chat/core/theme/canvas_colors.dart';
import 'package:namma_chat/core/widgets/drawing/drawing_models.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';

sealed class CanvasEditorEvent extends Equatable {
  const CanvasEditorEvent();
  @override
  List<Object?> get props => [];
}

class CanvasEditorStarted extends CanvasEditorEvent {
  const CanvasEditorStarted(this.boardId);
  final String boardId;
  @override
  List<Object?> get props => [boardId];
}

class CanvasBoardUpdated extends CanvasEditorEvent {
  const CanvasBoardUpdated(this.board);
  final CanvasBoard board;
  @override
  List<Object?> get props => [board];
}

class CanvasSimulationToggled extends CanvasEditorEvent {
  const CanvasSimulationToggled();
}

class _CanvasPresenceTicked extends CanvasEditorEvent {
  const _CanvasPresenceTicked(this.friends);
  final List<PresenceFriend> friends;
  @override
  List<Object?> get props => [friends];
}

class _CanvasRemoteAction extends CanvasEditorEvent {
  const _CanvasRemoteAction(this.friend);
  final PresenceFriend friend;
  @override
  List<Object?> get props => [friend];
}

class _CanvasStreamBoard extends CanvasEditorEvent {
  const _CanvasStreamBoard(this.board);
  final CanvasBoard board;
  @override
  List<Object?> get props => [board];
}

class _CanvasAutosaveFired extends CanvasEditorEvent {
  const _CanvasAutosaveFired();
}

class _CanvasSnapshotFired extends CanvasEditorEvent {
  const _CanvasSnapshotFired();
}

class CanvasEditorState extends Equatable {
  const CanvasEditorState({
    this.loading = true,
    this.board,
    this.saving = false,
    this.simulating = false,
    this.friends = const [],
    this.errorMessage,
  });

  final bool loading;
  final CanvasBoard? board;
  final bool saving;
  final bool simulating;
  final List<PresenceFriend> friends;
  final String? errorMessage;

  CanvasEditorState copyWith({
    bool? loading,
    CanvasBoard? board,
    bool? saving,
    bool? simulating,
    List<PresenceFriend>? friends,
    String? errorMessage,
  }) =>
      CanvasEditorState(
        loading: loading ?? this.loading,
        board: board ?? this.board,
        saving: saving ?? this.saving,
        simulating: simulating ?? this.simulating,
        friends: friends ?? this.friends,
        errorMessage: errorMessage ?? this.errorMessage,
      );

  @override
  List<Object?> get props =>
      [loading, board, saving, simulating, friends, errorMessage];
}

class CanvasEditorBloc extends Bloc<CanvasEditorEvent, CanvasEditorState> {
  CanvasEditorBloc(this._repo) : super(const CanvasEditorState()) {
    on<CanvasEditorStarted>(_onStarted);
    on<CanvasBoardUpdated>(_onUpdated);
    on<CanvasSimulationToggled>(_onToggleSim);
    on<_CanvasPresenceTicked>(
        (e, emit) => emit(state.copyWith(friends: e.friends)));
    on<_CanvasRemoteAction>(_onRemoteAction);
    on<_CanvasStreamBoard>((e, emit) => emit(state.copyWith(board: e.board)));
    on<_CanvasAutosaveFired>(_onAutosave);
    on<_CanvasSnapshotFired>(_onSnapshot);
  }

  final CanvasRepository _repo;
  StreamSubscription<CanvasBoard>? _boardSub;
  StreamSubscription<List<PresenceFriend>>? _presenceSub;
  PresenceSimulator? _simulator;
  Timer? _debounce;
  Timer? _snapshotTimer;
  bool _dirtySinceSnapshot = false;
  final _rng = math.Random();

  Future<void> _onStarted(
    CanvasEditorStarted e,
    Emitter<CanvasEditorState> emit,
  ) async {
    final res = await _repo.getBoard(e.boardId);
    res.fold(
      (f) => emit(state.copyWith(loading: false, errorMessage: f.message)),
      (board) {
        emit(state.copyWith(loading: false, board: board));
        _boardSub?.cancel();
        _boardSub = _repo.watch(e.boardId).listen((b) {
          if (!isClosed && state.board != b) {
            add(_CanvasStreamBoard(b));
          }
        });
        _snapshotTimer?.cancel();
        _snapshotTimer = Timer.periodic(
          const Duration(minutes: 5),
          (_) {
            if (!isClosed && _dirtySinceSnapshot) {
              add(const _CanvasSnapshotFired());
            }
          },
        );
      },
    );
  }

  void _onUpdated(
    CanvasBoardUpdated e,
    Emitter<CanvasEditorState> emit,
  ) {
    _dirtySinceSnapshot = true;
    emit(state.copyWith(board: e.board, saving: true));
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), () {
      if (!isClosed) add(const _CanvasAutosaveFired());
    });
  }

  Future<void> _onAutosave(
    _CanvasAutosaveFired e,
    Emitter<CanvasEditorState> emit,
  ) async {
    final b = state.board;
    if (b == null) return;
    await _repo.saveBoard(b);
    emit(state.copyWith(saving: false));
  }

  Future<void> _onSnapshot(
    _CanvasSnapshotFired e,
    Emitter<CanvasEditorState> emit,
  ) async {
    final b = state.board;
    if (b == null) return;
    _dirtySinceSnapshot = false;
    await _repo.saveVersion(b);
  }

  void _onToggleSim(
    CanvasSimulationToggled e,
    Emitter<CanvasEditorState> emit,
  ) {
    if (state.simulating) {
      _simulator?.stop();
      emit(state.copyWith(simulating: false, friends: const []));
      return;
    }
    _simulator ??= PresenceSimulator(
      onRemoteEdit: (friend) {
        if (!isClosed) add(_CanvasRemoteAction(friend));
      },
    );
    _presenceSub ??= _simulator!.stream.listen((friends) {
      if (!isClosed) add(_CanvasPresenceTicked(friends));
    });
    _simulator!.start();
    emit(state.copyWith(simulating: true, friends: _simulator!.current));
  }

  void _onRemoteAction(
    _CanvasRemoteAction e,
    Emitter<CanvasEditorState> emit,
  ) {
    final b = state.board;
    if (b == null) return;
    final pos = e.friend.position;
    if (_rng.nextBool()) {
      final stroke = StrokeItem(
        id: 'rem_${DateTime.now().microsecondsSinceEpoch}',
        points: [
          pos,
          Offset(pos.dx + 24, pos.dy + 12),
          Offset(pos.dx + 52, pos.dy - 6),
        ],
        color: e.friend.color.toARGB32(),
        width: 3.5,
      );
      add(CanvasBoardUpdated(b.copyWith(items: [...b.items, stroke])));
    } else {
      final note = StickyNote(
        id: 'rem_n_${DateTime.now().microsecondsSinceEpoch}',
        text: '${e.friend.name.split(' ').first}: Looks great!',
        colorIndex: _rng.nextInt(CanvasColors.stickyColors.length),
        x: pos.dx.clamp(40, 2600),
        y: pos.dy.clamp(40, 2600),
        authorId: e.friend.id,
      );
      add(CanvasBoardUpdated(b.copyWith(notes: [...b.notes, note])));
    }
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    _snapshotTimer?.cancel();
    _presenceSub?.cancel();
    _simulator?.dispose();
    _boardSub?.cancel();
    final b = state.board;
    if (b != null) {
      await _repo.saveBoard(b);
      if (_dirtySinceSnapshot) {
        await _repo.saveVersion(b);
      }
    }
    return super.close();
  }
}
