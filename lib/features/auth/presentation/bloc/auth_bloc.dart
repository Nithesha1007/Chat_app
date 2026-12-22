import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/services/local_data_cleaner.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/auth/domain/entities/user_entity.dart';
import 'package:namma_chat/features/auth/domain/usecases/delete_account.dart';
import 'package:namma_chat/features/auth/domain/usecases/get_current_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/login_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/logout_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/sign_up_user.dart';
import 'package:namma_chat/features/auth/domain/usecases/update_profile.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required LoginUser loginUser,
    required SignUpUser signUpUser,
    required LogoutUser logoutUser,
    required GetCurrentUser getCurrentUser,
    required UpdateProfile updateProfile,
    required DeleteAccount deleteAccount,
    required LocalDataCleaner localDataCleaner,
  })  : _loginUser = loginUser,
        _signUpUser = signUpUser,
        _logoutUser = logoutUser,
        _getCurrentUser = getCurrentUser,
        _updateProfile = updateProfile,
        _deleteAccount = deleteAccount,
        _localDataCleaner = localDataCleaner,
        super(const AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginRequested>(_onLogin);
    on<AuthSignUpRequested>(_onSignUp);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthProfileUpdated>(_onProfileUpdated);
    on<AuthDeleteRequested>(_onDelete);
  }

  final LoginUser _loginUser;
  final SignUpUser _signUpUser;
  final LogoutUser _logoutUser;
  final GetCurrentUser _getCurrentUser;
  final UpdateProfile _updateProfile;
  final DeleteAccount _deleteAccount;
  final LocalDataCleaner _localDataCleaner;

  Future<void> _onCheck(AuthCheckRequested event, Emitter<AuthState> emit) async {
    final result = await _getCurrentUser(const NoParams());
    emit(result.fold<AuthState>(
      (_) => const AuthUnauthenticated(),
      (user) => user == null ? const AuthUnauthenticated() : AuthAuthenticated(user),
    ));
  }

  Future<void> _onLogin(AuthLoginRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _loginUser(
      LoginParams(email: event.email, password: event.password),
    );
    emit(result.fold<AuthState>(
      (failure) => AuthError(failure.message),
      AuthAuthenticated.new,
    ));
  }

  Future<void> _onSignUp(AuthSignUpRequested event, Emitter<AuthState> emit) async {
    emit(const AuthLoading());
    final result = await _signUpUser(
      SignUpParams(name: event.name, email: event.email, password: event.password),
    );
    emit(result.fold<AuthState>(
      (failure) => AuthError(failure.message),
      AuthAuthenticated.new,
    ));
  }

  Future<void> _onLogout(AuthLogoutRequested event, Emitter<AuthState> emit) async {
    await _logoutUser(const NoParams());
    emit(const AuthUnauthenticated());
  }

  Future<void> _onProfileUpdated(
    AuthProfileUpdated event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    if (current is! AuthAuthenticated) return;

    final result = await _updateProfile(UpdateProfileParams(
      name: event.name,
      username: event.username,
      bio: event.bio,
      phone: event.phone,
      photoPath: event.photoPath,
    ));
    result.fold(
      (failure) {
        emit(AuthError(failure.message));
        emit(current); // stay logged in with the old profile
      },
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> _onDelete(
    AuthDeleteRequested event,
    Emitter<AuthState> emit,
  ) async {
    final current = state;
    final result = await _deleteAccount(event.password);
    await result.fold(
      (failure) async {
        emit(AuthError(failure.message));
        if (current is AuthAuthenticated) {
          emit(current);
        }
      },
      (_) async {
        await _localDataCleaner.clearAll();
        emit(const AuthUnauthenticated(accountDeleted: true));
      },
    );
  }
}
