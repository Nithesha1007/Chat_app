import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/auth/domain/repositories/auth_repository.dart';

class DeleteAccount implements UseCase<void, String> {
  DeleteAccount(this._repository);
  final AuthRepository _repository;

  @override
  Future<Either<Failure, void>> call(String password) =>
      _repository.deleteAccount(password);
}
