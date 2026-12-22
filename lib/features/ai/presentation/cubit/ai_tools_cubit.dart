import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/features/ai/domain/entities/ai_tool.dart';
import 'package:namma_chat/features/ai/domain/usecases/run_ai_tool.dart';

enum AiToolsStatus { initial, loading, success, failure }

class AiToolsState extends Equatable {
  const AiToolsState({
    this.status = AiToolsStatus.initial,
    this.result,
    this.errorMessage,
  });

  final AiToolsStatus status;
  final AiResult? result;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, result, errorMessage];
}

class AiToolsCubit extends Cubit<AiToolsState> {
  AiToolsCubit(this._runAiTool) : super(const AiToolsState());

  final RunAiTool _runAiTool;

  Future<void> run(AiRequest request) async {
    emit(const AiToolsState(status: AiToolsStatus.loading));
    final res = await _runAiTool(request);
    res.fold(
      (f) => emit(AiToolsState(
        status: AiToolsStatus.failure,
        errorMessage: f.message,
      )),
      (result) => emit(AiToolsState(
        status: AiToolsStatus.success,
        result: result,
      )),
    );
  }

  void reset() => emit(const AiToolsState());
}
