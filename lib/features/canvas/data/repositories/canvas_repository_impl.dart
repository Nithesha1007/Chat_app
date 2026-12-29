import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/canvas/data/datasources/canvas_local_data_source.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/canvas/domain/repositories/canvas_repository.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

class CanvasRepositoryImpl implements CanvasRepository {
  CanvasRepositoryImpl(this._dataSource);
  final CanvasDataSource _dataSource;

  @override
  Stream<CanvasBoard> watch(String id) => _dataSource.watch(id);

  @override
  Future<Either<Failure, List<CanvasBoard>>> getBoards() =>
      guard<List<CanvasBoard>>(() => _dataSource.getBoards());

  @override
  Future<Either<Failure, CanvasBoard>> getBoard(String id) =>
      guard<CanvasBoard>(() => _dataSource.getBoard(id));

  @override
  Future<Either<Failure, CanvasBoard>> createBoard({
    required String title,
    required String templateId,
    required List<CanvasMember> members,
  }) =>
      guard<CanvasBoard>(() => _dataSource.createBoard(
            title: title,
            templateId: templateId,
            members: members,
          ));

  @override
  Future<Either<Failure, CanvasBoard>> saveBoard(CanvasBoard board) =>
      guard<CanvasBoard>(() => _dataSource.saveBoard(board));

  @override
  Future<Either<Failure, void>> deleteBoard(String id) =>
      guard(() => _dataSource.deleteBoard(id));

  @override
  Future<Either<Failure, CanvasBoard>> duplicateBoard(String id) =>
      guard<CanvasBoard>(() => _dataSource.duplicateBoard(id));

  @override
  Future<Either<Failure, void>> renameBoard(String id, String title) =>
      guard(() => _dataSource.renameBoard(id, title));

  @override
  Future<Either<Failure, List<CanvasVersion>>> getVersions(String boardId) =>
      guard<List<CanvasVersion>>(() => _dataSource.getVersions(boardId));

  @override
  Future<Either<Failure, CanvasVersion>> saveVersion(CanvasBoard board) =>
      guard<CanvasVersion>(() => _dataSource.saveVersion(board));

  @override
  Future<Either<Failure, CanvasBoard>> restoreVersion(
    String boardId,
    String versionId,
  ) =>
      guard<CanvasBoard>(() => _dataSource.restoreVersion(boardId, versionId));

  @override
  Future<Either<Failure, void>> addMember(
    String boardId,
    CanvasMember member,
  ) =>
      guard(() => _dataSource.addMember(boardId, member));

  @override
  Future<Either<Failure, void>> removeMember(
    String boardId,
    String memberId,
  ) =>
      guard(() => _dataSource.removeMember(boardId, memberId));

  @override
  Future<Either<Failure, void>> updateMemberRole(
    String boardId,
    String memberId,
    CanvasRole role,
  ) =>
      guard(() => _dataSource.updateMemberRole(boardId, memberId, role));

  @override
  Future<Either<Failure, List<MessageEntity>>> getCanvasChat(String boardId) =>
      guard<List<MessageEntity>>(() => _dataSource.getCanvasChat(boardId));

  @override
  Future<Either<Failure, MessageEntity>> sendCanvasChat(
    String boardId,
    MessageEntity message,
  ) =>
      guard<MessageEntity>(() => _dataSource.sendCanvasChat(boardId, message));
}
