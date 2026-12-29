import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';

class GetBoards implements UseCase<List<CanvasBoard>, NoParams> {
  GetBoards(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, List<CanvasBoard>>> call(NoParams p) =>
      _repo.getBoards();
}

class CreateBoardParams extends Equatable {
  const CreateBoardParams({
    required this.title,
    required this.templateId,
    required this.members,
  });

  final String title;
  final String templateId;
  final List<CanvasMember> members;

  @override
  List<Object?> get props => [title, templateId, members];
}

class CreateBoard implements UseCase<CanvasBoard, CreateBoardParams> {
  CreateBoard(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, CanvasBoard>> call(CreateBoardParams p) =>
      _repo.createBoard(
        title: p.title,
        templateId: p.templateId,
        members: p.members,
      );
}

class SaveBoard implements UseCase<CanvasBoard, CanvasBoard> {
  SaveBoard(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, CanvasBoard>> call(CanvasBoard b) =>
      _repo.saveBoard(b);
}

class DeleteBoard implements UseCase<void, IdParams> {
  DeleteBoard(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.deleteBoard(p.id);
}

class DuplicateBoard implements UseCase<CanvasBoard, IdParams> {
  DuplicateBoard(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, CanvasBoard>> call(IdParams p) =>
      _repo.duplicateBoard(p.id);
}

class RenameBoardParams extends Equatable {
  const RenameBoardParams(this.id, this.title);
  final String id;
  final String title;
  @override
  List<Object?> get props => [id, title];
}

class RenameBoard implements UseCase<void, RenameBoardParams> {
  RenameBoard(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, void>> call(RenameBoardParams p) =>
      _repo.renameBoard(p.id, p.title);
}

class GetVersions implements UseCase<List<CanvasVersion>, IdParams> {
  GetVersions(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, List<CanvasVersion>>> call(IdParams p) =>
      _repo.getVersions(p.id);
}

class SaveVersion implements UseCase<CanvasVersion, CanvasBoard> {
  SaveVersion(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, CanvasVersion>> call(CanvasBoard b) =>
      _repo.saveVersion(b);
}

class RestoreVersionParams extends Equatable {
  const RestoreVersionParams(this.boardId, this.versionId);
  final String boardId;
  final String versionId;
  @override
  List<Object?> get props => [boardId, versionId];
}

class RestoreVersion implements UseCase<CanvasBoard, RestoreVersionParams> {
  RestoreVersion(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, CanvasBoard>> call(RestoreVersionParams p) =>
      _repo.restoreVersion(p.boardId, p.versionId);
}

class AddMemberParams extends Equatable {
  const AddMemberParams(this.boardId, this.member);
  final String boardId;
  final CanvasMember member;
  @override
  List<Object?> get props => [boardId, member];
}

class AddCanvasMember implements UseCase<void, AddMemberParams> {
  AddCanvasMember(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, void>> call(AddMemberParams p) =>
      _repo.addMember(p.boardId, p.member);
}

class RemoveMemberParams extends Equatable {
  const RemoveMemberParams(this.boardId, this.memberId);
  final String boardId;
  final String memberId;
  @override
  List<Object?> get props => [boardId, memberId];
}

class RemoveCanvasMember implements UseCase<void, RemoveMemberParams> {
  RemoveCanvasMember(this._repo);
  final CanvasRepository _repo;
  @override
  Future<Either<Failure, void>> call(RemoveMemberParams p) =>
      _repo.removeMember(p.boardId, p.memberId);
}
