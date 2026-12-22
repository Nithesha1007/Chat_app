import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/calls/domain/entities/call_entry.dart';
import 'package:namma_chat/features/calls/domain/repositories/calls_repository.dart';

class GetCalls implements UseCase<List<CallEntry>, NoParams> {
  GetCalls(this._repo);
  final CallsRepository _repo;
  @override
  Future<Either<Failure, List<CallEntry>>> call(NoParams p) => _repo.getCalls();
}

class AddCall implements UseCase<CallEntry, CallEntry> {
  AddCall(this._repo);
  final CallsRepository _repo;
  @override
  Future<Either<Failure, CallEntry>> call(CallEntry entry) =>
      _repo.addCall(entry);
}

class DeleteCall implements UseCase<void, IdParams> {
  DeleteCall(this._repo);
  final CallsRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.deleteCall(p.id);
}

class ClearCalls implements UseCase<void, NoParams> {
  ClearCalls(this._repo);
  final CallsRepository _repo;
  @override
  Future<Either<Failure, void>> call(NoParams p) => _repo.clearCalls();
}
