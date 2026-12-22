import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/auth/data/datasources/auth_local_data_source.dart';
import 'package:namma_chat/features/auth/domain/entities/user_entity.dart';
import 'package:namma_chat/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);
  final AuthLocalDataSource _dataSource;

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message));
    } catch (_) {
      return const Left(AuthFailure('Something went wrong. Please try again.'));
    }
  }

  @override
  Future<Either<Failure, UserEntity>> login({
    required String email,
    required String password,
  }) =>
      _guard(() => _dataSource.login(email: email, password: password));

  @override
  Future<Either<Failure, UserEntity>> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() => _dataSource.signUp(name: name, email: email, password: password));

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() =>
      _guard<UserEntity?>(() => _dataSource.getCurrentUser());

  @override
  Future<Either<Failure, UserEntity>> updateProfile({
    required String name,
    String? username,
    required String bio,
    required String phone,
    String? photoPath,
  }) =>
      _guard(() => _dataSource.updateProfile(
            name: name,
            username: username,
            bio: bio,
            phone: phone,
            photoPath: photoPath,
          ));

  @override
  Future<Either<Failure, void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _guard(() => _dataSource.changePassword(
            currentPassword: currentPassword,
            newPassword: newPassword,
          ));

  @override
  Future<Either<Failure, void>> deleteAccount(String password) =>
      _guard(() => _dataSource.deleteAccount(password));

  @override
  Future<Either<Failure, void>> logout() => _guard(() => _dataSource.logout());
}
