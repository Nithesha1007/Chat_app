import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';

abstract class RoomRepository {
  Stream<RoomPresence> watchPresence(String roomId);

  Future<Either<Failure, List<RoomEntity>>> getRooms();
  Future<Either<Failure, RoomEntity?>> getRoom(String id);
  Future<Either<Failure, RoomEntity>> createRoom({
    required String name,
    required String description,
    required RoomType type,
    required RoomPrivacy privacy,
    required int themeIndex,
    RoomLighting lighting = RoomLighting.night,
    String lightingMode = 'auto',
    bool ambienceEnabled = true,
    int capacity = 12,
    List<String> tags = const [],
    List<RoomMember> extraMembers = const [],
    bool pinnedWhiteboard = false,
  });
  Future<Either<Failure, RoomEntity>> updateRoom(RoomEntity room);
  Future<Either<Failure, void>> deleteRoom(String id);
  Future<Either<Failure, RoomEntity>> joinRoom(String id, {String? inviteCode});
  Future<Either<Failure, RoomEntity>> joinByInviteCode(String inviteCode);
  Future<Either<Failure, void>> leaveRoom(String id);

  Future<Either<Failure, void>> saveAvatar(AvatarConfig config);
  Future<Either<Failure, AvatarConfig?>> getAvatar();

  Future<Either<Failure, RoomEntity>> kickMember(String roomId, String userId);
  Future<Either<Failure, RoomEntity>> muteMember(
    String roomId,
    String userId,
    bool muted,
  );
  Future<Either<Failure, RoomEntity>> banMember(String roomId, String userId);
  Future<Either<Failure, RoomEntity>> setMemberRole(
    String roomId,
    String userId,
    RoomRole role,
  );
  Future<Either<Failure, void>> reportMember(
    String roomId,
    String userId,
    String reason,
  );

  void moveMyAvatar(String roomId, double x, double y, {String? sittingOnId});
  void setMyExpression(String roomId, AvatarExpression expression);
  void setMySpeaking(String roomId, bool speaking);
  void sendRoomChat(String roomId, String text);
  void sendEmote(String roomId, String emoji);
  void sendHeart(String roomId, String targetUserId, String targetName);
  void setActivePoll(String roomId, PollData? poll);
  void voteRoomPoll(String roomId, String optionId);
  void setGameOn(String roomId, bool gameOn);
}
