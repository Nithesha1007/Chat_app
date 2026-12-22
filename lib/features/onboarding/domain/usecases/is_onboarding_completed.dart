import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/onboarding/domain/repositories/onboarding_repository.dart';

class IsOnboardingCompleted implements UseCase<bool, NoParams> {
  IsOnboardingCompleted(this._repository);
  final OnboardingRepository _repository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) => _repository.isCompleted();
}
