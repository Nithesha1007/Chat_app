import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';

abstract class UseCase<T, P> {
  Future<Either<Failure, T>> call(P params);
}

class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => [];
}

/// Most chat actions only need an id (conversation id, contact id ...).
class IdParams extends Equatable {
  const IdParams(this.id);
  final String id;

  @override
  List<Object?> get props => [id];
}
