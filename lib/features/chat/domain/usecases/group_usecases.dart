import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/conversation_entity.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/repositories/chat_repository.dart';

class CreateGroupParams extends Equatable {
  const CreateGroupParams({
    required this.name,
    required this.description,
    required this.members,
    this.photoPath,
  });
  final String name;
  final String description;
  final String? photoPath;
  final List<GroupMember> members;

  @override
  List<Object?> get props => [name, description, photoPath, members];
}

class CreateGroup implements UseCase<ConversationEntity, CreateGroupParams> {
  CreateGroup(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, ConversationEntity>> call(CreateGroupParams p) =>
      _repo.createGroup(
        name: p.name,
        description: p.description,
        photoPath: p.photoPath,
        members: p.members,
      );
}

class UpdateGroupInfoParams extends Equatable {
  const UpdateGroupInfoParams({
    required this.conversationId,
    this.name,
    this.description,
    this.photoPath,
    this.clearPhoto = false,
  });
  final String conversationId;
  final String? name;
  final String? description;
  final String? photoPath;
  final bool clearPhoto;

  @override
  List<Object?> get props => [conversationId, name, description, photoPath, clearPhoto];
}

class UpdateGroupInfo implements UseCase<void, UpdateGroupInfoParams> {
  UpdateGroupInfo(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(UpdateGroupInfoParams p) => _repo.updateGroupInfo(
        conversationId: p.conversationId,
        name: p.name,
        description: p.description,
        photoPath: p.photoPath,
        clearPhoto: p.clearPhoto,
      );
}

class AddGroupMembersParams extends Equatable {
  const AddGroupMembersParams({required this.conversationId, required this.members});
  final String conversationId;
  final List<GroupMember> members;

  @override
  List<Object?> get props => [conversationId, members];
}

class AddGroupMembers implements UseCase<void, AddGroupMembersParams> {
  AddGroupMembers(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(AddGroupMembersParams p) =>
      _repo.addGroupMembers(conversationId: p.conversationId, members: p.members);
}

class RemoveGroupMemberParams extends Equatable {
  const RemoveGroupMemberParams({required this.conversationId, required this.memberId});
  final String conversationId;
  final String memberId;

  @override
  List<Object?> get props => [conversationId, memberId];
}

class RemoveGroupMember implements UseCase<void, RemoveGroupMemberParams> {
  RemoveGroupMember(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(RemoveGroupMemberParams p) =>
      _repo.removeGroupMember(conversationId: p.conversationId, memberId: p.memberId);
}

class SetGroupAdminParams extends Equatable {
  const SetGroupAdminParams({
    required this.conversationId,
    required this.memberId,
    required this.isAdmin,
  });
  final String conversationId;
  final String memberId;
  final bool isAdmin;

  @override
  List<Object?> get props => [conversationId, memberId, isAdmin];
}

class SetGroupAdmin implements UseCase<void, SetGroupAdminParams> {
  SetGroupAdmin(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(SetGroupAdminParams p) => _repo.setGroupAdmin(
        conversationId: p.conversationId,
        memberId: p.memberId,
        isAdmin: p.isAdmin,
      );
}

class LeaveGroup implements UseCase<void, IdParams> {
  LeaveGroup(this._repo);
  final ChatRepository _repo;
  @override
  Future<Either<Failure, void>> call(IdParams p) => _repo.leaveGroup(p.id);
}
