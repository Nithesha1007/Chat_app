import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/onboarding/domain/usecases/complete_onboarding.dart';

class OnboardingState extends Equatable {
  const OnboardingState({this.page = 0, this.finished = false});

  final int page;
  final bool finished;

  OnboardingState copyWith({int? page, bool? finished}) =>
      OnboardingState(page: page ?? this.page, finished: finished ?? this.finished);

  @override
  List<Object?> get props => [page, finished];
}

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this._completeOnboarding) : super(const OnboardingState());

  final CompleteOnboarding _completeOnboarding;

  void pageChanged(int page) => emit(state.copyWith(page: page));

  Future<void> finish() async {
    await _completeOnboarding(const NoParams());
    emit(state.copyWith(finished: true));
  }
}
