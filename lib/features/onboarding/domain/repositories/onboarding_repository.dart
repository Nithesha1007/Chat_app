import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';

abstract class OnboardingRepository {
  Future<Either<Failure, bool>> isCompleted();
  Future<Either<Failure, void>> complete();
}
