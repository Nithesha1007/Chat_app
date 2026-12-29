import 'package:dartz/dartz.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/utils/guard.dart';
import 'package:namma_chat/features/chat/domain/entities/message_entity.dart';
import 'package:namma_chat/features/rooms/data/datasources/room_local_data_source.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';

class RoomRepositoryImpl implements RoomRepository {
  RoomRepositoryImpl(this._ds);
  final RoomDataSource _ds;

  @override
  Stream<RoomPresence> watchPresence(String roomId) =>
      _ds.watchPresence(roomId);

  @override
  Future<Either<Failure, List<RoomEntity>>> getRooms() => guard(_ds.getRooms);

  @override
  Future<Either<Failure, RoomEntity?>> getRoom(String id) =>
      guard(() => _ds.getRoom(id));

  @override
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
  }) =>
      guard(
        () => _ds.createRoom(
          name: name,
          description: description,
          type: type,
          privacy: privacy,
          themeIndex: themeIndex,
          lighting: lighting,
          lightingMode: lightingMode,
          ambienceEnabled: ambienceEnabled,
          capacity: capacity,
          tags: tags,
          extraMembers: extraMembers,
          pinnedWhiteboard: pinnedWhiteboard,
        ),
      );

  @override
  Future<Either<Failure, RoomEntity>> updateRoom(RoomEntity room) =>
      guard(() => _ds.updateRoom(room));

  @override
  Future<Either<Failure, void>> deleteRoom(String id) =>
      guard(() => _ds.deleteRoom(id));

  @override
  Future<Either<Failure, RoomEntity>> joinRoom(String id,
          {String? inviteCode}) =>
      guard(() => _ds.joinRoom(id, inviteCode: inviteCode));

  @override
  Future<Either<Failure, RoomEntity>> joinByInviteCode(String inviteCode) =>
      guard(() => _ds.joinByInviteCode(inviteCode));

  @override
  Future<Either<Failure, void>> leaveRoom(String id) =>
      guard(() => _ds.leaveRoom(id));

  @override
  Future<Either<Failure, void>> saveAvatar(AvatarConfig config) =>
      guard(() => _ds.saveAvatar(config));

  @override
  Future<Either<Failure, AvatarConfig?>> getAvatar() => guard(_ds.getAvatar);

  @override
  Future<Either<Failure, RoomEntity>> kickMember(
          String roomId, String userId) =>
      guard(() => _ds.kickMember(roomId, userId));

  @override
  Future<Either<Failure, RoomEntity>> muteMember(
          String roomId, String userId, bool muted) =>
      guard(() => _ds.muteMember(roomId, userId, muted));

  @override
  Future<Either<Failure, RoomEntity>> banMember(
          String roomId, String userId) =>
      guard(() => _ds.banMember(roomId, userId));

  @override
  Future<Either<Failure, RoomEntity>> setMemberRole(
          String roomId, String userId, RoomRole role) =>
      guard(() => _ds.setMemberRole(roomId, userId, role));

  @override
  Future<Either<Failure, void>> reportMember(
          String roomId, String userId, String reason) =>
      guard(() => _ds.reportMember(roomId, userId, reason));

  @override
  void moveMyAvatar(String roomId, double x, double y, {String? sittingOnId}) =>
      _ds.moveMyAvatar(roomId, x, y, sittingOnId: sittingOnId);

  @override
  void setMyExpression(String roomId, AvatarExpression expression) =>
      _ds.setMyExpression(roomId, expression);

  @override
  void setMySpeaking(String roomId, bool speaking) =>
      _ds.setMySpeaking(roomId, speaking);

  @override
  void sendRoomChat(String roomId, String text) =>
      _ds.sendRoomChat(roomId, text);

  @override
  void sendEmote(String roomId, String emoji) =>
      _ds.sendEmote(roomId, emoji);

  @override
  void sendHeart(String roomId, String targetUserId, String targetName) =>
      _ds.sendHeart(roomId, targetUserId, targetName);

  @override
  void setActivePoll(String roomId, PollData? poll) =>
      _ds.setActivePoll(roomId, poll);

  @override
  void voteRoomPoll(String roomId, String optionId) =>
      _ds.voteRoomPoll(roomId, optionId);

  @override
  void setGameOn(String roomId, bool gameOn) => _ds.setGameOn(roomId, gameOn);
}
