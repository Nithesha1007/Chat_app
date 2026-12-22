import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/exceptions.dart';
import 'package:namma_chat/core/error/failures.dart';

/// Runs a data-source call and converts any exception into a Failure,
/// so repositories stay short and the domain layer never sees exceptions.
Future<Either<Failure, T>> guard<T>(Future<T> Function() action) async {
  try {
    return Right(await action());
  } on CacheException catch (e) {
    return Left(CacheFailure(e.message));
  } on AuthException catch (e) {
    return Left(AuthFailure(e.message));
  } catch (_) {
    return const Left(CacheFailure('Something went wrong. Please try again.'));
  }
}
