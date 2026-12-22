import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/auth/domain/usecases/get_current_user.dart';
import 'package:namma_chat/features/onboarding/domain/usecases/is_onboarding_completed.dart';

enum SplashDestination { onboarding, login, home }

class SplashState extends Equatable {
  const SplashState([this.destination]);
  final SplashDestination? destination;

  @override
  List<Object?> get props => [destination];
}

class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required IsOnboardingCompleted isOnboardingCompleted,
    required GetCurrentUser getCurrentUser,
  })  : _isOnboardingCompleted = isOnboardingCompleted,
        _getCurrentUser = getCurrentUser,
        super(const SplashState());

  final IsOnboardingCompleted _isOnboardingCompleted;
  final GetCurrentUser _getCurrentUser;

  Future<void> start() async {
    await Future<void>.delayed(const Duration(milliseconds: 2200));

    final onboarding = await _isOnboardingCompleted(const NoParams());
    final completed = onboarding.getOrElse(() => false);
    if (isClosed) return;
    if (!completed) {
      emit(const SplashState(SplashDestination.onboarding));
      return;
    }

    final user = await _getCurrentUser(const NoParams());
    final loggedIn = user.fold((_) => false, (u) => u != null);
    if (isClosed) return;
    emit(SplashState(loggedIn ? SplashDestination.home : SplashDestination.login));
  }
}
