import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';

abstract class CallsRepository {
  Future<Either<Failure, List<CallEntry>>> getCalls();
  Future<Either<Failure, CallEntry>> addCall(CallEntry entry);
  Future<Either<Failure, void>> deleteCall(String id);
  Future<Either<Failure, void>> clearCalls();
}
