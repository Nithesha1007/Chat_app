import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/auth/domain/entities/user_entity.dart';
import 'package:namma_chat/features/auth/domain/repositories/auth_repository.dart';

class UpdateProfileParams extends Equatable {
  const UpdateProfileParams({
    required this.name,
    this.username,
    required this.bio,
    required this.phone,
    this.photoPath,
  });
  final String name;
  final String? username;
  final String bio;
  final String phone;
  final String? photoPath;

  @override
  List<Object?> get props => [name, username, bio, phone, photoPath];
}

class UpdateProfile implements UseCase<UserEntity, UpdateProfileParams> {
  UpdateProfile(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, UserEntity>> call(UpdateProfileParams params) =>
      _repository.updateProfile(
        name: params.name,
        username: params.username,
        bio: params.bio,
        phone: params.phone,
        photoPath: params.photoPath,
      );
}
