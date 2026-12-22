import 'package:equatable/equatable.dart';

class GroupMember extends Equatable {
  const GroupMember({required this.id, required this.name, this.isAdmin = false});

  /// "me" = the person using this phone.
  static const meId = 'me';

  final String id;
  final String name;
  final bool isAdmin;

  bool get isMe => id == meId;

  GroupMember copyWith({bool? isAdmin}) =>
      GroupMember(id: id, name: name, isAdmin: isAdmin ?? this.isAdmin);

  @override
  List<Object?> get props => [id, name, isAdmin];
}
