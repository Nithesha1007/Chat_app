import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/features/auth/domain/usecases/change_password.dart';

enum ChangePasswordStatus { initial, loading, success, failure }

class ChangePasswordState extends Equatable {
  const ChangePasswordState({
    this.status = ChangePasswordStatus.initial,
    this.message,
  });

  final ChangePasswordStatus status;
  final String? message;

  @override
  List<Object?> get props => [status, message];
}

class ChangePasswordCubit extends Cubit<ChangePasswordState> {
  ChangePasswordCubit(this._changePassword) : super(const ChangePasswordState());

  final ChangePassword _changePassword;

  Future<void> submit({
    required String currentPassword,
    required String newPassword,
  }) async {
    emit(const ChangePasswordState(status: ChangePasswordStatus.loading));
    final result = await _changePassword(ChangePasswordParams(
      currentPassword: currentPassword,
      newPassword: newPassword,
    ));
    result.fold(
      (f) => emit(ChangePasswordState(
        status: ChangePasswordStatus.failure,
        message: f.message,
      )),
      (_) => emit(const ChangePasswordState(status: ChangePasswordStatus.success)),
    );
  }
}
