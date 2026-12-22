import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:namma_chat/core/error/failures.dart';
import 'package:namma_chat/core/usecase/usecase.dart';
import 'package:namma_chat/features/chat/domain/entities/group_member.dart';
import 'package:namma_chat/features/chat/domain/usecases/group_usecases.dart';

// ---------- events ----------
sealed class GroupEvent extends Equatable {
  const GroupEvent();
  @override
  List<Object?> get props => [];
}

class GroupCreated extends GroupEvent {
  const GroupCreated({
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

class GroupInfoUpdated extends GroupEvent {
  const GroupInfoUpdated(
    this.conversationId, {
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

class GroupMembersAdded extends GroupEvent {
  const GroupMembersAdded(this.conversationId, this.members);
  final String conversationId;
  final List<GroupMember> members;
  @override
  List<Object?> get props => [conversationId, members];
}

class GroupMemberRemoved extends GroupEvent {
  const GroupMemberRemoved(this.conversationId, this.memberId);
  final String conversationId;
  final String memberId;
  @override
  List<Object?> get props => [conversationId, memberId];
}

class GroupAdminChanged extends GroupEvent {
  const GroupAdminChanged(this.conversationId, this.memberId, {required this.isAdmin});
  final String conversationId;
  final String memberId;
  final bool isAdmin;
  @override
  List<Object?> get props => [conversationId, memberId, isAdmin];
}

class GroupLeft extends GroupEvent {
  const GroupLeft(this.conversationId);
  final String conversationId;
  @override
  List<Object?> get props => [conversationId];
}

// ---------- state ----------
class GroupState extends Equatable {
  const GroupState({this.busy = false, this.createdId, this.errorMessage, this.tick = 0});

  final bool busy;

  /// id of the group that was just created (the page opens it)
  final String? createdId;
  final String? errorMessage;

  /// +1 after every successful change -> the chat list reloads
  final int tick;

  GroupState copyWith({
    bool? busy,
    String? createdId,
    String? errorMessage,
    bool clearError = false,
    int? tick,
  }) =>
      GroupState(
        busy: busy ?? this.busy,
        createdId: createdId ?? this.createdId,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        tick: tick ?? this.tick,
      );

  @override
  List<Object?> get props => [busy, createdId, errorMessage, tick];
}

// ---------- bloc ----------
class GroupBloc extends Bloc<GroupEvent, GroupState> {
  GroupBloc({
    required CreateGroup createGroup,
    required UpdateGroupInfo updateGroupInfo,
    required AddGroupMembers addGroupMembers,
    required RemoveGroupMember removeGroupMember,
    required SetGroupAdmin setGroupAdmin,
    required LeaveGroup leaveGroup,
  })  : _createGroup = createGroup,
        _updateInfo = updateGroupInfo,
        _addMembers = addGroupMembers,
        _removeMember = removeGroupMember,
        _setAdmin = setGroupAdmin,
        _leave = leaveGroup,
        super(const GroupState()) {
    on<GroupCreated>(_onCreated);
    on<GroupInfoUpdated>((e, emit) => _run(
          emit,
          () => _updateInfo(UpdateGroupInfoParams(
            conversationId: e.conversationId,
            name: e.name,
            description: e.description,
            photoPath: e.photoPath,
            clearPhoto: e.clearPhoto,
          )),
        ));
    on<GroupMembersAdded>((e, emit) => _run(
          emit,
          () => _addMembers(AddGroupMembersParams(
              conversationId: e.conversationId, members: e.members)),
        ));
    on<GroupMemberRemoved>((e, emit) => _run(
          emit,
          () => _removeMember(RemoveGroupMemberParams(
              conversationId: e.conversationId, memberId: e.memberId)),
        ));
    on<GroupAdminChanged>((e, emit) => _run(
          emit,
          () => _setAdmin(SetGroupAdminParams(
            conversationId: e.conversationId,
            memberId: e.memberId,
            isAdmin: e.isAdmin,
          )),
        ));
    on<GroupLeft>((e, emit) => _run(emit, () => _leave(IdParams(e.conversationId))));
  }

  final CreateGroup _createGroup;
  final UpdateGroupInfo _updateInfo;
  final AddGroupMembers _addMembers;
  final RemoveGroupMember _removeMember;
  final SetGroupAdmin _setAdmin;
  final LeaveGroup _leave;

  Future<void> _onCreated(GroupCreated e, Emitter<GroupState> emit) async {
    emit(state.copyWith(busy: true, clearError: true));
    final result = await _createGroup(CreateGroupParams(
      name: e.name,
      description: e.description,
      photoPath: e.photoPath,
      members: e.members,
    ));
    emit(result.fold(
      (f) => state.copyWith(busy: false, errorMessage: f.message),
      (group) => state.copyWith(busy: false, createdId: group.id, tick: state.tick + 1),
    ));
  }

  /// Runs one use case, then bumps [GroupState.tick] on success.
  Future<void> _run(
    Emitter<GroupState> emit,
    Future<Either<Failure, void>> Function() action,
  ) async {
    emit(state.copyWith(busy: true, clearError: true));
    final result = await action();
    emit(result.fold(
      (f) => state.copyWith(busy: false, errorMessage: f.message),
      (_) => state.copyWith(busy: false, tick: state.tick + 1),
    ));
  }
}
