import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/canvas/domain/entities/canvas_entities.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';

abstract class CanvasRepository {
  Stream<CanvasBoard> watch(String id);
  Future<Either<Failure, List<CanvasBoard>>> getBoards();
  Future<Either<Failure, CanvasBoard>> getBoard(String id);
  Future<Either<Failure, CanvasBoard>> createBoard({
    required String title,
    required String templateId,
    required List<CanvasMember> members,
  });
  Future<Either<Failure, CanvasBoard>> saveBoard(CanvasBoard board);
  Future<Either<Failure, void>> deleteBoard(String id);
  Future<Either<Failure, CanvasBoard>> duplicateBoard(String id);
  Future<Either<Failure, void>> renameBoard(String id, String title);

  Future<Either<Failure, List<CanvasVersion>>> getVersions(String boardId);
  Future<Either<Failure, CanvasVersion>> saveVersion(CanvasBoard board);
  Future<Either<Failure, CanvasBoard>> restoreVersion(
      String boardId, String versionId);

  Future<Either<Failure, void>> addMember(String boardId, CanvasMember member);
  Future<Either<Failure, void>> removeMember(String boardId, String memberId);
  Future<Either<Failure, void>> updateMemberRole(
    String boardId,
    String memberId,
    CanvasRole role,
  );

  Future<Either<Failure, List<MessageEntity>>> getCanvasChat(String boardId);
  Future<Either<Failure, MessageEntity>> sendCanvasChat(
    String boardId,
    MessageEntity message,
  );
}
