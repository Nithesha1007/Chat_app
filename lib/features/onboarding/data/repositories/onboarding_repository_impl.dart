import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/onboarding/data/datasources/onboarding_local_data_source.dart';
import 'package:namma_chat/features/onboarding/domain/repositories/onboarding_repository.dart';

class OnboardingRepositoryImpl implements OnboardingRepository {
  OnboardingRepositoryImpl(this._dataSource);
  final OnboardingLocalDataSource _dataSource;

  @override
  Future<Either<Failure, bool>> isCompleted() async {
    try {
      return Right(await _dataSource.isCompleted());
    } catch (_) {
      return const Left(CacheFailure('Could not read onboarding status'));
    }
  }

  @override
  Future<Either<Failure, void>> complete() async {
    try {
      await _dataSource.complete();
      return const Right(null);
    } catch (_) {
      return const Left(CacheFailure('Could not save onboarding status'));
    }
  }
}
