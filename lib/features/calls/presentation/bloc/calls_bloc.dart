import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:namma_chat/features/calls/domain/usecases/calls_usecases.dart';

sealed class CallsEvent extends Equatable {
  const CallsEvent();
  @override
  List<Object?> get props => [];
}

class CallsStarted extends CallsEvent {
  const CallsStarted();
}

class CallAdded extends CallsEvent {
  const CallAdded(this.entry);
  final CallEntry entry;
  @override
  List<Object?> get props => [entry];
}

class CallDeleted extends CallsEvent {
  const CallDeleted(this.id);
  final String id;
  @override
  List<Object?> get props => [id];
}

class CallsCleared extends CallsEvent {
  const CallsCleared();
}

class CallsState extends Equatable {
  const CallsState({
    this.loading = true,
    this.calls = const [],
    this.errorMessage,
  });

  final bool loading;
  final List<CallEntry> calls;
  final String? errorMessage;

  @override
  List<Object?> get props => [loading, calls, errorMessage];
}

class CallsBloc extends Bloc<CallsEvent, CallsState> {
  CallsBloc({
    required GetCalls getCalls,
    required AddCall addCall,
    required DeleteCall deleteCall,
    required ClearCalls clearCalls,
  })  : _getCalls = getCalls,
        _addCall = addCall,
        _deleteCall = deleteCall,
        _clearCalls = clearCalls,
        super(const CallsState()) {
    on<CallsStarted>((e, emit) => _load(emit));
    on<CallAdded>((e, emit) async {
      await _addCall(e.entry);
      await _load(emit);
    });
    on<CallDeleted>((e, emit) async {
      await _deleteCall(IdParams(e.id));
      await _load(emit);
    });
    on<CallsCleared>((e, emit) async {
      await _clearCalls(const NoParams());
      await _load(emit);
    });
  }

  final GetCalls _getCalls;
  final AddCall _addCall;
  final DeleteCall _deleteCall;
  final ClearCalls _clearCalls;

  Future<void> _load(Emitter<CallsState> emit) async {
    final res = await _getCalls(const NoParams());
    emit(res.fold(
      (f) => CallsState(loading: false, errorMessage: f.message),
      (calls) => CallsState(loading: false, calls: calls),
    ));
  }
}
