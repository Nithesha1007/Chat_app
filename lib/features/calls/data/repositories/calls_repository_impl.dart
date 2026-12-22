import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/calls/data/datasources/calls_local_data_source.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:namma_chat/features/calls/domain/repositories/calls_repository.dart';

class CallsRepositoryImpl implements CallsRepository {
  CallsRepositoryImpl(this._dataSource);
  final CallsDataSource _dataSource;

  @override
  Future<Either<Failure, List<CallEntry>>> getCalls() =>
      guard<List<CallEntry>>(() => _dataSource.getCalls());

  @override
  Future<Either<Failure, CallEntry>> addCall(CallEntry entry) =>
      guard<CallEntry>(() => _dataSource.addCall(entry));

  @override
  Future<Either<Failure, void>> deleteCall(String id) =>
      guard(() => _dataSource.deleteCall(id));

  @override
  Future<Either<Failure, void>> clearCalls() =>
      guard(() => _dataSource.clearCalls());
}
