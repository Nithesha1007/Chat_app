import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/rooms/domain/entities/room_entities.dart';
import 'package:namma_chat/features/rooms/domain/repositories/room_repository.dart';

class GetRooms implements UseCase<List<RoomEntity>, NoParams> {
  GetRooms(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, List<RoomEntity>>> call(NoParams p) => _repo.getRooms();
}

class CreateRoomParams extends Equatable {
  const CreateRoomParams({
    required this.name,
    required this.description,
    required this.type,
    required this.privacy,
    required this.themeIndex,
    this.lighting = RoomLighting.night,
    this.lightingMode = 'auto',
    this.ambienceEnabled = true,
    this.capacity = 12,
    this.tags = const [],
    this.extraMembers = const [],
    this.pinnedWhiteboard = false,
  });
  final String name;
  final String description;
  final RoomType type;
  final RoomPrivacy privacy;
  final int themeIndex;
  final RoomLighting lighting;
  final String lightingMode;
  final bool ambienceEnabled;
  final int capacity;
  final List<String> tags;
  final List<RoomMember> extraMembers;
  final bool pinnedWhiteboard;
  @override
  List<Object?> get props => [
        name,
        description,
        type,
        privacy,
        themeIndex,
        lighting,
        lightingMode,
        ambienceEnabled,
        capacity,
        tags,
        extraMembers,
        pinnedWhiteboard,
      ];
}

class CreateRoom implements UseCase<RoomEntity, CreateRoomParams> {
  CreateRoom(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, RoomEntity>> call(CreateRoomParams p) =>
      _repo.createRoom(
        name: p.name,
        description: p.description,
        type: p.type,
        privacy: p.privacy,
        themeIndex: p.themeIndex,
        lighting: p.lighting,
        lightingMode: p.lightingMode,
        ambienceEnabled: p.ambienceEnabled,
        capacity: p.capacity,
        tags: p.tags,
        extraMembers: p.extraMembers,
        pinnedWhiteboard: p.pinnedWhiteboard,
      );
}

class UpdateRoom implements UseCase<RoomEntity, RoomEntity> {
  UpdateRoom(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, RoomEntity>> call(RoomEntity p) => _repo.updateRoom(p);
}

class DeleteRoom implements UseCase<void, IdParams> {
  DeleteRoom(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.deleteRoom(p.id);
}

class JoinRoomParams extends Equatable {
  const JoinRoomParams(this.id, {this.inviteCode});
  final String id;
  final String? inviteCode;
  @override
  List<Object?> get props => [id, inviteCode];
}

class JoinRoom implements UseCase<RoomEntity, JoinRoomParams> {
  JoinRoom(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, RoomEntity>> call(JoinRoomParams p) =>
      _repo.joinRoom(p.id, inviteCode: p.inviteCode);
}

class LeaveRoom implements UseCase<void, IdParams> {
  LeaveRoom(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.leaveRoom(p.id);
}

class SaveAvatar implements UseCase<void, AvatarConfig> {
  SaveAvatar(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, void>> call(AvatarConfig p) => _repo.saveAvatar(p);
}

class GetAvatar implements UseCase<AvatarConfig?, NoParams> {
  GetAvatar(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, AvatarConfig?>> call(NoParams p) => _repo.getAvatar();
}

class RoomUserParams extends Equatable {
  const RoomUserParams(this.roomId, this.userId);
  final String roomId;
  final String userId;
  @override
  List<Object?> get props => [roomId, userId];
}

class KickMember implements UseCase<RoomEntity, RoomUserParams> {
  KickMember(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, RoomEntity>> call(RoomUserParams p) =>
      _repo.kickMember(p.roomId, p.userId);
}

class MuteMemberParams extends Equatable {
  const MuteMemberParams(this.roomId, this.userId, this.muted);
  final String roomId;
  final String userId;
  final bool muted;
  @override
  List<Object?> get props => [roomId, userId, muted];
}

class MuteMember implements UseCase<RoomEntity, MuteMemberParams> {
  MuteMember(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, RoomEntity>> call(MuteMemberParams p) =>
      _repo.muteMember(p.roomId, p.userId, p.muted);
}

class SetMemberRoleParams extends Equatable {
  const SetMemberRoleParams(this.roomId, this.userId, this.role);
  final String roomId;
  final String userId;
  final RoomRole role;
  @override
  List<Object?> get props => [roomId, userId, role];
}

class SetMemberRole implements UseCase<RoomEntity, SetMemberRoleParams> {
  SetMemberRole(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, RoomEntity>> call(SetMemberRoleParams p) =>
      _repo.setMemberRole(p.roomId, p.userId, p.role);
}

class ReportMemberParams extends Equatable {
  const ReportMemberParams(this.roomId, this.userId, this.reason);
  final String roomId;
  final String userId;
  final String reason;
  @override
  List<Object?> get props => [roomId, userId, reason];
}

class ReportMember implements UseCase<void, ReportMemberParams> {
  ReportMember(this._repo);
  final RoomRepository _repo;
  @override
  Future<Either<Failure, void>> call(ReportMemberParams p) =>
      _repo.reportMember(p.roomId, p.userId, p.reason);
}
