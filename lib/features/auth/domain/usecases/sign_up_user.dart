import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/auth/domain/entities/user_entity.dart';
import 'package:namma_chat/features/auth/domain/repositories/auth_repository.dart';

class SignUpParams extends Equatable {
  const SignUpParams({
    required this.name,
    required this.email,
    required this.password,
  });
  final String name;
  final String email;
  final String password;

  @override
  List<Object?> get props => [name, email, password];
}

class SignUpUser implements UseCase<UserEntity, SignUpParams> {
  SignUpUser(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, UserEntity>> call(SignUpParams params) => _repository.signUp(
        name: params.name,
        email: params.email,
        password: params.password,
      );
}
